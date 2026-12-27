extends CanvasLayer
const Icons := preload("res://scripts/art/icons.gd")
const TITLE_SIZE := 44
const LAMP := preload("res://assets/props/lantern.png")

## Ekran göstergeleri: can kalpleri, alınan market eşyaları, altın sayacı, ilk girişte oda adı, tuş ipuçları.

var _canvas: Control
var _title: RichTextLabel
var _title_tween: Tween
var _gold_shown := 0.0
var _gold_bump := 0.0
var _hurt := 0.0          ## The hearts shake after a hit
var _time := 0.0
var _old_hp := 0
var _toast: Label
var _toast_tween: Tween
var _boss_name := ""
var _boss_marks := []     ## Faz değişim yerleri (0..1), can çubuğunda çentik olarak görünür
var _bars := 0.0          ## Sinema şeritleri: 0 yok, 1 tam
var _subtitle: Label
var _subtitle_tween: Tween
var _boss_hp := 0.0
var _boss_hp_shown := 0.0
var _boss_max := 1.0
var _boss_alpha := 0.0
var _boss_tween: Tween
var _hint: Label
var _quest_alpha := 0.0
var _line: Label             ## Text of a scene
var _line_tween: Tween
var _quest_done := 0.0   ## Görev bitince yeşil kalıp sönmeden önceki süre
var _quest_text := ""
var _last_state := []     ## Son çizilen değerler: değişmediyse yeniden çizilmez


func _ready() -> void:
	layer = 5
	add_to_group("hud")
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)

	_title = UiStyle.rich_title(TITLE_SIZE)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	_title.position = Vector2(0, 84)
	_title.size = Vector2(640, 40)
	_title.modulate.a = 0.0
	add_child(_title)

	_subtitle = Label.new()
	_subtitle.position = Vector2(0, 130)
	_subtitle.size = Vector2(640, 40)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_constant_override("outline_size", 6)
	_subtitle.add_theme_color_override("font_outline_color", UiStyle.INK)
	_subtitle.modulate.a = 0.0
	_subtitle.add_theme_font_size_override("font_size", 15)
	_subtitle.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	add_child(_subtitle)

	_hint = Label.new()
	_hint.position = Vector2(8, 344)
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.modulate = Color(1, 1, 1, 0.45)
	add_child(_hint)

	_toast = Label.new()
	_toast.position = Vector2(0, 142)
	_toast.size = Vector2(640, 20)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 15)
	_toast.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	_toast.add_theme_constant_override("outline_size", 5)
	_toast.add_theme_color_override("font_outline_color", UiStyle.INK)
	_toast.modulate.a = 0.0
	add_child(_toast)

	_gold_shown = Game.gold
	Game.gold_changed.connect(func(_total: int) -> void: _gold_bump = 0.2)


func _process(delta: float) -> void:
	_time += delta
	_hurt = maxf(_hurt - delta, 0.0)
	if Game.hp < _old_hp:
		_hurt = 0.35
	_old_hp = Game.hp
	var speed := maxf(30.0, absf(Game.gold - _gold_shown) * 5.0)
	_gold_shown = move_toward(_gold_shown, Game.gold, speed * delta)
	_gold_bump = maxf(_gold_bump - delta, 0.0)
	# Görev kutusu: biten görev 2 saniye yeşil kalır, sonra sıradaki görev yazılır
	var quest: String = Game.current_quest()
	if quest == _quest_text and quest != "":
		_quest_done = 2.0
	else:
		_quest_done = maxf(_quest_done - delta, 0.0)
		if _quest_done <= 0.0 and quest != "":
			_quest_text = quest
	_quest_alpha = move_toward(_quest_alpha, 1.0 if _quest_done > 0.0 else 0.0, delta * 1.5)
	_boss_hp_shown = move_toward(_boss_hp_shown, _boss_hp, maxf(4.0, absf(_boss_hp_shown - _boss_hp) * 3.0) * delta)
	var k := func(a: String) -> String: return InputSetup.prompt(a)
	_hint.text = Lang.t("%s: sword   %s: bow   %s: block   %s: jump   ") % [k.call("attack"), k.call("bow"), k.call("block"), k.call("jump")] \
			+ (Lang.t("%s: dash   ") % k.call("dash") if Game.has_ability("dash") else "") \
			+ (Lang.t("%s: potion   ") % k.call("potion") if Game.potions > 0 else "") \
			+ Lang.t("%s: interact   %s: map   %s: menu") % [k.call("interact"), k.call("map"), InputSetup.fmt("{menu}")]
	# Sadece gösterilen bir değer değişince yeniden çiz
	if _hurt > 0.0 or Game.hp == 1:
		_canvas.queue_redraw()
	var state := [_gold_shown, _gold_bump, _quest_alpha, _quest_text, quest, _boss_hp_shown, _boss_hp, _boss_alpha,
			Game.hp, Game.max_hp, Game.potions, Game.arrows, Game.max_arrows(), Game.endless_arrows, Game.purchased.size(), Game.chapter, Game.flags.size(), InputSetup.using_pad, _bars, Memories.count(), Lang.language]
	if state != _last_state:
		_last_state = state
		_canvas.queue_redraw()


func show_room_title(text: String) -> void:
	text = Lang.t(text)
	_title.position.y = 84 - UiStyle.title_drop(text, TITLE_SIZE)
	_title.text = "[center]%s[/center]" % UiStyle.title_text(text, TITLE_SIZE)
	if _title_tween:
		_title_tween.kill()
	_title.modulate.a = 0.0
	_title_tween = create_tween()
	_title_tween.tween_property(_title, "modulate:a", 1.0, 0.5)
	_title_tween.tween_interval(1.6)
	_title_tween.tween_property(_title, "modulate:a", 0.0, 0.8)


## Kısa bilgi mesajı (anahtar bulundu, yeni yetenek vb.)
func show_toast(text: String, duration := 3.0) -> void:
	_hide_subtitle()  # they stand at the same place
	_toast.text = Lang.t(text)
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.3)
	_toast_tween.tween_interval(duration)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


## Hikâye satırlarını sırayla gösterir.
func show_lines(lines: Array, hold := 3.4) -> void:
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 0.0
	_toast_tween = create_tween()
	for line: String in lines:
		_toast_tween.tween_callback(func() -> void: _toast.text = Lang.t(line))
		_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.35)
		_toast_tween.tween_interval(hold)
		_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.45)


## Oda değişince eski odanın mesajı kalmasın.
func clear_toast() -> void:
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 0.0


func _draw_quest(c: Control, text: String, done: bool, a: float) -> void:
	text = Lang.t(text)
	var font := ThemeDB.fallback_font
	var wide := maxf(ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 34.0, 124.0)
	var r := Rect2(630 - wide, 10, wide, 32)
	var col := Color(0.45, 0.95, 0.5, a) if done else Color(0.92, 0.93, 0.97, a)
	var frame := UiStyle.small_box()
	frame.modulate_color.a = a
	c.draw_style_box(frame, r.grow(2))
	c.draw_string(font, r.position + Vector2(10, 12), Lang.t("FOR RUNA"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.96, 0.84, 0.5, a))
	var m := r.position + Vector2(14, 22)
	if done:
		c.draw_circle(m, 4.2, Color(0.3, 0.7, 0.36, a))
		c.draw_polyline(PackedVector2Array([m + Vector2(-2, 0), m + Vector2(-0.5, 1.8), m + Vector2(2.3, -1.8)]), Color(1, 1, 1, a), 1.3, true)
	else:
		c.draw_arc(m, 3.8, 0, TAU, 18, Color(0.6, 0.62, 0.7, a), 1.0, true)
	c.draw_string(font, r.position + Vector2(24, 25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)


func show_boss(boss_name: String, hp: int, max_hp: int, subtitle := "", marks := []) -> void:
	_boss_name = Lang.t(boss_name)
	_boss_marks = marks
	_subtitle.text = Lang.t(subtitle)
	clear_toast()
	_subtitle_tween = create_tween()
	_subtitle_tween.tween_property(_subtitle, "modulate:a", 1.0, 0.7)
	_subtitle_tween.tween_interval(1.4)
	_subtitle_tween.tween_property(_subtitle, "modulate:a", 0.0, 0.8)
	_boss_max = maxf(max_hp, 1)
	_boss_hp = hp
	_boss_hp_shown = hp
	_fade_boss_bar(1.0)
	show_room_title(boss_name)


func update_boss(hp: int, _max_hp: int) -> void:
	_boss_hp = maxf(hp, 0)


func _hide_subtitle() -> void:
	if _subtitle_tween:
		_subtitle_tween.kill()
	_subtitle.modulate.a = 0.0


func hide_boss() -> void:
	_hide_subtitle()
	_boss_hp = 0.0
	_fade_boss_bar(0.0)


## A line in a scene, like the text of a film: over the lower black bar.
func scene_line(text: String, color: Color, seconds: float) -> void:
	if _line == null:
		_line = Label.new()
		_line.size = Vector2(600, 20)
		_line.position = Vector2(20, 299)
		_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line.add_theme_font_size_override("font_size", 17)
		_line.add_theme_constant_override("outline_size", 6)
		_line.add_theme_color_override("font_outline_color", Color(0.03, 0.01, 0.04))
		add_child(_line)
	_line.text = Lang.t(text)
	_line.add_theme_color_override("font_color", color)
	if _line_tween:
		_line_tween.kill()
	_line.modulate.a = 0.0
	_line_tween = create_tween()
	_line_tween.tween_property(_line, "modulate:a", 1.0, 0.2)
	_line_tween.tween_interval(seconds)
	_line_tween.tween_property(_line, "modulate:a", 0.0, 0.35)


## Boss sahnesinde üstten ve alttan siyah şerit.
func letterbox(on: bool) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "_bars", 1.0 if on else 0.0, 0.35)


func _fade_boss_bar(alpha: float) -> void:
	if _boss_tween:
		_boss_tween.kill()  # önceki geçiş bitmediyse karışmasın
	_boss_tween = create_tween()
	_boss_tween.tween_property(self, "_boss_alpha", alpha, 0.8)


func _draw_hud() -> void:
	var c := _canvas
	if _bars > 0.0:
		c.draw_rect(Rect2(0, 0, 640, 34 * _bars), Color.BLACK)
		c.draw_rect(Rect2(0, 360 - 34 * _bars, 640, 34 * _bars), Color.BLACK)
	# One lamp for everyone who was taken: lit when they are home
	if Game.flags.has("met_lenny"):
		for i in People.TAKEN.size():
			var lit := People.freed() > i
			var at := Vector2(556 + i * 16, 340)
			if lit:
				Art.glow(c, at + Vector2(6, 6), 13.0, Color(1.0, 0.75, 0.35, 0.6))
			c.draw_texture(LAMP, at, Color.WHITE if lit else Color(0.25, 0.27, 0.34, 0.75))
	# Aren, his hearts and what he carries
	var shake := Vector2(roundf(sin(_hurt * 60.0) * 2.0), 0) if _hurt > 0.0 else Vector2.ZERO
	c.draw_style_box(UiStyle.small_box(), Rect2(Vector2(26, 8) + shake, Vector2(22 + Game.max_hp * 14, 22)))
	for i in Game.max_hp:
		var beat := 1 if Game.hp == 1 and i == 0 and fmod(_time, 0.8) < 0.15 else 0  # the last heart beats
		Icons.put(c, Icons.HEART if i < Game.hp else Icons.HEART_EMPTY, Vector2(50 + i * 14, 19 - beat) + shake)
	c.draw_texture(Icons.MEDALLION, Vector2(5, 3) + shake)
	Icons.put(c, Icons.COIN, Vector2(49, 40 - int(_gold_bump * 12.0)))
	var gold := str(int(round(_gold_shown)))
	var font := ThemeDB.fallback_font
	c.draw_string_outline(font, Vector2(57, 45), gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, UiStyle.INK)
	c.draw_string(font, Vector2(57, 45), gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiStyle.LAMP)
	var x := 66.0 + font.get_string_size(gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	for i in Game.potions:
		Icons.item(c, "potion", Vector2(x + 5 + i * 11, 40))
	if Game.potions > 0:
		var key_name := InputSetup.prompt("potion")
		c.draw_string_outline(font, Vector2(x + 2 + Game.potions * 11, 44), key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, UiStyle.INK)
		c.draw_string(font, Vector2(x + 2 + Game.potions * 11, 44), key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiStyle.FADED)
	for i in Game.max_arrows():
		Icons.put(c, Icons.ARROW if i < Game.arrows or Game.endless_arrows else Icons.ARROW_EMPTY, Vector2(48 + i * 7, 57))
	var row := 76.0
	var n := 0
	for item: Dictionary in Game.SHOP_ITEMS:
		if item["once"] and Game.purchased.has(item["id"]):
			Icons.item(c, item["id"], Vector2(52 + n * 19, row))
			n += 1
	row += 18.0
	# Toplanan anahtar parçaları (mühür açılana kadar)
	var key: Dictionary = Game.KEYS[Game.chapter]
	var pieces := Game.key_pieces(Game.chapter)
	if pieces > 0 and not Game.visited.has("village_street") and not Game.flags.has(key["seal"]):
		for i in key["rooms"].size():
			var kp := Vector2(18 + i * 12, row)
			var kc: Color = key["color"] if i < pieces else Color(0.4, 0.4, 0.48, 0.7)
			c.draw_arc(kp + Vector2(0, -3), 2.6, 0, TAU, 12, kc, 1.3)
			c.draw_line(kp, kp + Vector2(0, 6), kc, 1.3)
			c.draw_line(kp + Vector2(0, 5), kp + Vector2(2.4, 5), kc, 1.2)
	if _quest_alpha > 0.01:
		_draw_quest(c, _quest_text, Game.current_quest() != _quest_text, _quest_alpha * (1.0 - _boss_alpha))
	# Boss can çubuğu
	if _boss_alpha > 0.01:
		var a := _boss_alpha
		var bar := Rect2(140, 24, 356, 8)
		c.draw_string_outline(UiStyle.TITLE_FONT, Vector2(0, 17), _boss_name, HORIZONTAL_ALIGNMENT_CENTER, 640, 20, 4, Color(0, 0, 0, a))
		c.draw_string(UiStyle.TITLE_FONT, Vector2(0, 17), _boss_name, HORIZONTAL_ALIGNMENT_CENTER, 640, 20,
				Color(0.96, 0.88, 1.0, a))
		c.draw_rect(bar.grow(3), Color(0.02, 0.01, 0.04, 0.85 * a))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _boss_hp_shown / _boss_max, bar.size.y)), Color(1.0, 0.92, 0.75, 0.8 * a))
		var full := bar.size.x * _boss_hp / _boss_max
		c.draw_rect(Rect2(bar.position, Vector2(full, bar.size.y)), Color(0.58, 0.12, 0.26, a))
		c.draw_rect(Rect2(bar.position, Vector2(full, 3)), Color(0.86, 0.26, 0.38, a))
		for mark: float in _boss_marks:
			c.draw_rect(Rect2(bar.position.x + bar.size.x * mark - 1, bar.position.y - 2, 2, bar.size.y + 4), Color(0.95, 0.85, 0.6, a))
		c.draw_rect(bar.grow(3), Color(0.72, 0.6, 0.42, a), false, 1.0)
