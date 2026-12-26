extends StaticBody2D
## A platform that breaks shortly after the player steps on it, and comes back later.

const WIDTH := 32.0
const HOLD := 0.45
const AWAY := 2.0

var texture: Texture2D
var _timer := 0.0
var _broken := false
var _sensor: Area2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_shape(Vector2(WIDTH, 5), Vector2(0, 2.5), true))
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	_sensor.monitorable = false
	_sensor.add_child(_shape(Vector2(WIDTH - 6, 6), Vector2(0, -3), false))
	add_child(_sensor)


func _shape(size: Vector2, at: Vector2, one_way: bool) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = at
	cs.one_way_collision = one_way
	return cs


func _physics_process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		queue_redraw()
		if _timer <= 0.0:
			_broken = not _broken
			collision_layer = 0 if _broken else 1
			_timer = AWAY if _broken else 0.0
			if _broken:
				Sound.play("hit")
		return
	for body in _sensor.get_overlapping_bodies():
		if body is Player and body.is_on_floor():
			_timer = HOLD


func _draw() -> void:
	if _broken:
		if _timer < 0.4:  # about to come back
			draw_rect(Rect2(-WIDTH * 0.5, 0, WIDTH, 4), Color(1, 1, 1, 0.25))
		return
	var shake := Vector2(roundf(randf_range(-1.4, 1.4)), 0) if _timer > 0.0 else Vector2.ZERO
	for i in 2:
		var at := Vector2(-WIDTH * 0.5 + i * 16, 0) + shake
		draw_texture_rect_region(texture, Rect2(at, Vector2(16, 16)), Rect2(0, 64, 16, 16), Color(0.85, 0.7, 0.65))
		draw_rect(Rect2(at + Vector2(5 + i * 3, 0), Vector2(2, 4)), Color(0.05, 0.04, 0.05))
