@tool
extends Node2D
## Giriş sahnesinin arka planı: gece göğü, ay, tepeler ve kale (geçici çizim).
## darkness ve moon_red değerleri ara sahnede tween ile değiştirilir.

const W := 640.0
const H := 360.0
const GROUND_Y := 320.0
const BALCONY := Vector2(255, 190)  ## Prensesin durduğu nokta

@export_range(0.0, 1.0) var darkness := 0.0:
	set(v):
		darkness = v
		queue_redraw()
@export_range(0.0, 1.0) var moon_red := 0.0:
	set(v):
		moon_red = v
		queue_redraw()

## Son ekranda 1 yapılır: gökyüzü sabah rengine döner.
@export_range(0.0, 1.0) var dawn := 0.0:
	set(v):
		dawn = v
		queue_redraw()

var _stars: Array[Vector3] = []  # x, y, boyut


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 80:
		_stars.append(Vector3(rng.randf() * W, rng.randf() * 230.0, rng.randf_range(0.6, 1.6)))


func _draw() -> void:
	var d := darkness
	# Gökyüzü
	var top := Color(0.06, 0.08, 0.2).lerp(Color(0.03, 0.01, 0.05), d)
	var bottom := Color(0.2, 0.2, 0.38).lerp(Color(0.16, 0.03, 0.1), d)
	top = top.lerp(Color(0.32, 0.42, 0.7), dawn)
	bottom = bottom.lerp(Color(1.0, 0.7, 0.45), dawn)
	var bands := 24
	for i in bands:
		var y0 := GROUND_Y * i / bands
		draw_rect(Rect2(0, y0, W, GROUND_Y / bands + 1.0), top.lerp(bottom, float(i) / (bands - 1)))

	# Yıldızlar
	for s in _stars:
		draw_rect(Rect2(s.x, s.y, s.z, s.z), Color(1, 1, 0.9, (1.0 - d) * (1.0 - dawn) * 0.8))

	# Ay
	var moon := Color(0.95, 0.93, 0.8).lerp(Color(0.85, 0.12, 0.15), moon_red)
	moon = moon.lerp(Color(1.0, 0.94, 0.7), dawn)
	Art.glow(self, Vector2(540, 70), 140.0, Color(moon, 0.4))
	draw_circle(Vector2(540, 70), 28, Color(moon, 0.12))
	draw_circle(Vector2(540, 70), 22, moon)

	# Uzak tepeler
	var hill := Color(0.08, 0.09, 0.18).lerp(Color(0.06, 0.02, 0.07), d)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, GROUND_Y), Vector2(0, 250), Vector2(80, 230), Vector2(170, 262), Vector2(260, 236),
		Vector2(380, 256), Vector2(470, 226), Vector2(560, 252), Vector2(640, 234), Vector2(640, GROUND_Y),
	]), hill)

	# Uzak ölü ağaç siluetleri
	var tree_col := hill.darkened(0.25)
	for tx: float in [40.0, 120.0, 190.0, 585.0, 620.0]:
		var base := Vector2(tx, GROUND_Y + 2)
		var trunk := Art.bezier(base, base + Vector2(-4, -22), base + Vector2(3, -46), 8)
		draw_colored_polygon(Art.tapered(trunk, 5.0, 1.0), tree_col)
		for b in 3:
			var p := trunk[3 + b * 2]
			var dir := Vector2(-1.0 if b % 2 == 0 else 1.0, -0.6).normalized()
			draw_colored_polygon(Art.tapered(Art.bezier(p, p + dir * 8 + Vector2(0, -3), p + dir * 16, 5), 2.0, 0.4), tree_col)

	# Kale
	var stone := Color(0.14, 0.15, 0.24).lerp(Color(0.08, 0.06, 0.11), d)
	var stone_dark := stone.darkened(0.35)
	var roof := Color(0.22, 0.12, 0.2).lerp(Color(0.12, 0.05, 0.1), d)
	var lit := Color(1.0, 0.8, 0.4, 1.0 - d * 0.92)

	# Ana sur ve mazgallar
	draw_rect(Rect2(320, 220, 180, 100), stone)
	for x in range(320, 500, 16):
		draw_rect(Rect2(x, 212, 9, 8), stone)
	# Kapı
	draw_rect(Rect2(392, 268, 36, 52), stone_dark.darkened(0.4))
	draw_circle(Vector2(410, 268), 18, stone_dark.darkened(0.4))

	# Sol kule (balkonlu)
	draw_rect(Rect2(270, 150, 50, 170), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(262, 150), Vector2(328, 150), Vector2(295, 100)]), roof)
	draw_line(Vector2(295, 100), Vector2(295, 86), stone_dark, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(295, 86), Vector2(307, 89), Vector2(295, 92)]), PLUME_FLAG)
	# Balkon
	draw_rect(Rect2(236, BALCONY.y, 36, 4), stone_dark)
	draw_rect(Rect2(236, BALCONY.y - 8, 2, 8), stone_dark)
	draw_rect(Rect2(236, BALCONY.y - 8, 36, 1.5), stone_dark)
	draw_colored_polygon(PackedVector2Array([Vector2(250, BALCONY.y + 4), Vector2(270, BALCONY.y + 4), Vector2(270, BALCONY.y + 16)]), stone_dark)
	draw_rect(Rect2(272, BALCONY.y - 22, 10, 22), stone_dark.darkened(0.4))  # balkon kapısı

	# Sağ kule
	draw_rect(Rect2(500, 160, 46, 160), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(494, 160), Vector2(552, 160), Vector2(523, 118)]), roof)

	# Pencereler (karanlık çöktükçe söner)
	for r in [Rect2(291, 215, 8, 12), Rect2(291, 255, 8, 12), Rect2(350, 245, 8, 12),
			Rect2(462, 245, 8, 12), Rect2(519, 190, 8, 12), Rect2(519, 232, 8, 12)]:
		draw_rect(r, stone_dark.darkened(0.5))
		draw_rect(r, lit)
		Art.glow(self, r.get_center(), 22.0, Color(lit, lit.a * 0.4))

	# Ay ışığının vurduğu kenarlar (sağ taraf)
	var rim := Color(0.75, 0.78, 0.95, 0.35 * (1.0 - d * 0.7))
	draw_line(Vector2(320, 150), Vector2(320, 320), rim, 1.5)
	draw_line(Vector2(546, 160), Vector2(546, 320), rim, 1.5)
	draw_line(Vector2(500, 220), Vector2(500, 320), rim, 1.0)

	# Zemin
	var ground := Color(0.05, 0.07, 0.08).lerp(Color(0.04, 0.02, 0.04), d)
	draw_rect(Rect2(0, GROUND_Y, W, H - GROUND_Y), ground)
	# Çimen
	var grass := Color(0.12, 0.16, 0.14).lerp(Color(0.1, 0.04, 0.07), d)
	var gx := 0.0
	while gx < W:
		var gh := 3.0 + fmod(gx * 7.31, 5.0)
		draw_line(Vector2(gx, GROUND_Y + 1), Vector2(gx + 1.2, GROUND_Y - gh), grass, 1.0)
		gx += 2.7
	# Yerde sis (karardıkça kızıllaşır)
	var fog := Color(0.55, 0.6, 0.8).lerp(Color(0.6, 0.15, 0.2), d)
	for i in 8:
		draw_rect(Rect2(0, GROUND_Y - 6 - i * 7.0, W, 7.0), Color(fog, 0.05 * (1.0 - i / 8.0)))


const PLUME_FLAG := Color(0.8, 0.16, 0.2)
