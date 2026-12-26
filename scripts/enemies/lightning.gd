extends Area2D
## Morvath'ın şimşeği: önce yerde kırmızı bir iz parlar, sonra o noktaya yıldırım düşer.

const LAYER_PLAYER := 2
const HEIGHT := 340.0

@export var warn_time := 0.85
@export var strike_time := 0.22

var _age := 0.0
var _struck := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = LAYER_PLAYER
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, HEIGHT)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(0, -HEIGHT * 0.5)
	add_child(cs)


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age < warn_time:
		return
	if not _struck:
		_struck = true
		Sound.play("thunder")
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_damage(1, global_position, false)
	if _age > warn_time + strike_time:
		queue_free()


func _draw() -> void:
	if _age < warn_time:
		var k := _age / warn_time
		draw_rect(Rect2(-9, -HEIGHT, 18, HEIGHT), Color(1.0, 0.2, 0.25, 0.05 + 0.1 * k))
		draw_rect(Rect2(-9, -3, 18, 3), Color(1.0, 0.35, 0.35, 0.4 + 0.6 * k))
		return
	# Zikzak yıldırım
	var points := PackedVector2Array()
	for i in 12:
		points.append(Vector2(randf_range(-6, 6), -HEIGHT + i * HEIGHT / 11.0))
	draw_polyline(points, Color(1.0, 0.35, 0.45, 0.6), 9.0)
	draw_polyline(points, Color(1, 0.95, 1), 3.0)
