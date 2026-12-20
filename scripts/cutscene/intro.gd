extends Node2D
## Giriş ara sahnesi: Prenses Elara'nın kaçırılışı, ardından başlık ekranı.
## Bütün sahne tek bir Tween zaman çizelgesi (_play içinde, yukarıdan aşağı okunur).
## Zıpla tuşu (Z) / Enter: sahneyi geç  —  Başlık ekranında: oyunu başlat.

const GAME_SCENE := "res://scenes/main.tscn"
const GAME_TITLE := "SON YEMİN"
const BackdropScript := preload("res://scripts/cutscene/intro_backdrop.gd")

const COLOR_VILLAIN_TEXT := Color(1.0, 0.42, 0.48)
const COLOR_PRINCESS_TEXT := Color(1.0, 0.85, 0.9)
const COLOR_TITLE := Color(0.96, 0.86, 0.56)

enum State { CUTSCENE, TITLE, LEAVING }

var _state := State.CUTSCENE
var _timeline: Tween

var _world: Node2D
var _backdrop: Node2D
var _princess: Figure
var _villain: Figure
var _knight: Figure

var _fade: ColorRect
var _flash: ColorRect
var _caption: Label
var _hint: Label
var _title_hint: Label
var _title_box: VBoxContainer
var _menu_box: VBoxContainer
var _menu: Array = []          ## [kimlik, yazı]
var _menu_index := 0
var _sound_menu: SoundMenu


func _ready() -> void:
	_build_world()
	_build_ui()
	_sound_menu = SoundMenu.new()
	add_child(_sound_menu)
	Sound.music("title")
	_refresh_hints()
	InputSetup.device_changed.connect(_refresh_hints)
	if Game.has_save():
		_show_title()  # kayıt varsa hikâyeyi tekrar izletme
	else:
		_play()


# ------------------------------------------------------------------ Zaman çizelgesi

func _play() -> void:
	_timeline = create_tween()
	var t := _timeline

	# 1) Siyah ekranda açılış
	t.tween_interval(0.8)
	_say("Uzak diyarlarda, Aydınlık Krallık'ta...", 2.2)

	# 2) Gece, kale ve balkondaki prenses
	t.tween_property(_fade, "color:a", 0.0, 2.0)
	_say("Prenses Elara her gece kulesinden yıldızları izlerdi.", 2.6)

	# 3) Kötü işaretler: yıldızlar söner, ay kızarır
	t.tween_callback(_darken_sky)
	_say("Ta ki o geceye dek...", 2.0)

	# 4) Şimşekler ve Gölge Lordu'nun gelişi
	t.tween_callback(_lightning)
	t.tween_interval(0.35)
	t.tween_callback(_lightning)
	t.tween_property(_villain, "modulate:a", 1.0, 0.7)
	t.tween_callback(func() -> void:
		_speech(_villain, "Krallığınızın ışığı artık benim!", 2.4, COLOR_VILLAIN_TEXT))
	t.tween_interval(2.6)

	# 5) Prensesi kaçırır
	t.tween_callback(func() -> void:
		_princess.bob_amount = 0.7
		_princess.bob_speed = 40.0
		_speech(_princess, "Yardım edin!", 1.6, COLOR_PRINCESS_TEXT))
	t.tween_interval(0.6)
	t.tween_property(_villain, "position", BackdropScript.BALCONY + Vector2(16, 4), 1.1) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(_lightning)
	t.tween_callback(_grab_princess)
	t.tween_interval(0.5)

	# 6) Uçup gider — bu sırada şövalye koşarak yetişir
	t.tween_callback(func() -> void: _knight.walking = true)
	t.tween_property(_villain, "position", Vector2(720, -70), 2.0) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_knight, "position:x", 232.0, 2.4)
	t.tween_callback(func() -> void: _knight.walking = false)
	t.tween_interval(0.3)
	t.tween_callback(func() -> void: _speech(_knight, "Elara!", 1.6))
	t.tween_interval(1.8)

	# 7) Görev
	_say("Prenses Elara, Gölge Lordu Morvath tarafından kaçırıldı.", 2.8)
	_say("Onu ancak sen kurtarabilirsin, Şövalye.", 2.6)
	t.tween_property(_fade, "color:a", 1.0, 1.4)
	t.tween_callback(_show_title)


## Alt yazı: belirir, bekler, kaybolur (zaman çizelgesini bekletir).
func _say(text: String, hold: float) -> void:
	var t := _timeline
	t.tween_callback(func() -> void: _caption.text = text)
	t.tween_property(_caption, "modulate:a", 1.0, 0.4)
	t.tween_interval(hold)
	t.tween_property(_caption, "modulate:a", 0.0, 0.4)


## Karakterin üstünde konuşma yazısı (zaman çizelgesini bekletmez).
func _speech(who: Node2D, text: String, dur: float, color := Color.WHITE) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.size = Vector2(300, 14)
	l.position = who.global_position + Vector2(-150, -58)
	l.modulate.a = 0.0
	_world.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.2)
	t.tween_interval(dur)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)


func _darken_sky() -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_backdrop, "darkness", 1.0, 2.6)
	t.tween_property(_backdrop, "moon_red", 1.0, 2.6)


func _lightning() -> void:
	_flash.color.a = 0.85
	Sound.play("thunder")
	create_tween().tween_property(_flash, "color:a", 0.0, 0.25)
	_shake(6.0, 0.4)


func _shake(strength: float, duration: float) -> void:
	var t := create_tween()
	var steps := int(duration / 0.04)
	for i in steps:
		var k := 1.0 - float(i) / steps
		t.tween_property(_world, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, 0.04)
	t.tween_property(_world, "position", Vector2.ZERO, 0.04)


func _grab_princess() -> void:
	_princess.bob_amount = 0.0
	_princess.reparent(_villain)  # artık Gölge Lordu ile birlikte hareket eder
	create_tween().tween_property(_princess, "position", Vector2(2, 26), 0.25)


# ------------------------------------------------------------------ Başlık ve geçiş

func _show_title() -> void:
	if _state != State.CUTSCENE:
		return
	_state = State.TITLE
	if _timeline:
		_timeline.kill()
	_fade.color.a = 1.0
	_caption.modulate.a = 0.0
	_hint.visible = false
	_title_box.visible = true
	_title_box.modulate.a = 0.0
	create_tween().tween_property(_title_box, "modulate:a", 1.0, 1.2)
	_main_menu()


func _main_menu() -> void:
	if Game.has_save():
		_set_menu([["continue", "Devam Et"], ["ask_new", "Yeni Oyun"], ["sound", "Ses"], ["exit", "Çıkış"]])
	else:
		_set_menu([["new", "Yeni Oyun"], ["sound", "Ses"], ["exit", "Çıkış"]])


func _set_menu(items: Array) -> void:
	_menu = items
	_menu_index = 0
	for child in _menu_box.get_children():
		child.queue_free()
	for item: Array in _menu:
		_menu_box.add_child(_centered_label(item[1], 14, Color.WHITE))
	_refresh_menu()


func _refresh_menu() -> void:
	var labels := _menu_box.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	for i in labels.size():
		var on: bool = i == _menu_index and _menu[i][0] != ""
		labels[i].text = "›  %s  ‹" % _menu[i][1] if on else _menu[i][1]
		labels[i].add_theme_color_override("font_color", COLOR_TITLE if on else Color(0.72, 0.72, 0.78))


func _move_menu(step: int) -> void:
	Sound.play("menu")
	_menu_index = wrapi(_menu_index + step, 0, _menu.size())
	if _menu[_menu_index][0] == "":  # sadece yazı olan satır
		_menu_index = wrapi(_menu_index + step, 0, _menu.size())
	_refresh_menu()


func _choose() -> void:
	match _menu[_menu_index][0]:
		"continue":
			_start_game(true)
		"new":
			_start_game(false)
		"ask_new":
			_set_menu([["", "Eski kaydın silinecek. Emin misin?"], ["back", "Vazgeç"], ["new", "Evet, baştan başla"]])
			_move_menu(1)
		"back":
			_main_menu()
		"sound":
			_sound_menu.open_sound()
		"exit":
			get_tree().quit()


func _start_game(resume: bool) -> void:
	_state = State.LEAVING
	Game.save_enabled = true
	Game.continue_requested = resume
	var t := create_tween()
	t.tween_property(_title_box, "modulate:a", 0.0, 0.6)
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
	if not start and not InputSetup.menu_accept(event):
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
	_backdrop = BackdropScript.new()
	_world.add_child(_backdrop)

	_princess = _make_figure(Figure.Kind.PRINCESS, BackdropScript.BALCONY)
	_villain = _make_figure(Figure.Kind.VILLAIN, Vector2(110, 80))
	_villain.bob_amount = 2.0
	_villain.modulate.a = 0.0
	_knight = _make_figure(Figure.Kind.KNIGHT, Vector2(-30, 320))


func _make_figure(kind: Figure.Kind, pos: Vector2) -> Figure:
	var f := Figure.new()
	f.kind = kind
	f.position = pos
	_world.add_child(f)
	return f


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	_flash = _full_rect(Color(1, 1, 1, 0))
	ui.add_child(_flash)
	_fade = _full_rect(Color(0, 0, 0, 1))
	ui.add_child(_fade)

	_caption = Label.new()
	_caption.position = Vector2(40, 290)
	_caption.size = Vector2(560, 56)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 14)
	_caption.add_theme_constant_override("outline_size", 5)
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.modulate.a = 0.0
	ui.add_child(_caption)

	_hint = Label.new()
	_hint.position = Vector2(432, 6)
	_hint.size = Vector2(200, 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.modulate = Color(1, 1, 1, 0.45)
	ui.add_child(_hint)

	_title_box = VBoxContainer.new()
	_title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 8)
	_title_box.visible = false
	ui.add_child(_title_box)

	var title := _centered_label(GAME_TITLE, 44, COLOR_TITLE)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.08))
	_title_box.add_child(title)
	_title_box.add_child(_centered_label("Prensesi kurtarmak için yemin ettin.", 12, Color(0.85, 0.85, 0.9)))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	_title_box.add_child(spacer)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 6)
	_title_box.add_child(_menu_box)
	_title_hint = _centered_label("", 8, Color(0.55, 0.55, 0.6))
	_title_box.add_child(_title_hint)


func _refresh_hints() -> void:
	_hint.text = InputSetup.fmt("{ok}: geç")
	_title_hint.text = InputSetup.fmt("Yukarı/Aşağı: seç    {ok}: onayla")


func _full_rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _centered_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
