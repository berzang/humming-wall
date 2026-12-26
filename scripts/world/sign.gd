extends Node2D
## Old signpost: a weathered board with torn ends on iron chains, a gothic name, moss, a lantern that shows the way
## at night and an iron hand that points to it.
## Built from the "signs" list of a room: [x, y, text, direction (Vector2), optional boss id].

const SIZE := 19

var text := ""
var direction := Vector2.ZERO   ## ZERO: only the name, no hand
var needs_boss := ""            ## The sign appears only after this boss is beaten

var _t := 0.0
var _name: RichTextLabel
var _w := 60.0
var _language := ""


func _ready() -> void:
	z_index = -1
	modulate.a = 1.0 if _unlocked() else 0.0
	_measure()
	var light := Art.make_light(Color(1.0, 0.78, 0.55), 140.0, 0.65)
	light.position = Vector2(_side() * _w * 0.3, -40)
	add_child(light)
	_name = UiStyle.rich_title(SIZE, 0)
	_name.add_theme_color_override("default_color", Color(0.93, 0.8, 0.55))
	_name.add_theme_constant_override("shadow_offset_x", 1)
	_name.add_theme_constant_override("shadow_offset_y", 1)
	_name.add_theme_color_override("font_shadow_color", Color(0.1, 0.06, 0.06))
	add_child(_name)
	_write()


func _measure() -> void:
	_w = snappedf(UiStyle.TITLE_FONT.get_string_size(Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + 26.0, 2.0)


## The name on the board, in the chosen language.
func _write() -> void:
	_language = Lang.language
	_measure()
	var words := Lang.t(text)
	_name.text = "[center]%s[/center]" % UiStyle.title_text(words, SIZE)
	_name.size = Vector2(_w, 20)
	_name.position = Vector2(-_w * 0.5, -61 - UiStyle.title_drop(words, SIZE))


func _process(delta: float) -> void:
	_t += delta
	if _language != Lang.language:
		_write()
	modulate.a = move_toward(modulate.a, 1.0 if _unlocked() else 0.0, delta)
	visible = modulate.a > 0.01
	queue_redraw()


func _unlocked() -> bool:
	return needs_boss == "" or Game.bosses.has(needs_boss)


## The lantern hangs on the side away from where the sign points.
func _side() -> float:
	return 1.0 if direction.x < 0.0 else -1.0


func _draw() -> void:
	var edge := Color(0.09, 0.06, 0.08)
	var wood := Color(0.33, 0.23, 0.2)
	var light := Color(0.49, 0.35, 0.27)
	var iron := Color(0.27, 0.26, 0.32)
	var moss := Color(0.33, 0.42, 0.24)
	var half := _w * 0.5
	# crooked post with a stone foot
	for i in 34:
		var x := -3.0 + roundf(sin(i * 0.19) * 1.2)
		draw_rect(Rect2(x - 1, -68 + i * 2, 8, 2), edge)
		draw_rect(Rect2(x, -68 + i * 2, 6, 2), wood.darkened(0.2))
		draw_rect(Rect2(x, -68 + i * 2, 2, 2), light.darkened(0.25))
		if i % 7 == 3:
			draw_rect(Rect2(x + 3, -68 + i * 2, 1, 6), edge)
	draw_rect(Rect2(-4, -72, 8, 4), edge)
	draw_rect(Rect2(-2, -74, 4, 3), edge)
	for stone: Array in [[-10, 8, 5], [-3, 9, 6], [5, 7, 4]]:
		draw_rect(Rect2(stone[0] - 1, -stone[2] - 1, stone[1] + 2, stone[2] + 1), edge)
		draw_rect(Rect2(stone[0], -stone[2], stone[1], stone[2]), Color(0.36, 0.35, 0.4))
		draw_rect(Rect2(stone[0], -stone[2], stone[1], 1), Color(0.52, 0.5, 0.54))
	# iron arm and chains
	draw_rect(Rect2(-half + 4, -66, _w - 8, 3), edge)
	draw_rect(Rect2(-half + 5, -66, _w - 10, 1), iron.lightened(0.3))
	for x: float in [-half + 8, half - 10]:
		draw_rect(Rect2(x, -64, 2, 2), iron.lightened(0.2))
		draw_rect(Rect2(x, -61, 2, 2), iron)
	# board: two planks with broken ends
	for plank in 2:
		var y := -59.0 + plank * 9.0
		for i in 9:
			var left: float = -half + [2, 0, 1, 0, 2, 3, 1, 0, 2][(i + plank * 4) % 9]
			var right: float = half - [1, 2, 0, 1, 3, 0, 0, 2, 1][(i + plank * 5) % 9]
			draw_rect(Rect2(left - 1, y + i, right - left + 2, 1), edge)
			if i < 8:
				draw_rect(Rect2(left, y + i, right - left, 1), light if i == 0 else (wood.darkened(0.12) if i == 7 else wood))
		for k in 4:  # grain
			draw_rect(Rect2(-half + 7 + fmod(k * 23.0 + plank * 11.0, _w - 20.0), y + 2 + (k * 3) % 5, 9, 1), wood.darkened(0.22))
	for x: float in [-half + 3, half - 5]:
		for y: float in [-56.0, -47.0]:
			draw_rect(Rect2(x, y, 2, 2), iron.lightened(0.35))
	for i in int(_w / 6.0):  # moss on the upper edge
		var h := Art.hash01(i, text.length(), 5)
		if h < 0.55:
			draw_rect(Rect2(-half + 3 + i * 6, -60, 5, 2), moss)
			draw_rect(Rect2(-half + 4 + i * 6, -58, 2, 1 + int(h * 7.0)), moss.darkened(0.2))
	if direction != Vector2.ZERO:
		_draw_hand(edge, iron)
	_draw_lantern(Vector2(_side() * (half + 5), -46), edge, iron)


## Pointing iron hand below the board.
func _draw_hand(edge: Color, iron: Color) -> void:
	var flip := -1.0 if direction.x < 0.0 else 1.0
	var angle := snappedf(Vector2(absf(direction.x), direction.y).angle(), PI / 8.0)
	draw_set_transform(Vector2(0, -28), angle * flip, Vector2(flip, 1))
	var bronze := Color(0.72, 0.52, 0.29)
	for part: Array in [[-13, -4, 5, 8, iron.lightened(0.1)], [-8, -5, 9, 10, bronze], [1, -4, 13, 4, bronze], [1, 0, 4, 2, bronze.darkened(0.2)], [1, 2, 4, 2, bronze.darkened(0.3)], [-5, -7, 5, 3, bronze.darkened(0.1)]]:
		draw_rect(Rect2(part[0] - 1, part[1] - 1, part[2] + 2, part[3] + 2), edge)
	for part: Array in [[-13, -4, 5, 8, iron.lightened(0.1)], [-8, -5, 9, 10, bronze], [1, -4, 13, 4, bronze], [1, 0, 4, 2, bronze.darkened(0.2)], [1, 2, 4, 2, bronze.darkened(0.3)], [-5, -7, 5, 3, bronze.darkened(0.1)]]:
		draw_rect(Rect2(part[0], part[1], part[2], part[3]), part[4])
	draw_rect(Rect2(1, -4, 13, 1), bronze.lightened(0.35))
	draw_rect(Rect2(-8, -5, 9, 1), bronze.lightened(0.25))
	draw_set_transform(Vector2.ZERO)


func _draw_lantern(at: Vector2, edge: Color, iron: Color) -> void:
	var flicker := 0.85 + 0.1 * sin(_t * 7.0) + 0.05 * sin(_t * 17.0)
	draw_rect(Rect2(at.x - _side() * 5 - 3, -66, 9, 2), edge)
	draw_rect(Rect2(at.x, -65, 1, 14), iron)
	Art.glow(self, at + Vector2(0, 3), 26.0 * flicker, Color(1.0, 0.68, 0.32, 0.45))
	draw_rect(Rect2(at + Vector2(-4, -5), Vector2(9, 14)), edge)
	draw_rect(Rect2(at + Vector2(-3, -4), Vector2(7, 2)), iron.lightened(0.2))
	draw_rect(Rect2(at + Vector2(-3, -1), Vector2(7, 7)), Color(1.0, 0.74, 0.34, flicker))
	draw_rect(Rect2(at + Vector2(-1, 1), Vector2(3, 4)), Color(1.0, 0.96, 0.74))
	draw_rect(Rect2(at + Vector2(-3, 7), Vector2(7, 1)), iron.lightened(0.2))
