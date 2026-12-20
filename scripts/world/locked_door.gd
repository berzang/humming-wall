extends Node2D
## Zincirli, büyük asma kilitli ahşap kapı (oda haritasındaki 'X' hücreleri).
## open(): anahtar kilide uçar, döner; kilit ve zincirler düşer, kapı açılır (yaklaşık 1 saniye).

var rect := Rect2()
var tint := Color(0.8, 0.55, 1.0)  ## Anahtarın rengi

var _key := -1.0       ## 0..1: anahtarın kilide yolculuğu (-1: anahtar yok)
var _key_from := Vector2.ZERO
var _turn := 0.0       ## 0..1: anahtarın dönüşü
var _shackle := 0.0    ## 0..1: kilidin halkası açılır
var _drop := 0.0       ## 0..1: kilit ve zincirler düşer
var _swing := 0.0      ## 0..1: kapı kanadı açılır


func open(from: Vector2) -> Tween:
	_key_from = from
	_key = 0.0
	Sound.play("door")
	var t := create_tween()
	t.tween_property(self, "_key", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_turn", 1.0, 0.14)
	t.tween_property(self, "_shackle", 1.0, 0.08)
	t.tween_callback(func() -> void: get_tree().call_group("world", "shake", 3.0, 0.2))
	t.tween_property(self, "_drop", 1.0, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "_swing", 1.0, 0.3).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	return t


func _process(_delta: float) -> void:
	if _key >= 0.0:
		queue_redraw()


func _draw() -> void:
	var wood := Color(0.44, 0.29, 0.17)
	var iron := Color(0.36, 0.37, 0.43)
	var r := rect
	var wide := lerpf(r.size.x, 4.0, _swing)  # menteşe sağda: açılırken daralır
	var x0 := r.end.x - wide
	# Kapının arkasındaki karanlık ve kasa
	draw_rect(r, Color(0.03, 0.025, 0.04, 1.0 - _swing))
	# Tahtalar
	var planks := 4
	for i in planks:
		var px := x0 + wide * i / planks
		var shade := wood.lightened(0.07 * (i % 2)).darkened(_swing * 0.35)
		draw_rect(Rect2(px, r.position.y, wide / planks, r.size.y), shade)
		draw_line(Vector2(px, r.position.y), Vector2(px, r.end.y), wood.darkened(0.5), 1.0)
		for k in 3:
			var gy := r.position.y + fposmod(i * 23.0 + k * 31.0, r.size.y - 12.0) + 4.0
			draw_line(Vector2(px + wide / planks * 0.5, gy), Vector2(px + wide / planks * 0.5, gy + 8.0), shade.darkened(0.22), 1.0)
	# Demir kuşaklar
	for fy: float in [0.1, 0.5, 0.9]:
		var y := r.position.y + r.size.y * fy
		draw_rect(Rect2(x0, y - 3, wide, 6), iron)
		draw_line(Vector2(x0, y - 3), Vector2(r.end.x, y - 3), iron.lightened(0.3), 1.0)
		for i in 3:
			draw_circle(Vector2(x0 + wide * (i + 0.5) / 3.0, y), 1.3, iron.lightened(0.45))
	draw_rect(Rect2(x0, r.position.y, wide, r.size.y), wood.darkened(0.65), false, 1.5)

	# Zincirler ve kilit
	var fade := 1.0 - _drop
	if fade <= 0.0:
		return
	var fall := Vector2(0, _drop * r.size.y * 0.45)
	var c := r.get_center()
	var reach := minf(r.size.y * 0.42, 36.0)
	for s: float in [-1.0, 1.0]:
		_chain(Vector2(r.position.x, c.y - reach * s) + fall * (1.1 + s * 0.2), Vector2(r.end.x, c.y + reach * s) + fall * (1.1 - s * 0.2), fade)
	_lock(c + fall, fade)
	if _key >= 0.0:
		var hole := c + Vector2(0, 5) + fall
		var p := _key_from.lerp(hole, _key) - Vector2(0, sin(_key * PI) * 14.0)
		_draw_key(p, -PI * 0.5 + _turn * PI * 0.5, fade)


func _chain(a: Vector2, b: Vector2, alpha: float) -> void:
	var n := maxi(int(a.distance_to(b) / 5.0), 2)
	var d := (b - a).normalized()
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		if i % 2 == 0:
			draw_line(p - d * 3.2, p + d * 3.2, Color(0.1, 0.1, 0.13, alpha), 4.4)
			draw_line(p - d * 2.8, p + d * 2.8, Color(0.62, 0.64, 0.72, alpha), 2.6)
		else:
			draw_line(p - d * 3.0, p + d * 3.0, Color(0.36, 0.37, 0.44, alpha), 1.6)


func _lock(c: Vector2, alpha: float) -> void:
	var brass := Color(0.88, 0.66, 0.28, alpha)
	var dark := Color(0.2, 0.12, 0.04, alpha)
	# Halka: açılınca yukarı kalkıp yana döner
	draw_set_transform(c + Vector2(6, -3 - _shackle * 4.0), _shackle * 0.5)
	draw_arc(Vector2(-6, -2), 6.0, PI, TAU, 16, Color(0.1, 0.1, 0.12, alpha), 4.6)
	draw_arc(Vector2(-6, -2), 6.0, PI, TAU, 16, Color(0.75, 0.77, 0.84, alpha), 2.8)
	draw_set_transform(Vector2.ZERO)
	var body := Rect2(c + Vector2(-11, -5), Vector2(22, 19))
	draw_rect(body.grow(1.2), dark)
	draw_rect(body, brass)
	draw_rect(Rect2(body.position, Vector2(22, 3)), brass.lightened(0.35))
	draw_rect(Rect2(body.position + Vector2(0, 15), Vector2(22, 4)), brass.darkened(0.25))
	draw_circle(c + Vector2(0, 3), 3.0, dark)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-1.2, 4), c + Vector2(1.2, 4), c + Vector2(2.2, 10), c + Vector2(-2.2, 10)]), dark)


func _draw_key(p: Vector2, angle: float, alpha: float) -> void:
	var col := Color(tint, alpha)
	Art.glow(self, p, 16.0, Color(tint, 0.5 * alpha))
	draw_set_transform(p, angle)
	draw_line(Vector2.ZERO, Vector2(-11, 0), col, 2.0)
	draw_arc(Vector2(-14, 0), 3.6, 0, TAU, 16, col, 2.0)
	draw_line(Vector2(-1, 0), Vector2(-1, 3.6), col, 1.8)
	draw_line(Vector2(-4, 0), Vector2(-4, 3.0), col, 1.8)
	draw_set_transform(Vector2.ZERO)
