class_name Art
extends RefCounted
## Çizim yardımcıları: yumuşak ışık dokusu, elips / eğri noktaları, tekrar edilebilir "rastgele" sayılar.
## Oyundaki bütün görseller koddan çizilir; renk ve şekil zevki burada ve ilgili _draw fonksiyonlarında.

static var _light_tex: Texture2D
static var _vignette_tex: Texture2D


## Yumuşak kenarlı yuvarlak ışık dokusu (PointLight2D için).
static func light_texture() -> Texture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.7))
		g.add_point(0.6, Color(1, 1, 1, 0.18))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_light_tex = t
	return _light_tex


## Ekran kenarlarını karartan vinyet dokusu.
static func vignette_texture() -> Texture2D:
	if _vignette_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0, 0, 0, 0.75))
		g.add_point(0.55, Color(0, 0, 0, 0.0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.15, 0.5)
		t.width = 320
		t.height = 180
		_vignette_tex = t
	return _vignette_tex


## Yumuşak geçişli parıltı çizer (halka halka daire yerine; bantlanma yapmaz).
static func glow(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	ci.draw_texture_rect(light_texture(), Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0),
			false, color)


## Yuvarlak ışık oluşturur. radius: piksel cinsinden yaklaşık etki yarıçapı.
static func make_light(color: Color, radius: float, energy := 1.0) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_texture()
	l.texture_scale = radius / 128.0
	l.color = color
	l.energy = energy
	return l


static func ellipse(c: Vector2, r: Vector2, n := 20, a0 := 0.0, a1 := TAU) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


## İkinci dereceden Bezier eğrisi noktaları.
static func bezier(p0: Vector2, p1: Vector2, p2: Vector2, n := 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	return pts


## Kalınlığı uca doğru incelen eğri (sorguç, kuyruk, dal, saç için).
static func tapered(points: PackedVector2Array, w0: float, w1: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := points.size()
	for i in n:
		var p := points[i]
		var dir := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var normal := Vector2(-dir.y, dir.x)
		var w := lerpf(w0, w1, float(i) / maxf(n - 1, 1)) * 0.5
		left.append(p + normal * w)
		right.append(p - normal * w)
	right.reverse()
	left.append_array(right)
	return left


## Konuma bağlı, her seferinde aynı çıkan 0..1 arası sayı (dekor yerleşimi için).
static func hash01(x: int, y: int, salt := 0) -> float:
	var h := (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = absi(h) % 1000003
	h = (h * 1103515245 + 12345) % 2147483647
	return float(absi(h) % 10007) / 10007.0


static func string_seed(s: String) -> int:
	var h := 0
	for i in s.length():
		h = (h * 31 + s.unicode_at(i)) % 1000003
	return h


## Bir karakterin üstünde kısa süre görünen konuşma yazısı.
static func speech(parent: Node2D, pos: Vector2, text: String, color: Color, duration := 2.0) -> void:
	var l := Label.new()
	l.text = Lang.t(text)
	l.size = Vector2(300, 14)
	l.position = pos - Vector2(150, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.z_index = 20
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_interval(duration)
	t.tween_property(l, "modulate:a", 0.0, 0.4)
	t.tween_callback(l.queue_free)
