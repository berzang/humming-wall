extends RefCounted
## Küçük arayüz ikonları: kalp, iksir ve tüccarın eşyaları. HUD ile market aynı çizimleri kullanır.
## p: ikonun ortası, s: ölçek (1.0 = yaklaşık 14 piksel).

const RED := Color(0.9, 0.2, 0.28)
const GREEN := Color(0.35, 0.95, 0.45)
const STEEL := Color(0.86, 0.9, 0.97)
const GOLD := Color(0.95, 0.75, 0.3)


static func heart_points(p: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(p + Vector2(16.0 * pow(sin(a), 3.0),
				-(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) - 1.5) * 0.43 * s)
	return pts


static func heart(c: CanvasItem, p: Vector2, s: float, full: bool) -> void:
	var pts := heart_points(p, s)
	var line := pts.duplicate()
	line.append(pts[0])
	if full:
		c.draw_colored_polygon(pts, RED)
		c.draw_colored_polygon(heart_points(p + Vector2(-0.6, -0.8) * s, s * 0.72), RED.lightened(0.16))
		c.draw_circle(p + Vector2(-3.0, -2.6) * s, 1.3 * s, Color(1, 0.85, 0.87))
		c.draw_polyline(line, Color(0.35, 0.03, 0.08), 1.0, true)
	else:
		c.draw_colored_polygon(pts, Color(0.1, 0.08, 0.12, 0.8))
		c.draw_polyline(line, Color(0.5, 0.4, 0.46), 1.0, true)


static func flask(c: CanvasItem, p: Vector2, s := 1.0) -> void:
	c.draw_rect(Rect2(p + Vector2(-1.6, -7) * s, Vector2(3.2, 4) * s), Color(0.8, 0.86, 0.9))
	c.draw_rect(Rect2(p + Vector2(-2.2, -8.2) * s, Vector2(4.4, 1.8) * s), Color(0.55, 0.38, 0.22))
	c.draw_circle(p + Vector2(0, 1) * s, 5.0 * s, Color(0.8, 0.86, 0.9))
	c.draw_circle(p + Vector2(0, 1) * s, 4.0 * s, Color(0.85, 0.2, 0.32))
	c.draw_circle(p + Vector2(-1.4, -0.4) * s, 1.1 * s, Color(1, 0.75, 0.8))


static func sword(c: CanvasItem, p: Vector2, s: float, blade: Color) -> void:
	var d := Vector2(1, -1).normalized()
	var n := Vector2(-d.y, d.x)
	var hilt := p - d * 4.0 * s
	var tip := p + d * 8.5 * s
	c.draw_line(hilt, hilt - d * 3.6 * s, Color(0.5, 0.32, 0.2), 1.8 * s, true)
	c.draw_circle(hilt - d * 4.0 * s, 1.2 * s, GOLD)
	c.draw_colored_polygon(PackedVector2Array([hilt + n * 1.5 * s, tip - d * 2.5 * s + n * 1.5 * s, tip,
			tip - d * 2.5 * s - n * 1.5 * s, hilt - n * 1.5 * s]), blade)
	c.draw_line(hilt, tip - d * 2.0 * s, blade.darkened(0.3), 0.6 * s, true)
	c.draw_line(hilt + n * 3.4 * s, hilt - n * 3.4 * s, GOLD, 1.7 * s, true)


## Tüccar eşyasının ikonu.
static func item(c: CanvasItem, id: String, p: Vector2, s := 1.0) -> void:
	match id:
		"potion":
			flask(c, p + Vector2(0, 1) * s, s)
		"heart_1", "heart_2":
			heart(c, p, s * 1.12, true)
			_text(c, "+1", p + Vector2(0, 2.6) * s, 7.5 * s, Color.WHITE)
		"sharp_sword":
			sword(c, p + Vector2(-1.0, 0) * s, s, Color(1.0, 0.72, 0.5))
			_text(c, "x2", p + Vector2(4.6, 7.0) * s, 7.0 * s, Color(1.0, 0.8, 0.35))
		"long_sword":
			sword(c, p + Vector2(-1.0, 0) * s, s, STEEL)
			# Yeşil "büyüt" işareti: iki ucu açılan çapraz ok
			var a := p + Vector2(1.8, 7.2) * s
			var b := p + Vector2(7.2, 1.8) * s
			for pass_i in 2:  # önce koyu kenar, sonra yeşil
				var col := Color(0.03, 0.12, 0.05) if pass_i == 0 else GREEN
				var w := (3.0 if pass_i == 0 else 1.4) * s
				c.draw_line(a, b, col, w)
				c.draw_polyline(PackedVector2Array([b + Vector2(-3.2, 0) * s, b, b + Vector2(0, 3.2) * s]), col, w)
				c.draw_polyline(PackedVector2Array([a + Vector2(3.2, 0) * s, a, a + Vector2(0, -3.2) * s]), col, w)


static func check(c: CanvasItem, p: Vector2, s := 1.0) -> void:
	var pts := PackedVector2Array([p + Vector2(-3, 0) * s, p + Vector2(-0.8, 2.4) * s, p + Vector2(3.4, -2.8) * s])
	c.draw_polyline(pts, Color(0.02, 0.1, 0.04), 3.4 * s)
	c.draw_polyline(pts, GREEN, 1.7 * s)


## Ortalanmış, koyu kenarlı küçük yazı. p: yazının taban çizgisinin ortası.
static func _text(c: CanvasItem, text: String, p: Vector2, size: float, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var n := maxi(int(round(size)), 5)
	var at := p - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x * 0.5, 0)
	c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 3, Color(0.12, 0.02, 0.04))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)
