extends Node2D
## Son ekran. İki son var (Memories.complete()):
##   Gerçek son: üç anı da bulundu. Bu kez şövalye unutur, ama ikisi gün doğumuna birlikte yürür.
##   İlk son: anılar eksik. Runa kurtuldu ama onu tanımıyor; oyuncu aramaya devam edebilir.

const BackdropScript := preload("res://scripts/cutscene/intro_backdrop.gd")
const GOLD := Color(0.96, 0.86, 0.56)
const MENU_TRUE := ["Tell It Again", "Rest"]
const MENU_FIRST := ["Keep Looking", "Rest"]

var _home := Game.flags.has("home")   ## The story of the mine has one ending
var _true_ending := _home or Memories.complete()
var MENU := MENU_TRUE if _true_ending else MENU_FIRST

var _ready_for_input := false   ## Yazılar belirene kadar tuşlar çalışmaz
var _index := 0
var _labels: Array[Label] = []


func _ready() -> void:
	Sound.music("title")
	var backdrop := BackdropScript.new()
	backdrop.dawn = 1.0 if _true_ending else 0.0
	if not _true_ending:
		backdrop.darkness = 1.0
		backdrop.moon_red = 1.0
	add_child(backdrop)
	var hero := _add_figure(Figure.Kind.HERO, Vector2(130, 320), 1.0)
	if _true_ending:  # they walk into the morning together
		var runa := _add_figure(Figure.Kind.RUNA, Vector2(172, 320), 1.0)
		hero.walking = true
		runa.walking = true
		var walk := create_tween().set_parallel()
		walk.tween_property(hero, "position:x", 440.0, 14.0)
		walk.tween_property(runa, "position:x", 482.0, 14.0)
		walk.chain().tween_callback(func() -> void:
			hero.walking = false
			runa.walking = false)
	else:  # she waits at a small distance, like a stranger
		_add_figure(Figure.Kind.RUNA, Vector2(214, 320), -1.0)

	var ui := CanvasLayer.new()
	add_child(ui)
	var box := Control.new()
	box.modulate.a = 0.0
	ui.add_child(box)
	if _true_ending:
		var title := UiStyle.game_title(60)
		title.size = Vector2(640, 70)
		title.position = Vector2(0, 10)
		box.add_child(title)
	else:
		_add_label(box, "Who Are You?", 40, 26, GOLD, true)
	_add_label(box, _home_text() if _home else "\"Then I will tell you who I am. Every time.\"" if _true_ending \
			else "Runa is safe, but she does not know you yet. Memories found: %d of %d." % [Memories.count(), Memories.ORDER.size()], 14, 100, Color.WHITE)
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


func _home_text() -> String:
	return Lang.t("%d of %d came home with her.%s") % [People.freed(), People.TAKEN.size(), Lang.t(" The town sleeps with every lamp lit.") if People.freed() == People.TAKEN.size() else ""]


func stats_text() -> String:
	var seconds := int(Game.play_time)
	return Lang.t("The journey: %d min %02d s      Fallen: %d times      Gold: %d") % [seconds / 60, seconds % 60, Game.deaths, Game.gold]


func _add_figure(kind: Figure.Kind, pos: Vector2, side: float) -> Figure:
	var f := Figure.new()
	f.kind = kind
	f.position = pos
	f.scale = Vector2(side * 1.6, 1.6)
	add_child(f)
	return f


func _add_label(parent: Control, text: String, font_size: int, y: float, color: Color, title := false) -> Label:
	var l := Label.new()
	l.text = Lang.t(text)
	l.position = Vector2(0, y)
	l.size = Vector2(640, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	if title:
		UiStyle.make_title(l, 60, color)
	parent.add_child(l)
	return l


func _refresh() -> void:
	for i in _labels.size():
		_labels[i].text = "›  %s  ‹" % Lang.t(MENU[i]) if i == _index else Lang.t(MENU[i])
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
		Game.keep_state = not _true_ending  # first ending: everything stays, Morvath is waiting again
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/intro.tscn")
