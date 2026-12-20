extends CanvasLayer
const Icons := preload("res://scripts/art/icons.gd")

## Ekran göstergeleri: can kalpleri, alınan market eşyaları, altın sayacı, ilk girişte oda adı, tuş ipuçları.

var _canvas: Control
var _title: Label
var _title_tween: Tween
var _gold_shown := 0.0
var _gold_bump := 0.0
var _toast: Label
var _toast_tween: Tween
var _boss_name := ""
var _boss_hp := 0.0
var _boss_hp_shown := 0.0
var _boss_max := 1.0
var _boss_alpha := 0.0
var _boss_tween: Tween
var _hint: Label
var _quest_alpha := 0.0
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

	_title = Label.new()
	_title.position = Vector2(0, 96)
	_title.size = Vector2(640, 40)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.08))
	_title.modulate.a = 0.0
	add_child(_title)

	_hint = Label.new()
	_hint.position = Vector2(8, 344)
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.modulate = Color(1, 1, 1, 0.45)
	add_child(_hint)

	_toast = Label.new()
	_toast.position = Vector2(0, 142)
	_toast.size = Vector2(640, 20)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 12)
	_toast.add_theme_color_override("font_color", Color(0.95, 0.88, 1.0))
	_toast.add_theme_constant_override("outline_size", 5)
	_toast.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.12))
	_toast.modulate.a = 0.0
	add_child(_toast)

	_gold_shown = Game.gold
	Game.gold_changed.connect(func(_total: int) -> void: _gold_bump = 0.2)


func _process(delta: float) -> void:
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
	_hint.text = "%s: saldır   %s: zıpla   " % [k.call("attack"), k.call("jump")] \
			+ ("%s: atıl   " % k.call("dash") if Game.has_ability("dash") else "") \
			+ ("%s: iksir   " % k.call("potion") if Game.potions > 0 else "") \
			+ "%s: etkileşim   %s: harita   %s: menü" % [k.call("interact"), k.call("map"), InputSetup.fmt("{menu}")]
	# Sadece gösterilen bir değer değişince yeniden çiz
	var state := [_gold_shown, _gold_bump, _quest_alpha, _quest_text, quest, _boss_hp_shown, _boss_hp, _boss_alpha,
			Game.hp, Game.max_hp, Game.potions, Game.purchased.size(), Game.chapter, Game.flags.size(), InputSetup.using_pad]
	if state != _last_state:
		_last_state = state
		_canvas.queue_redraw()


func show_room_title(text: String) -> void:
	_title.text = text
	if _title_tween:
		_title_tween.kill()
	_title.modulate.a = 0.0
	_title_tween = create_tween()
	_title_tween.tween_property(_title, "modulate:a", 1.0, 0.5)
	_title_tween.tween_interval(1.6)
	_title_tween.tween_property(_title, "modulate:a", 0.0, 0.8)


## Kısa bilgi mesajı (anahtar bulundu, yeni yetenek vb.)
func show_toast(text: String, duration := 3.0) -> void:
	_toast.text = text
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
		_toast_tween.tween_callback(func() -> void: _toast.text = line)
		_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.35)
		_toast_tween.tween_interval(hold)
		_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.45)


## Oda değişince eski odanın mesajı kalmasın.
func clear_toast() -> void:
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 0.0


func _draw_quest(c: Control, text: String, done: bool, a: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(506, 10, 124, 32)
	var col := Color(0.45, 0.95, 0.5, a) if done else Color(0.92, 0.93, 0.97, a)
	c.draw_rect(r, Color(0.04, 0.045, 0.07, 0.78 * a))
	c.draw_rect(r, Color(0.96, 0.84, 0.5, 0.35 * a), false, 1.0)
	c.draw_string(font, r.position + Vector2(10, 12), "GÖREV", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.96, 0.84, 0.5, a))
	var m := r.position + Vector2(14, 22)
	if done:
		c.draw_circle(m, 4.2, Color(0.3, 0.7, 0.36, a))
		c.draw_polyline(PackedVector2Array([m + Vector2(-2, 0), m + Vector2(-0.5, 1.8), m + Vector2(2.3, -1.8)]), Color(1, 1, 1, a), 1.3, true)
	else:
		c.draw_arc(m, 3.8, 0, TAU, 18, Color(0.6, 0.62, 0.7, a), 1.0, true)
	c.draw_string(font, r.position + Vector2(24, 25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


func show_boss(boss_name: String, hp: int, max_hp: int) -> void:
	_boss_name = boss_name
	_boss_max = maxf(max_hp, 1)
	_boss_hp = hp
	_boss_hp_shown = hp
	_fade_boss_bar(1.0)
	show_room_title(boss_name)


func update_boss(hp: int, _max_hp: int) -> void:
	_boss_hp = maxf(hp, 0)


func hide_boss() -> void:
	_boss_hp = 0.0
	_fade_boss_bar(0.0)


func _fade_boss_bar(alpha: float) -> void:
	if _boss_tween:
		_boss_tween.kill()  # önceki geçiş bitmediyse karışmasın
	_boss_tween = create_tween()
	_boss_tween.tween_property(self, "_boss_alpha", alpha, 0.8)


func _draw_hud() -> void:
	var c := _canvas
	# Can kalpleri
	for i in Game.max_hp:
		Icons.heart(c, Vector2(18 + i * 17, 18), 1.05, i < Game.hp)
	# Tüccardan alınan kalıcı eşyalar
	var row := 38.0
	var n := 0
	for item: Dictionary in Game.SHOP_ITEMS:
		if item["once"] and Game.purchased.has(item["id"]):
			Icons.item(c, item["id"], Vector2(18 + n * 19, row), 0.95)
			n += 1
	if n > 0:
		row += 20.0
	# Altın
	var gp := Vector2(18, row)
	c.draw_circle(gp, 5.0, Color(0.8, 0.55, 0.1))
	c.draw_circle(gp, 3.8, Color(1.0, 0.84, 0.28))
	c.draw_circle(gp + Vector2(-1, -1), 1.2, Color(1, 1, 0.85))
	var size := 12 + int(_gold_bump * 15.0)
	c.draw_string(ThemeDB.fallback_font, Vector2(28, row + 4), str(int(round(_gold_shown))),
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 0.92, 0.65))
	# Taşınan iksirler
	row += 20.0
	if Game.potions > 0:
		for i in Game.potions:
			Icons.flask(c, Vector2(18 + i * 13, row))
		c.draw_string(ThemeDB.fallback_font, Vector2(16 + Game.potions * 13, row + 4), InputSetup.prompt("potion"),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.95, 0.85, 0.7))
		row += 19.0
	# Toplanan anahtar parçaları (mühür açılana kadar)
	var key: Dictionary = Game.KEYS[Game.chapter]
	var pieces := Game.key_pieces(Game.chapter)
	if pieces > 0 and not Game.flags.has(key["seal"]):
		for i in key["rooms"].size():
			var kp := Vector2(18 + i * 12, row)
			var kc: Color = key["color"] if i < pieces else Color(0.4, 0.4, 0.48, 0.7)
			c.draw_arc(kp + Vector2(0, -3), 2.6, 0, TAU, 12, kc, 1.3)
			c.draw_line(kp, kp + Vector2(0, 6), kc, 1.3)
			c.draw_line(kp + Vector2(0, 5), kp + Vector2(2.4, 5), kc, 1.2)
	if _quest_alpha > 0.01:
		_draw_quest(c, _quest_text, Game.current_quest() != _quest_text, _quest_alpha)
	# Boss can çubuğu
	if _boss_alpha > 0.01:
		var a := _boss_alpha
		var bar := Rect2(170, 322, 300, 7)
		c.draw_string(ThemeDB.fallback_font, Vector2(0, 316), _boss_name, HORIZONTAL_ALIGNMENT_CENTER, 640, 10,
				Color(0.85, 0.7, 1.0, a))
		c.draw_rect(bar.grow(1.5), Color(0, 0, 0, 0.7 * a))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _boss_hp_shown / _boss_max, bar.size.y)), Color(0.95, 0.85, 1.0, 0.5 * a))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _boss_hp / _boss_max, bar.size.y)), Color(0.6, 0.25, 0.9, a))
		c.draw_rect(bar.grow(1.5), Color(0.7, 0.55, 0.85, 0.6 * a), false, 1.0)
