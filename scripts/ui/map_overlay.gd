extends CanvasLayer
signal closed

## Dünya haritası (Tab ya da Esc menüsü). Keşfedilen bütün bölgeler tek haritadadır; girilmemiş odalar kilitli görünür.
## Bulunulan bölgede açılır. Büyüt / küçült: zıpla / saldır tuşları ya da fare tekerleği. Kaydır: yön tuşları ya da fareyle sürükle.
## Girilmiş odalarda iç yapı, vagon durakları, tüccar ve oyuncunun yeri çizilir.

const TILE := 16
const AREA := Rect2(20, 40, 600, 278)  ## Haritanın çizildiği alan
const ZOOM_STEP := 1.45
const REGIONS := {}  ## Chapter -> name over the map (when there is more than one region)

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
	return event is InputEventKey and event.is_action_pressed(action)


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

const PAPER := preload("res://assets/ui/parchment.png")
const FACE := preload("res://assets/ui/aren_head.png")
const INK := Color(0.23, 0.14, 0.11)
const FADED_INK := Color(0.42, 0.3, 0.22)
const RED_INK := Color(0.55, 0.14, 0.12)
## Watercolour of a room, by its style
const TINTS := {
	"hall": Color(0.66, 0.5, 0.36), "dungeon": Color(0.5, 0.42, 0.4), "mine": Color(0.42, 0.56, 0.68), "outdoor": Color(0.52, 0.46, 0.58), "forest": Color(0.5, 0.58, 0.34), "cave": Color(0.5, 0.45, 0.48),
	"crystal": Color(0.5, 0.65, 0.7), "storm": Color(0.62, 0.36, 0.36), "town": Color(0.8, 0.58, 0.34),
	"church": Color(0.58, 0.48, 0.62), "home": Color(0.84, 0.62, 0.42),
}
const BOSS_ROOMS := {"warden_hall": "warden", "raven_aerie": "raven", "throne": "morvath", "chapel": "bram", "beacon": "beacon"}


func _draw_map() -> void:
	var c := _canvas
	var font := ThemeDB.fallback_font
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw_texture(PAPER, Vector2.ZERO)
	var shown: Array = RoomDB.ROOMS.keys().filter(func(id: String) -> bool: return _shown(RoomDB.ROOMS[id]))
	for id: String in shown:
		if not Game.visited.has(id):
			_draw_unknown(c, _room_rect(RoomDB.ROOMS[id]))
	for id: String in shown:
		var d: Dictionary = RoomDB.ROOMS[id]
		var r := _room_rect(d)
		if Game.visited.has(id):
			_draw_visited(c, d, r)
			if BOSS_ROOMS.has(id) and not Game.bosses.has(BOSS_ROOMS[id]) and r.size.x > 20.0:
				_icon_skull(c, r.get_center())
			if d["map"].any(func(row: String) -> bool: return row.contains("K")) and not Game.flags.has("key_piece:" + id):
				_icon_key(c, r.get_center() + Vector2(0, 3), d.get("chapter", 1))
		if d.get("secret", false) and not Game.bosses.has("morvath"):  # where to go now
			c.draw_arc(r.get_center(), 12.0 + sin(_t * 4.0) * 2.0, 0, TAU, 32, RED_INK, 2.0)

	for ch: int in REGIONS:
		if world.chapter_known(ch):
			var b := _bounds(ch)
			var at := _origin + Vector2(b.position.x, b.position.y) * _scale
			if at.y > 66.0:  # not under the title
				c.draw_string(UiStyle.TITLE_FONT, at + Vector2(0, -5), REGIONS[ch], HORIZONTAL_ALIGNMENT_CENTER, b.size.x * _scale, 20, RED_INK)

	# Where Aren is now
	if world.room and world.player:
		var r := _room_rect(RoomDB.ROOMS[world.room.id])
		c.draw_rect(r.grow(1.0), RED_INK, false, 2.0)
		var p: Vector2 = r.position + world.player.global_position / TILE * _scale
		p = (p + Vector2(0, sin(_t * 5.0) * 1.5)).round()
		c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-4, -6), p + Vector2(4, -6)]), RED_INK)
		c.draw_circle(p + Vector2(0, -12), 9.0, RED_INK)
		c.draw_circle(p + Vector2(0, -12), 7.5, Color(0.88, 0.78, 0.6))
		c.draw_texture_rect_region(FACE, Rect2(p + Vector2(-6, -18), Vector2(12, 12)), Rect2(0, 0, 12, 12))

	# The edge of the paper lies over the map, so a zoomed map does not run under the texts
	for strip: Rect2 in [Rect2(0, 0, 640, 40), Rect2(0, 318, 640, 42), Rect2(0, 40, 14, 278), Rect2(626, 40, 14, 278)]:
		c.draw_texture_rect_region(PAPER, strip, strip)
	c.draw_string(UiStyle.TITLE_FONT, Vector2(0, 36), Lang.t("The Lands"), HORIZONTAL_ALIGNMENT_CENTER, 640, 32, RED_INK)

	var y := 331.0
	_icon_station(c, Vector2(133, y - 3))
	c.draw_string(font, Vector2(143, y), Lang.t("Wagon station"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	_icon_shop(c, Vector2(233, y - 4))
	c.draw_string(font, Vector2(242, y), "Lenny", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	c.draw_string(UiStyle.TITLE_FONT, Vector2(291, y + 1), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, FADED_INK)
	c.draw_string(font, Vector2(302, y), Lang.t("Not walked yet"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	_icon_skull(c, Vector2(402, y - 4))
	c.draw_string(font, Vector2(413, y), Lang.t("Something strong"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	c.draw_string(font, Vector2(0, 345), InputSetup.fmt(
			"{buyut}: closer    {kucult}: further away    Drag or arrows: move    {map} / {geri}: fold the map"), HORIZONTAL_ALIGNMENT_CENTER, 640, 12, FADED_INK)


func _room_rect(d: Dictionary) -> Rect2:
	return Rect2(_origin + Vector2(d["world"]) * _scale, Vector2(room_size(d)) * _scale)


func _draw_visited(c: Control, d: Dictionary, r: Rect2) -> void:
	var tint: Color = TINTS.get(d.get("style", "hall"), TINTS["hall"])
	c.draw_rect(r, Color(tint.lightened(0.25), 0.75))
	var rows: Array = d["map"]
	var wall := tint.darkened(0.45)
	var station := Vector2(-1, -1)
	var shop := Vector2(-1, -1)
	var doors: Array[Rect2] = []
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
				c.draw_rect(Rect2(r.position + Vector2(x, y) * _scale, Vector2(_scale, _scale)), RED_INK)
			elif ch == "-":
				c.draw_rect(Rect2(r.position + Vector2(x, y) * _scale, Vector2(_scale, _scale * 0.4)), wall.lightened(0.1))
			elif ch == "S":
				station = Vector2(x, y)
			elif ch == "M":
				shop = Vector2(x, y)
			elif ch >= "a" and ch <= "z":
				doors.append(Rect2(r.position + Vector2(x, y) * _scale, Vector2(_scale, _scale)))
			x += 1
	c.draw_rect(r, INK, false, 1.0)
	for door in doors:  # an opening in the ink line
		c.draw_rect(door.grow(0.6), Color(0.93, 0.84, 0.64))
	if station.x >= 0:
		_icon_station(c, r.position + (station + Vector2(0.5, -1)) * _scale)
	if shop.x >= 0:
		_icon_shop(c, r.position + (shop + Vector2(0.5, -1)) * _scale)
	# Room name: smaller when the room is small, left out when it does not fit
	var font := ThemeDB.fallback_font
	var size := clampi(int(_scale * 4.2), 7, 13)
	while size >= 7 and font.get_string_size(Lang.t(d["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 2.0:
		size -= 1
	if size >= 7:
		c.draw_string(font, r.position + Vector2(0, maxf(3.0, _scale + 1.0) + size), Lang.t(d["name"]),
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, INK)


## A place he has only heard of: a dashed line and a question mark.
func _draw_unknown(c: Control, r: Rect2) -> void:
	var ink := Color(FADED_INK, 0.75)
	for side: Array in [[r.position, Vector2.RIGHT, r.size.x], [Vector2(r.position.x, r.end.y), Vector2.RIGHT, r.size.x],
			[r.position, Vector2.DOWN, r.size.y], [Vector2(r.end.x, r.position.y), Vector2.DOWN, r.size.y]]:
		var at := 0.0
		while at < side[2]:
			c.draw_line(side[0] + side[1] * at, side[0] + side[1] * minf(at + 4.0, side[2]), ink, 1.0)
			at += 7.0
	c.draw_string(UiStyle.TITLE_FONT, Vector2(r.position.x, r.get_center().y + 6), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, ink)


func _icon_skull(c: Control, p: Vector2) -> void:
	p = p.round()
	c.draw_rect(Rect2(p + Vector2(-5, -5), Vector2(10, 7)), RED_INK)
	c.draw_rect(Rect2(p + Vector2(-3, 2), Vector2(6, 3)), RED_INK)
	for x: float in [-3.0, 1.0]:
		c.draw_rect(Rect2(p + Vector2(x, -2), Vector2(2, 2)), Color(0.93, 0.84, 0.64))
	c.draw_rect(Rect2(p + Vector2(-0.5, 3), Vector2(1, 2)), Color(0.93, 0.84, 0.64))


func _icon_key(c: Control, p: Vector2, ch: int) -> void:
	var col: Color = Game.KEYS[ch]["color"].darkened(0.45)
	c.draw_arc(p + Vector2(0, -3), 2.6, 0, TAU, 12, col, 1.6)
	c.draw_line(p, p + Vector2(0, 6), col, 1.6)
	c.draw_line(p + Vector2(0, 5), p + Vector2(2.5, 5), col, 1.5)


func _icon_station(c: Control, p: Vector2) -> void:
	p = p.round()
	c.draw_rect(Rect2(p + Vector2(-6, -5), Vector2(12, 7)), INK)
	c.draw_rect(Rect2(p + Vector2(-5, -4), Vector2(10, 4)), Color(0.86, 0.6, 0.24))
	for x: float in [-3.0, 3.0]:
		c.draw_circle(p + Vector2(x, 2), 2.4, INK)


func _icon_shop(c: Control, p: Vector2) -> void:
	p = p.round()
	c.draw_circle(p + Vector2(0, 1), 5.0, INK)
	c.draw_circle(p + Vector2(0, 1), 3.8, Color(0.86, 0.6, 0.24))
	c.draw_rect(Rect2(p + Vector2(-2, -6), Vector2(4, 3)), INK)
