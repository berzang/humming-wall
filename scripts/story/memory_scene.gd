class_name MemoryScene
extends CanvasLayer
## Shows one of Runa's memories (memories.gd) as a small scene in warm, faded colours. The game is paused meanwhile.
## Jump / Enter: next line. Esc: skip.

signal finished

const FLOOR_Y := 262.0
const LETTERS_PER_SEC := 60.0

var _lines: Array = []
var _index := 0
var _shown := 0.0
var _root: Control
var _stage: Node2D
var _title: Label
var _text: Label
var _open := false
var _by_line: Array = []   ## [sprite, animation for each line]


func _init() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_title = _label(Vector2(0, 16), 18, UiStyle.LAMP)
	UiStyle.make_title(_title, 30)
	_label(Vector2(0, 3), 12, UiStyle.FADED).text = "Runa remembers"
	_text = _label(Vector2(60, 296), 13, Color(0.94, 0.92, 0.9))
	_text.size = Vector2(520, 50)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func show_memory(id: String) -> void:
	var data: Dictionary = Memories.ALL[id]
	if _stage:
		_stage.queue_free()
	_by_line.clear()
	_stage = Node2D.new()
	_root.add_child(_stage)
	_root.move_child(_stage, 0)
	_build_stage(data)
	_title.text = data["title"]
	_lines = data["lines"]
	_index = 0
	_start_line()
	_open = true
	visible = true
	get_tree().paused = true
	Sound.music("memory")
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.7)


func _build_stage(data: Dictionary) -> void:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.04, 0.05)
	back.size = Vector2(640, 360)
	_stage.add_child(back)
	var picture := TextureRect.new()
	picture.texture = load("res://assets/backgrounds/%s.png" % data["picture"])
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2(0, 54)
	picture.size = Vector2(640, FLOOR_Y - 46.0)
	picture.clip_contents = true
	if data["picture"] == "roofs":  # evening sky behind the roofs
		var sky := picture.duplicate()
		sky.texture = load("res://assets/backgrounds/sunset.png")
		sky.modulate = Color(0.9, 0.8, 0.75, 0.8)
		_stage.add_child(sky)
	picture.modulate = {"graveyard": Color(1.9, 1.5, 1.2, 0.8), "roofs": Color(1.0, 0.92, 0.88, 1.0)}.get(data["picture"], Color(0.95, 0.78, 0.6, 0.55))  # faded, like an old picture
	_stage.add_child(picture)
	for actor: Dictionary in data["actors"]:
		_add_actor(actor)
	var floor_line := ColorRect.new()
	floor_line.color = Color(0.05, 0.04, 0.05)
	floor_line.position = Vector2(0, FLOOR_Y)
	floor_line.size = Vector2(640, 100)
	_stage.add_child(floor_line)


func _add_actor(actor: Dictionary) -> void:
	var node: Node2D
	if actor["frames"] == "runa":
		var figure := Figure.new()
		figure.kind = Figure.Kind.RUNA
		figure.walking = actor.has("to")
		figure.pose = actor.get("pose", "")
		node = figure
		node.position = Vector2(actor["x"], FLOOR_Y)
	else:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = load("res://resources/anim/%s.tres" % actor["frames"])
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.offset = Vector2(0, -sprite.sprite_frames.get_frame_texture(actor["anim"], 0).get_height() * 0.5)
		sprite.play(actor["anim"])
		node = sprite
		node.position = Vector2(actor["x"], FLOOR_Y + 1)
	var size: float = actor.get("size", 2)
	node.scale = Vector2(-size if actor.get("flip", false) else size, size)
	node.modulate = Color(0.24, 0.17, 0.16) if actor.get("dark", false) else Color(1.0, 0.84, 0.68)
	_stage.add_child(node)
	if actor.has("to"):
		node.create_tween().tween_property(node, "position:x", float(actor["to"]), actor.get("time", 11.0))
		if node is Figure:
			node.create_tween().tween_callback(node.set.bind("walking", false)).set_delay(actor.get("time", 11.0))
	if actor.has("by_line"):
		_by_line.append([node, actor["by_line"]])


func _start_line() -> void:
	for pair: Array in _by_line:
		if pair[0].animation != pair[1][_index]:
			pair[0].play(pair[1][_index])
	_text.text = _lines[_index]
	_text.visible_characters = 0
	_shown = 0.0


func _process(delta: float) -> void:
	if _open:
		_shown += delta * LETTERS_PER_SEC
		_text.visible_characters = int(_shown) if _shown < _text.text.length() else -1


func _input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if InputSetup.menu_cancel(event):
		close()
	elif InputSetup.menu_accept(event) or InputSetup.click(event) or InputSetup.pressed(event, "interact"):
		if _shown < _text.text.length():
			_shown = 9999.0
		elif _index + 1 < _lines.size():
			_index += 1
			_start_line()
		else:
			close()


func close() -> void:
	if not _open:
		return
	_open = false
	var t := create_tween()
	t.tween_property(_root, "modulate:a", 0.0, 0.6)
	t.tween_callback(func() -> void:
		visible = false
		get_tree().paused = false
		finished.emit())


func _label(pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(640, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.04))
	_root.add_child(l)
	return l
