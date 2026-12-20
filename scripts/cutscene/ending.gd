extends Node2D
## Son ekran: gün doğarken şövalye ve Elara, "SON" yazısı, oyun istatistikleri ve menü.

const BackdropScript := preload("res://scripts/cutscene/intro_backdrop.gd")
const GOLD := Color(0.96, 0.86, 0.56)
const MENU := ["Yeni Oyun", "Başlık Ekranı"]

var _ready_for_input := false   ## Yazılar belirene kadar tuşlar çalışmaz
var _index := 0
var _labels: Array[Label] = []


func _ready() -> void:
	Sound.music("title")
	var backdrop := BackdropScript.new()
	backdrop.dawn = 1.0
	add_child(backdrop)
	_add_figure(Figure.Kind.KNIGHT, Vector2(130, 320), 1.0)
	var elara := _add_figure(Figure.Kind.PRINCESS, Vector2(162, 320), -1.0)
	elara.crown = Game.flags.has("elara_crown")

	var ui := CanvasLayer.new()
	add_child(ui)
	var box := Control.new()
	box.modulate.a = 0.0
	ui.add_child(box)
	_add_label(box, "SON", 44, 40, GOLD)
	_add_label(box, "Yemin tutuldu. Prenses Elara kurtuldu.", 14, 100, Color.WHITE)
	_add_label(box, stats_text(), 11, 128, Color(0.95, 0.93, 0.9))
	for i in MENU.size():
		_labels.append(_add_label(box, MENU[i], 14, 170 + i * 24, Color.WHITE))
	_refresh()

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(640, 360)
	ui.add_child(black)
	var t := create_tween()
	t.tween_property(black, "color:a", 0.0, 2.0)
	t.tween_property(box, "modulate:a", 1.0, 1.0)
	t.tween_callback(func() -> void: _ready_for_input = true)


func stats_text() -> String:
	var seconds := int(Game.play_time)
	return "Süre: %d dk %02d sn      Ölüm: %d      Altın: %d" % [seconds / 60, seconds % 60, Game.deaths, Game.gold]


func _add_figure(kind: Figure.Kind, pos: Vector2, side: float) -> Figure:
	var f := Figure.new()
	f.kind = kind
	f.position = pos
	f.scale = Vector2(side * 1.6, 1.6)
	add_child(f)
	return f


func _add_label(parent: Control, text: String, font_size: int, y: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(640, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	parent.add_child(l)
	return l


func _refresh() -> void:
	for i in _labels.size():
		_labels[i].text = "›  %s  ‹" % MENU[i] if i == _index else MENU[i]
		_labels[i].add_theme_color_override("font_color", GOLD if i == _index else Color.WHITE)


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	if InputSetup.menu_dir(event) != 0:
		_index = 1 - _index
		Sound.play("menu")
		_refresh()
	elif InputSetup.menu_accept(event):
		_choose()


func _choose() -> void:
	_ready_for_input = false
	if _index == 0:
		Game.continue_requested = false  # dünya kurulurken sıfırdan başlar
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/intro.tscn")
