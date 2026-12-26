extends Area2D
## Oathfire: the wave of light thrown by the sword at full health. Flies straight and hurts each enemy once.

const SPEED := 330.0
const LIFETIME := 0.6

var direction := 1.0
var _age := 0.0
var _hits := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 26)
	cs.shape = shape
	add_child(cs)
	add_child(Art.make_light(Color(1.0, 0.9, 0.6), 60.0, 1.1))


func _physics_process(delta: float) -> void:
	_age += delta
	position.x += direction * SPEED * delta
	queue_redraw()
	if _age > LIFETIME:
		queue_free()
		return
	for body in get_overlapping_bodies():
		if body.has_method("take_hit"):
			if not _hits.has(body.get_instance_id()):
				_hits[body.get_instance_id()] = true
				body.call("take_hit", 1, Vector2(direction, 0))
		else:
			queue_free()  # wall


## Pixel crescent.
func _draw() -> void:
	var a := clampf((LIFETIME - _age) / 0.2, 0.0, 1.0)
	for i in 13:
		var y := -13 + i * 2
		var x := roundf(5.0 - y * y * 0.045) * direction
		draw_rect(Rect2(x - 3, y, 6, 2), Color(1.0, 0.78, 0.35, 0.7 * a))
		draw_rect(Rect2(x - 1, y, 3, 2), Color(1, 1, 0.88, a))
