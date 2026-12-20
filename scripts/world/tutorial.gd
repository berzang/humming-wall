extends CanvasLayer
## Eğitim görevleri: ekranın üstünde listelenir, yaptıkça yeşile döner.
## Hepsi bitince odanın kapısı açılır (Game.flags["tutorial_done"]). Room tarafından eklenir.

const WALK_DISTANCE := 90.0
const GREEN := Color(0.45, 0.95, 0.5)
const PANEL := Rect2(150, 8, 340, 58)

## "keys": ekranda gösterilecek eylemler (oyuncunun ayarladığı gerçek tuşlar yazılır).
var tasks: Array[Dictionary] = [
	{"id": "walk", "text": "Yürü", "keys": ["move_left", "move_right"]},
	{"id": "jump", "text": "Zıpla", "keys": ["jump"]},
	{"id": "attack", "text": "Kılıç kullan", "keys": ["attack"]},
	{"id": "up", "text": "Yukarı vur", "keys": ["move_up", "attack"], "plus": true},
	{"id": "down", "text": "Havada aşağı vur", "keys": ["move_down", "attack"], "plus": true},
	{"id": "map", "text": "Haritaya bak", "keys": ["map"]},
]

var _done: Dictionary = {}   ## görev id -> tamamlanma animasyonu (0..1)
var _canvas: Control
var _player: Player
var _walked := 0.0
var _finished := false
var _nag_cooldown := 0.0


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS  # harita açıkken (oyun dururken) de görevi işaretlesin
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_tasks)
	add_child(_canvas)
	_canvas.modulate.a = 0.0
	var t := create_tween()
	t.tween_interval(0.8)
	t.tween_property(_canvas, "modulate:a", 1.0, 0.5)


func is_done(id: String) -> bool:
	return _done.has(id)


func _connect_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null:
		return
	_player.jumped.connect(func() -> void: _complete("jump"))
	_player.attacked.connect(func(dir: Vector2) -> void:
		if dir == Vector2.UP:
			_complete("up")
		elif dir == Vector2.DOWN:
			_complete("down")
		else:
			_complete("attack")
	)


func _process(delta: float) -> void:
	for id: String in _done:
		_done[id] = minf(_done[id] + delta * 4.0, 1.0)
	_canvas.queue_redraw()


func _physics_process(delta: float) -> void:
	if _player == null:
		_connect_player()
		return
	if _finished:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world and world.map_overlay.visible:
		_complete("map")
	if get_tree().paused:
		return
	if _player.is_on_floor() and Input.get_axis("move_left", "move_right") != 0.0:
		_walked += absf(_player.velocity.x) * delta
		if _walked >= WALK_DISTANCE:
			_complete("walk")
	# Kapıya erken gelirse neden kapalı olduğunu söyle
	_nag_cooldown -= delta
	if _player.global_position.x < 64.0 and _nag_cooldown <= 0.0:
		_nag_cooldown = 5.0
		get_tree().call_group("hud", "show_toast", "Kapı kapalı. Önce yukarıdaki görevleri tamamla.", 2.5)


func _complete(id: String) -> void:
	if _finished or _done.has(id):
		return
	_done[id] = 0.0
	if _done.size() < tasks.size():
		return
	_finished = true
	Game.flags["tutorial_done"] = true
	get_tree().call_group("room", "unlock_doors")
	get_tree().call_group("world", "shake", 2.5, 0.3)
	get_tree().call_group("hud", "show_toast", "Kapı açıldı! Soldaki kapıdan geç.", 3.5)
	var t := create_tween()
	t.tween_interval(2.5)
	t.tween_property(_canvas, "modulate:a", 0.0, 0.8)


# ------------------------------------------------------------------ Çizim

func _draw_tasks() -> void:
	var c := _canvas
	var font := ThemeDB.fallback_font
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.045, 0.07, 0.78)
	box.border_color = Color(0.96, 0.84, 0.5, 0.35)
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	c.draw_style_box(box, PANEL)
	c.draw_string(font, PANEL.position + Vector2(0, 12), "GÖREVLER", HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, 8,
			Color(0.96, 0.84, 0.5))
	# 2 sütun, 3 satır
	for i in tasks.size():
		var pos := PANEL.position + Vector2(12 + (i / 3) * 160, 25 + (i % 3) * 13.0)
		_draw_task(c, font, tasks[i], pos)


func _draw_task(c: Control, font: Font, task: Dictionary, pos: Vector2) -> void:
	var k: float = _done.get(task["id"], 0.0)
	var done := _done.has(task["id"])
	var mark := pos + Vector2(3, -3)
	if done:
		c.draw_circle(mark, 4.2 + sin(k * PI) * 2.5, GREEN.darkened(0.25))
		c.draw_polyline(PackedVector2Array([mark + Vector2(-2, 0), mark + Vector2(-0.5, 1.8), mark + Vector2(2.3, -1.8)]),
				Color.WHITE, 1.3, true)
	else:
		c.draw_arc(mark, 3.8, 0, TAU, 18, Color(0.6, 0.62, 0.7), 1.0, true)
	var col := Color(0.88, 0.89, 0.94).lerp(GREEN, 1.0 if done else 0.0)
	var x := pos.x + 13.0
	c.draw_string(font, Vector2(x, pos.y), task["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)
	x += font.get_string_size(task["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 6.0
	var keys: Array = task["keys"]
	for i in keys.size():
		if i > 0 and task.get("plus", false):
			c.draw_string(font, Vector2(x, pos.y), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(col, 0.7))
			x += 8.0
		var key_text := InputSetup.key_name(keys[i])
		var w := font.get_string_size(key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 7.0
		var cap := StyleBoxFlat.new()
		cap.bg_color = Color(col, 0.16)
		cap.border_color = Color(col, 0.6)
		cap.set_border_width_all(1)
		cap.set_corner_radius_all(2)
		c.draw_style_box(cap, Rect2(x, pos.y - 8.5, w, 11))
		c.draw_string(font, Vector2(x + 3.5, pos.y - 0.3), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
		x += w + 3.0
