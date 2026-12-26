extends Node2D
## Pictures of the opening: the street at sunset, and the town seen from the wood while its lamps go out.

const LIT := preload("res://assets/props/street_lamp.png")
const DARK := preload("res://assets/props/street_lamp_dark.png")
const SUNSET := preload("res://assets/backgrounds/sunset.png")
const ROOFS := preload("res://assets/backgrounds/roofs.png")
const HOUSE_A := preload("res://assets/props/house_a.png")
const HOUSE_B := preload("res://assets/props/house_b.png")
const FERN := preload("res://assets/props/fern.png")
const THICKET := preload("res://assets/props/thicket.png")
const TREE := preload("res://assets/props/tree_1.png")
const ARCH := preload("res://assets/props/wedding_arch.png")
const GROUND := 300.0
const LAMPS := [Vector2(180, 0), Vector2(420, 0)]
const WINDOWS := [Vector2(196, 226), Vector2(238, 214), Vector2(288, 224), Vector2(338, 208), Vector2(392, 226), Vector2(440, 216), Vector2(494, 228)]

var far := false       ## false: the street, true: the hill in the wood
var first_lamp := false  ## Runa has lit the lamp she stands at
var out := 0.0         ## How many of the lights in the town are out
var night := 0.0       ## 0 sunset .. 1 night
var torches := -1.0    ## The wagons on the road to the castle: 0..1 (-1: none)
var _t := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(SUNSET, Rect2(-40, -190, SUNSET.get_width() * 2, SUNSET.get_height() * 2), false)
	if far:
		_draw_hill()
	else:
		_draw_street()


func _draw_street() -> void:
	for i in 2:
		draw_texture(ROOFS, Vector2(-30 + i * ROOFS.get_width(), 40))
	draw_texture(HOUSE_B, Vector2(-40, GROUND - HOUSE_B.get_height()))
	draw_texture(HOUSE_A, Vector2(478, GROUND - HOUSE_A.get_height()))
	draw_rect(Rect2(0, GROUND, 640, 60), Color(0.12, 0.08, 0.12))
	draw_rect(Rect2(0, GROUND, 640, 2), Color(0.42, 0.26, 0.26))
	draw_texture(ARCH, Vector2(300 - ARCH.get_width() * 0.5, GROUND + 1 - ARCH.get_height()))
	for i in LAMPS.size():
		var at: Vector2 = LAMPS[i] + Vector2(0, GROUND)
		var lit := i == 0 or first_lamp
		draw_texture(LIT if lit else DARK, at + Vector2(-17, -107))
		if lit:
			Art.glow(self, at + Vector2(0, -94), 70.0 + 3.0 * sin(_t * 7.0), Color(1.0, 0.7, 0.35, 0.55))


func _draw_hill() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.03, 0.12, 0.25 + 0.5 * night))
	for i in 3:  # the town, small and far below
		draw_texture_rect(ROOFS, Rect2(-20 + i * ROOFS.get_width() * 0.7, 130, ROOFS.get_width() * 0.7, ROOFS.get_height() * 0.7), false, Color(0.5, 0.42, 0.55))
	draw_rect(Rect2(0, 0, 640, 360), Color(0.04, 0.02, 0.1, 0.45 * night))
	draw_rect(Rect2(0, 292, 640, 70), Color(0.1, 0.07, 0.16))
	for i in WINDOWS.size():
		var on := clampf(i + 1 - out, 0.0, 1.0)
		if on > 0.0:
			var at: Vector2 = WINDOWS[i]
			Art.glow(self, at, 17.0 + sin(_t * 5.0 + i * 2.0), Color(1.0, 0.72, 0.35, 0.75 * on))
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.93, 0.7, on))
	if torches >= 0.0:  # red lights leave the town in a line
		for i in 9:
			var k := torches * 1.5 - i * 0.06
			if k > 0.0 and k < 1.0:
				var at := Vector2(470 + k * 190, 238 - k * k * 90 + sin(_t * 9.0 + i) * 0.6)
				Art.glow(self, at, 9.0, Color(1.0, 0.3, 0.15, 0.7))
				draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.6, 0.35))
	var earth := Color(0.035, 0.025, 0.05)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 360), Vector2(0, 262), Vector2(120, 270), Vector2(230, 292), Vector2(330, 318), Vector2(470, 340), Vector2(640, 348), Vector2(640, 360)]), earth)
	var shade := Color(0.05, 0.04, 0.08)
	draw_texture_rect(TREE, Rect2(-60, 270 - TREE.get_height() * 1.6, TREE.get_width() * 1.6, TREE.get_height() * 1.6), false, shade)
	for spot: Array in [[THICKET, 4, 268], [FERN, 196, 288], [THICKET, 262, 306], [FERN, 390, 334], [THICKET, 560, 352]]:
		draw_texture(spot[0], Vector2(spot[1], spot[2] - spot[0].get_height()), shade)
