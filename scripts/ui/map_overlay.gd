extends CanvasLayer
signal closed

## Dünya haritası (Tab ya da Esc menüsü). Keşfedilen bütün bölgeler tek haritadadır; girilmemiş odalar kilitli görünür.
## Bulunulan bölgede açılır. Büyüt / küçült: zıpla / saldır tuşları ya da fare tekerleği. Kaydır: yön tuşları ya da fareyle sürükle.
## Girilmiş odalarda iç yapı, vagon durakları, tüccar ve oyuncunun yeri çizilir.

const TILE := 16
const AREA := Rect2(20, 40, 600, 278)  ## Haritanın çizildiği alan
const ZOOM_STEP := 1.45
const COLOR_GOLD := Color(1.0, 0.85, 0.4)
const REGIONS := {1: "Kale", 2: "Kristal Derinlikler"}

var world: Node  ## world.gd (aktif oda ve oyuncu için)

var _canvas: Control
var _t := 0.0
var _scale := 2.0
var _center := Vector2.ZERO        ## Ekranın ortasına gelen harita noktası (karo)
var _goal_scale := 2.0
var _goal_center := Vector2.ZERO
var _origin := Vector2.ZERO
var _panned := false               ## Oyuncu haritayı elle kaydırdı: büyütünce karaktere ortalama


func _init() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_map)
	add_child(_canvas)


static func room_size(d: Dictionary) -> Vector2i:
	var w := 0
	for row: String in d["map"]:
		w = maxi(w, row.length())
	return Vector2i(w, d["map"].size())


func _shown(d: Dictionary) -> bool:
	if d.get("secret", false) and not Game.flags.has("lenny_told") and not Game.flags.has("morvath_met"):
		return false  # taht odasını Lenny söyleyene kadar haritada gösterme
	return not d.get("hidden", false) and world != null and world.chapter_known(d.get("chapter", 1))


## Görünen odaların kapladığı alan (karo). ch: 0 ise bütün bölgeler.
func _bounds(ch := 0) -> Rect2:
	var bounds := Rect2()
	var first := true
	for id: String in RoomDB.ROOMS:
		var d: Dictionary = RoomDB.ROOMS[id]
		if not _shown(d) or (ch > 0 and d.get("chapter", 1) != ch):
			continue
		var r := Rect2(Rect2i(d["world"], room_size(d)))
		bounds = r if first else bounds.merge(r)
		first = false
	return bounds


func _fit_scale(b: Rect2) -> float:
	return minf((AREA.size.x - 16.0) / b.size.x, (AREA.size.y - 28.0) / b.size.y)


func _zoom(factor: float) -> void:
	var low := _fit_scale(_bounds())
	_goal_scale = clampf(_goal_scale * factor, low, 7.0)
	if _goal_scale <= low:
		_panned = false
	if factor > 1.0 and not _panned:  # oyuncunun olduğu yere yaklaş
		_goal_center = Vector2(world.room.data["world"]) + world.player.global_position / TILE
	_clamp_center()


## Harita ekrandan tamamen çıkmasın; sığıyorsa ortada dursun.
func _clamp_center() -> void:
	var b := _bounds()
	var half := AREA.size * 0.5 / _goal_scale
	for axis in 2:
		var lo: float = b.position[axis] + half[axis] - 12.0
		var hi: float = b.end[axis] - half[axis] + 12.0
		_goal_center[axis] = clampf(_goal_center[axis], lo, hi) if lo < hi else b.get_center()[axis]


func _input(event: InputEvent) -> void:
	if InputSetup.pressed(event, "map"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif not visible:
		return
	elif InputSetup.menu_cancel(event):
		close()
		get_viewport().set_input_as_handled()
	elif _zoom_key(event, "jump", JOY_BUTTON_A) or _wheel(event, MOUSE_BUTTON_WHEEL_UP):
		_zoom(ZOOM_STEP)
		get_viewport().set_input_as_handled()
	elif _zoom_key(event, "attack", JOY_BUTTON_X) or _wheel(event, MOUSE_BUTTON_WHEEL_DOWN):
		_zoom(1.0 / ZOOM_STEP)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_panned = true
		_goal_center -= event.relative / _scale
		_clamp_center()
		_center = _goal_center  # sürüklerken gecikmesin


## Kolda büyüt/küçült hep A/X'tir; klavyede zıpla/saldır tuşlarıdır.
func _zoom_key(event: InputEvent, action: String, button: JoyButton) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index == button
	return not event is InputEventJoypadMotion and event.is_action_pressed(action)


func _wheel(event: InputEvent, button: int) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == button


func open() -> void:
	if get_tree().paused:
		return  # başka bir menü açık
	visible = true
	_panned = false
	var here := _bounds(Game.chapter)
	_goal_scale = _fit_scale(here)
	_goal_center = here.get_center()
	_clamp_center()
	_scale = _goal_scale
	_center = _goal_center
	_origin = AREA.get_center() - _center * _scale
	get_tree().paused = true
	_canvas.queue_redraw()


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		var pan := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if pan != Vector2.ZERO:
			_panned = true
			_goal_center += pan * 320.0 / _goal_scale * delta
			_clamp_center()
		var k := 1.0 - exp(-14.0 * delta)
		_scale = lerpf(_scale, _goal_scale, k)
		_center = _center.lerp(_goal_center, k)
		_origin = AREA.get_center() - _center * _scale
		_canvas.queue_redraw()


# ------------------------------------------------------------------ Çizim

func _draw_map() -> void:
	var c := _canvas
	var font := ThemeDB.fallback_font
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.02, 0.035, 0.95))
	for id: String in RoomDB.ROOMS:
		var d: Dictionary = RoomDB.ROOMS[id]
		if not _shown(d):
			continue
		var r := Rect2(_origin + Vector2(d["world"]) * _scale, Vector2(room_size(d)) * _scale)
		if Game.visited.has(id):
			_draw_visited(c, d, r)
			if d["map"].any(func(row: String) -> bool: return row.contains("K")) and not Game.flags.has("key_piece:" + id):
				_icon_key(c, r.get_center() + Vector2(0, 3), d.get("chapter", 1))
		else:
			_draw_locked(c, r)
		if d.get("secret", false) and not Game.bosses.has("morvath"):
			c.draw_arc(r.get_center(), 12.0 + sin(_t * 4.0) * 2.0, 0, TAU, 32, Color(1.0, 0.3, 0.35), 2.0)  # hedef işareti

	# Bulunduğun oda ve oyuncu
	for ch: int in REGIONS:
		if world.chapter_known(ch):
			var b := _bounds(ch)
			var at := _origin + Vector2(b.position.x, b.position.y) * _scale
			c.draw_string(font, at + Vector2(0, -5), REGIONS[ch], HORIZONTAL_ALIGNMENT_CENTER, b.size.x * _scale, 11, Color(COLOR_GOLD, 0.8))

	if world.room and world.player:
		var d: Dictionary = RoomDB.ROOMS[world.room.id]
		var r := Rect2(_origin + Vector2(d["world"]) * _scale, Vector2(room_size(d)) * _scale)
		c.draw_rect(r.grow(1.0), COLOR_GOLD, false, 1.5)
		var p: Vector2 = r.position + world.player.global_position / TILE * _scale
		var blink := 0.6 + 0.4 * sin(_t * 6.0)
		c.draw_circle(p, 4.0, Color(1, 1, 1, 0.25 * blink))
		c.draw_circle(p, 2.2, Color(1, 1, 1, blink))

	# Üst ve alt şerit: yakınlaştırılmış harita yazıların altında kalsın
	var bar := Color(0.02, 0.02, 0.035)
	c.draw_rect(Rect2(0, 0, 640, 34), bar)
	c.draw_rect(Rect2(0, 320, 640, 40), bar)
	c.draw_string(font, Vector2(0, 24), "HARİTA", HORIZONTAL_ALIGNMENT_CENTER, 640, 16, COLOR_GOLD)

	# Açıklama
	var y := 334.0
	_icon_station(c, Vector2(40, y - 3))
	c.draw_string(font, Vector2(52, y), "Vagon Durağı", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.8, 0.8, 0.85))
	_icon_shop(c, Vector2(150, y - 3))
	c.draw_string(font, Vector2(160, y), "Lenny", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.8, 0.8, 0.85))
	_icon_lock(c, Vector2(222, y - 3))
	c.draw_string(font, Vector2(232, y), "Keşfedilmedi", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.8, 0.8, 0.85))
	_icon_key(c, Vector2(312, y - 3), Game.chapter)
	c.draw_string(font, Vector2(322, y), "Alınmamış anahtar", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.8, 0.8, 0.85))
	c.draw_string(font, Vector2(0, 351), InputSetup.fmt(
			"{buyut}: büyüt    {kucult}: küçült (bütün harita)    Yönler: kaydır    {map} / {geri}: kapat"), HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(0.68, 0.68, 0.75))


func _draw_visited(c: Control, d: Dictionary, r: Rect2) -> void:
	c.draw_rect(r, Color(0.1, 0.11, 0.17))
	var rows: Array = d["map"]
	var wall := Color(0.45, 0.5, 0.64)
	var station := Vector2(-1, -1)
	var shop := Vector2(-1, -1)
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			var ch := row[x]
			if ch == "#" or ch == "X":
				var start := x
				while x < row.length() and (row[x] == "#" or row[x] == "X"):
					x += 1
				c.draw_rect(Rect2(r.position + Vector2(start, y) * _scale, Vector2(x - start, 1) * _scale), wall)
				continue
			if ch == "^":
				c.draw_rect(Rect2(r.position + Vector2(x, y) * _scale, Vector2(_scale, _scale)), Color(0.8, 0.3, 0.35))
			elif ch == "-":
				c.draw_rect(Rect2(r.position + Vector2(x, y) * _scale, Vector2(_scale, _scale * 0.4)), Color(0.55, 0.42, 0.28))
			elif ch == "S":
				station = Vector2(x, y)
			elif ch == "M":
				shop = Vector2(x, y)
			x += 1
	if station.x >= 0:
		_icon_station(c, r.position + (station + Vector2(0.5, -1)) * _scale)
	if shop.x >= 0:
		_icon_shop(c, r.position + (shop + Vector2(0.5, -1)) * _scale)
	# Oda adı: oda küçük görünürken yazı da küçülür, sığmıyorsa yazılmaz
	var font := ThemeDB.fallback_font
	var size := clampi(int(_scale * 3.6), 5, 10)
	while size >= 5 and font.get_string_size(str(d["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 2.0:
		size -= 1
	if size >= 5:
		c.draw_string(font, r.position + Vector2(0, maxf(3.0, _scale + 1.0) + size), str(d["name"]),
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, Color(0.85, 0.85, 0.9, 0.85))


func _draw_locked(c: Control, r: Rect2) -> void:
	c.draw_rect(r, Color(0.05, 0.05, 0.07))
	c.draw_rect(r, Color(0.26, 0.26, 0.32), false, 1.0)
	_icon_lock(c, r.get_center())


func _icon_lock(c: Control, p: Vector2) -> void:
	var col := Color(0.55, 0.55, 0.62)
	c.draw_arc(p + Vector2(0, -2), 3.5, PI, TAU, 10, col, 1.5)
	c.draw_line(p + Vector2(-3.5, -2), p + Vector2(-3.5, 0), col, 1.5)
	c.draw_line(p + Vector2(3.5, -2), p + Vector2(3.5, 0), col, 1.5)
	c.draw_rect(Rect2(p + Vector2(-5, 0), Vector2(10, 7)), col)
	c.draw_rect(Rect2(p + Vector2(-0.75, 2), Vector2(1.5, 3)), Color(0.05, 0.05, 0.07))


func _icon_key(c: Control, p: Vector2, ch: int) -> void:
	var col: Color = Game.KEYS[ch]["color"]
	c.draw_arc(p + Vector2(0, -3), 2.6, 0, TAU, 12, col, 1.4)
	c.draw_line(p, p + Vector2(0, 6), col, 1.4)
	c.draw_line(p + Vector2(0, 5), p + Vector2(2.5, 5), col, 1.3)


func _icon_station(c: Control, p: Vector2) -> void:
	c.draw_rect(Rect2(p + Vector2(-5, -4), Vector2(10, 5)), COLOR_GOLD)
	c.draw_circle(p + Vector2(-3, 2), 1.6, COLOR_GOLD)
	c.draw_circle(p + Vector2(3, 2), 1.6, COLOR_GOLD)


func _icon_shop(c: Control, p: Vector2) -> void:
	c.draw_circle(p + Vector2(0, 1), 4.0, Color(0.95, 0.75, 0.3))
	c.draw_rect(Rect2(p + Vector2(-2, -5), Vector2(4, 3)), Color(0.95, 0.75, 0.3))
	c.draw_line(p + Vector2(-2.5, -2.5), p + Vector2(2.5, -2.5), Color(0.5, 0.3, 0.1), 1.0)
