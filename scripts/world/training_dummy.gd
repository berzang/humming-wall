extends CharacterBody2D  # hareket etmez; CharacterBody olması kılıcın algılaması için
## Antrenman kuklası: vurunca sallanır, hiç ölmez. Oyuncu içinden geçebilir.

const LAYER_ENEMY := 4

var _angle := 0.0
var _spin := 0.0
var _flash := 0.0


func _ready() -> void:
	collision_layer = LAYER_ENEMY
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 26)
	cs.shape = shape
	cs.position = Vector2(0, -15)
	add_child(cs)


func take_hit(_damage: int, dir: Vector2) -> void:
	_flash = 0.1
	_spin += 5.0 * (signf(dir.x) if dir.x != 0.0 else 0.5)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	# Yaylı sallanma: hızla geri gelir ve söner
	_spin += (-_angle * 130.0 - _spin * 7.0) * delta
	_angle = clampf(_angle + _spin * delta, -0.6, 0.6)
	queue_redraw()


func _draw() -> void:
	var wood := Color(0.4, 0.27, 0.16)
	var straw := Color.WHITE if _flash > 0.0 else Color(0.78, 0.63, 0.34)
	var dark := straw.darkened(0.35)
	draw_rect(Rect2(-7, -2, 14, 2), wood.darkened(0.3))
	draw_set_transform(Vector2(0, -2), _angle, Vector2.ONE)
	draw_rect(Rect2(-1.2, -14, 2.4, 14), wood)
	draw_line(Vector2(-9, -17), Vector2(9, -17), wood.lightened(0.1), 2.0)
	draw_colored_polygon(Art.ellipse(Vector2(0, -14), Vector2(5.5, 7), 18), straw)
	draw_line(Vector2(-5, -12), Vector2(5, -12), dark, 1.4)
	draw_line(Vector2(-4, -17), Vector2(4, -10), dark, 1.0)
	for s: float in [-1.0, 1.0]:  # kolların ucundaki saman
		for k in 3:
			draw_line(Vector2(8 * s, -17), Vector2(12 * s, -19 + k * 2.0), straw, 1.0)
	draw_circle(Vector2(0, -24), 4.4, straw)
	draw_line(Vector2(-3.6, -21.5), Vector2(3.6, -21.5), dark, 1.2)
	for ex: float in [-1.6, 1.6]:
		draw_line(Vector2(ex - 0.8, -25), Vector2(ex + 0.8, -23.4), wood.darkened(0.5), 0.9)
		draw_line(Vector2(ex + 0.8, -25), Vector2(ex - 0.8, -23.4), wood.darkened(0.5), 0.9)
