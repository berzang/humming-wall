extends Node2D
## Opening: the evening before the wedding. Aren goes hunting, then he sees the lights of the town go out from far away. After it the title.
## Bütün sahne tek bir Tween zaman çizelgesi (_play içinde, yukarıdan aşağı okunur).
## Zıpla tuşu (Z) / Enter: sahneyi geç  —  Başlık ekranında: oyunu başlat.

const GAME_SCENE := "res://scenes/main.tscn"
const GAME_TITLE := "The Humming Wall"
const OpeningScript := preload("res://scripts/cutscene/opening.gd")

const COLOR_RUNA_TEXT := Color(1.0, 0.85, 0.9)
const COLOR_TITLE := Color(0.96, 0.86, 0.56)

enum State { CUTSCENE, TITLE, LEAVING }

var _state := State.CUTSCENE
var _timeline: Tween

var _world: Node2D
var _picture: Node2D
var _runa: Figure
var _hero: Figure

var _fade: ColorRect
var _caption: Label
var _hint: Label
var _title_hint: Label
var _title_box: VBoxContainer
var _menu_box: VBoxContainer
var _menu: Array = []          ## [kimlik, yazı]
var _menu_index := 0
var _title_picture: Node2D
var _played := false        ## Was the story shown since the game was opened?
var _start_after := false   ## The story was started by New Game: go into the game when it ends
var _sound_menu: SoundMenu
var _title_name: RichTextLabel
var _title_line: Label


func _ready() -> void:
	_build_world()
	_build_ui()
	_sound_menu = SoundMenu.new()
	add_child(_sound_menu)
	_refresh_hints()
	InputSetup.device_changed.connect(_refresh_hints)
	if Game.has_save():
		_show_title()  # kayıt varsa hikâyeyi tekrar izletme
	else:
		_play()


# ------------------------------------------------------------------ Zaman çizelgesi

func _play() -> void:
	_played = true
	Sound.music("memory")
	_timeline = create_tween()
	var t := _timeline

	# 1) Sunset. Runa lights the lamp beside their wedding arch, Aren goes hunting.
	t.tween_interval(0.4)
	_say("The evening before our wedding.", 1.3)
	t.tween_property(_fade, "color:a", 0.0, 1.4)
	t.tween_callback(func() -> void: _runa.walking = true)
	t.tween_property(_runa, "position:x", 398.0, 1.6)
	t.tween_callback(func() -> void: _runa.walking = false)
	t.tween_interval(0.5)
	t.tween_callback(func() -> void:
		_picture.first_lamp = true
		Sound.play("heal"))
	t.tween_interval(0.7)
	t.tween_callback(func() -> void: _speech(_hero, "Two rabbits for our table. I will be back before dark.", 2.3))
	t.tween_interval(3.0)
	t.tween_callback(func() -> void:
		_runa.scale.x = -1
		_speech(_runa, "Come late tomorrow, and I will marry your horse.", 2.1, COLOR_RUNA_TEXT))
	t.tween_interval(2.5)
	t.tween_callback(func() -> void:
		_hero.scale.x = -1
		_hero.walking = true)
	t.tween_property(_hero, "position:x", 170.0, 1.7)
	t.parallel().tween_property(_fade, "color:a", 1.0, 1.0).set_delay(0.7)

	# 2) From the hill he sees the lights of the town go out, one after the other.
	t.tween_callback(_go_to_hill)
	t.tween_property(_fade, "color:a", 0.0, 1.0)
	_say("I stayed out too long that evening.", 1.7)
	t.tween_callback(func() -> void: Sound.music(""))
	for i in 7:
		t.tween_property(_picture, "out", i + 1.0, 0.18)
		t.parallel().tween_property(_picture, "night", (i + 1) / 7.0, 0.18)
		t.tween_callback(Sound.play.bind("vanish"))
		t.tween_interval(maxf(0.55 - i * 0.07, 0.12))
	t.tween_interval(0.6)
	t.tween_callback(func() -> void: _picture.torches = 0.0)
	t.tween_property(_picture, "torches", 1.0, 5.0)
	t.parallel().tween_callback(func() -> void: _speech(_hero, "The lights...", 1.6)).set_delay(0.6)
	t.parallel().tween_callback(func() -> void: _speech(_hero, "Runa!", 1.4)).set_delay(2.9)
	t.parallel().tween_callback(func() -> void: _hero.walking = true).set_delay(3.4)
	t.parallel().tween_property(_hero, "position", Vector2(330, 319), 1.6).set_delay(3.4)
	t.parallel().tween_property(_fade, "color:a", 1.0, 1.1).set_delay(3.9)
	t.tween_callback(_show_title)


func _go_to_hill() -> void:
	_picture.far = true
	_runa.visible = false
	_hero.walking = false
	_hero.scale.x = 1
	_hero.position = Vector2(150, 275)
	_hero.modulate = Color(0.42, 0.36, 0.5)


## Alt yazı: belirir, bekler, kaybolur (zaman çizelgesini bekletir).
func _say(text: String, hold: float) -> void:
	var t := _timeline
	t.tween_callback(func() -> void: _caption.text = Lang.t(text))
	t.tween_property(_caption, "modulate:a", 1.0, 0.4)
	t.tween_interval(hold)
	t.tween_property(_caption, "modulate:a", 0.0, 0.4)


## Karakterin üstünde konuşma yazısı (zaman çizelgesini bekletmez).
func _speech(who: Node2D, text: String, dur: float, color := Color.WHITE) -> void:
	var l := Label.new()
	l.text = Lang.t(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.size = Vector2(300, 14)
	l.position = who.global_position + Vector2(-150, -62 if _picture.far else -106)  # in the street above the arch
	l.modulate.a = 0.0
	_world.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.2)
	t.tween_interval(dur)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)


# ------------------------------------------------------------------ Başlık ve geçiş

## New Game with an old save: the story was skipped at the start, so show it now.
func _play_then_start() -> void:
	_state = State.CUTSCENE
	_start_after = true
	_title_box.visible = false
	_title_picture.queue_free()
	_title_picture = null
	_hint.visible = true
	_play()


func _show_title() -> void:
	if _state != State.CUTSCENE:
		return
	if _start_after:
		_timeline.kill()
		_fade.color.a = 1.0
		_caption.modulate.a = 0.0
		_start_game(false)
		return
	_state = State.TITLE
	Sound.music("title")
	if _timeline:
		_timeline.kill()
	_fade.color.a = 1.0
	_caption.modulate.a = 0.0
	_hint.visible = false
	_title_box.visible = true
	_title_box.modulate.a = 0.0
	_build_title_picture()
	create_tween().tween_property(_title_box, "modulate:a", 1.0, 1.2)
	_main_menu()


## Behind the title: evening over the town. Aren stands alone under a lamp.
func _build_title_picture() -> void:
	if _title_picture:
		return
	_title_picture = Node2D.new()
	_title_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fade.add_child(_title_picture)
	_add_picture("res://assets/backgrounds/sunset.png", Vector2(-60, -190), 2.0)
	for i in 2:
		_add_picture("res://assets/backgrounds/roofs.png", Vector2(-30 + i * 384, 62), 1.0)
	var ground := ColorRect.new()
	ground.color = Color(0.09, 0.06, 0.12)
	ground.position = Vector2(0, 322)
	ground.size = Vector2(640, 38)
	_title_picture.add_child(ground)
	_add_picture("res://assets/props/street_lamp.png", Vector2(108, 216), 1.0)
	var glow := Node2D.new()
	glow.draw.connect(func() -> void: Art.glow(glow, Vector2(125, 230), 80.0, Color(1.0, 0.7, 0.35, 0.5)))
	_title_picture.add_child(glow)
	var aren := Figure.new()
	aren.position = Vector2(160, 324)
	aren.scale.x = -1
	_title_picture.add_child(aren)
	var shade := ColorRect.new()  # the letters stay readable
	shade.color = Color(0.06, 0.02, 0.07, 0.38)
	shade.size = Vector2(640, 360)
	_title_picture.add_child(shade)
	_title_picture.modulate.a = 0.0
	create_tween().tween_property(_title_picture, "modulate:a", 1.0, 1.5)


func _add_picture(path: String, at: Vector2, size: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.centered = false
	sprite.position = at
	sprite.scale = Vector2(size, size)
	_title_picture.add_child(sprite)


func _main_menu() -> void:
	if Game.has_save():
		_set_menu([["continue", "Keep Searching"], ["ask_new", "Begin Again"], ["sound", "Sound"], ["language", "Language: English"], ["exit", "Leave"]])
	else:
		_set_menu([["new", "Begin"], ["sound", "Sound"], ["language", "Language: English"], ["exit", "Leave"]])


func _set_menu(items: Array) -> void:
	_menu = items
	_menu_index = 0
	for child in _menu_box.get_children():
		child.queue_free()
	for item: Array in _menu:
		_menu_box.add_child(_centered_label(item[1], 19, UiStyle.PARCHMENT))
	_refresh_menu()


func _refresh_menu() -> void:
	var labels := _menu_box.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	for i in labels.size():
		var on: bool = i == _menu_index and _menu[i][0] != ""
		labels[i].text = "›  %s  ‹" % Lang.t(_menu[i][1]) if on else Lang.t(_menu[i][1])
		labels[i].add_theme_color_override("font_color", UiStyle.LAMP if on else UiStyle.PARCHMENT.darkened(0.12))


func _move_menu(step: int) -> void:
	Sound.play("menu")
	_menu_index = wrapi(_menu_index + step, 0, _menu.size())
	if _menu[_menu_index][0] == "":  # sadece yazı olan satır
		_menu_index = wrapi(_menu_index + step, 0, _menu.size())
	_refresh_menu()


## The line of the menu under the mouse (-1: none).
func _row_at(at: Vector2) -> int:
	var labels := _menu_box.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	for i in labels.size():
		if _menu[i][0] != "" and labels[i].get_global_rect().has_point(at) and absf(at.x - 320.0) < 120.0:
			return i
	return -1


func _choose() -> void:
	match _menu[_menu_index][0]:
		"continue":
			_start_game(true)
		"new":
			_set_menu([["normal", "Normal"], ["easy", "Easy"], ["", "Easy: two more hearts, slower and weaker enemies"]])
		"normal", "easy":
			Game.easy_wanted = _menu[_menu_index][0] == "easy"
			if _played:
				_start_game(false)
			else:
				_play_then_start()
		"ask_new":
			_set_menu([["", "This journey will be lost. Are you sure?"], ["back", "No, stay"], ["new", "Yes, begin again"]])
			_move_menu(1)
		"back":
			_main_menu()
		"sound":
			_sound_menu.open_sound()
		"language":
			_switch_language()
		"exit":
			get_tree().quit()


func _start_game(resume: bool) -> void:
	_state = State.LEAVING
	Game.save_enabled = true
	Game.continue_requested = resume
	var t := create_tween()
	t.tween_property(_title_box, "modulate:a", 0.0, 0.6)
	if _title_picture:
		t.parallel().tween_property(_title_picture, "modulate:a", 0.0, 0.6)
	t.tween_callback(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))


func _unhandled_input(event: InputEvent) -> void:
	var start: bool = event is InputEventJoypadButton and event.is_action_pressed("quit")
	if event.is_action_pressed("quit") and not start:  # Esc kapatır; koldaki Start onaylar
		get_tree().quit()
		return
	if _state == State.TITLE:
		var dir: int = InputSetup.menu_dir(event)
		if dir != 0:
			_move_menu(dir)
			return
		if InputSetup.menu_cancel(event) and not start:
			_main_menu()  # B: "emin misin" sorusundan geri dön
			return
	if event is InputEventMouseMotion:
		var over := _row_at(event.position)
		if _state == State.TITLE and over >= 0 and over != _menu_index:
			_menu_index = over
			_refresh_menu()
		return
	if InputSetup.click(event):
		if _state == State.TITLE:
			if _row_at(event.position) < 0:
				return
			_menu_index = _row_at(event.position)
	elif not start and not InputSetup.menu_accept(event):
		return
	get_viewport().set_input_as_handled()
	match _state:
		State.CUTSCENE:
			_show_title()
		State.TITLE:
			_choose()


# ------------------------------------------------------------------ Kurulum

func _build_world() -> void:
	_world = Node2D.new()
	add_child(_world)
	_picture = OpeningScript.new()
	_world.add_child(_picture)
	_runa = _make_figure(Figure.Kind.RUNA, Vector2(330, OpeningScript.GROUND + 1))
	_runa.look = "glove_"  # she hides the mark on her arm
	_hero = _make_figure(Figure.Kind.HERO, Vector2(300, OpeningScript.GROUND + 1))


func _make_figure(kind: Figure.Kind, pos: Vector2) -> Figure:
	var f := Figure.new()
	f.kind = kind
	f.position = pos
	_world.add_child(f)
	return f


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	_fade = _full_rect(Color(0, 0, 0, 1))
	ui.add_child(_fade)

	_caption = Label.new()
	_caption.position = Vector2(40, 290)
	_caption.size = Vector2(560, 56)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 18)
	_caption.add_theme_constant_override("outline_size", 5)
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.modulate.a = 0.0
	ui.add_child(_caption)

	_hint = Label.new()
	_hint.position = Vector2(432, 6)
	_hint.size = Vector2(200, 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.modulate = Color(1, 1, 1, 0.45)
	ui.add_child(_hint)

	_title_box = VBoxContainer.new()
	_title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 8)
	_title_box.visible = false
	ui.add_child(_title_box)

	_title_name = UiStyle.game_title(68)
	_title_box.add_child(_title_name)
	_title_line = _centered_label("They took everyone you know.", 17, UiStyle.PARCHMENT)
	_title_box.add_child(_title_line)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	_title_box.add_child(spacer)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 6)
	_title_box.add_child(_menu_box)
	_title_hint = _centered_label("", 12, UiStyle.FADED)
	_title_box.add_child(_title_hint)


func _switch_language() -> void:
	Lang.switch()
	_title_name.text = "[center]%s[/center]" % UiStyle.title_text(Lang.t("The Humming Wall"), 68)
	_title_line.text = Lang.t("They took everyone you know.")
	_refresh_hints()
	_refresh_menu()


func _refresh_hints() -> void:
	_hint.text = InputSetup.fmt("{ok}: skip")
	_title_hint.text = InputSetup.fmt("Up/Down: select    {ok}: confirm")


func _full_rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _centered_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = Lang.t(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", UiStyle.INK)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
