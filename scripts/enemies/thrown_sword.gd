extends Area2D
## Bram's sword: flies forward, slows down, and returns to his hand. Hurts the player on the way out and back.

const REACH_TIME := 0.65
const SPEED := 330.0

var direction := 1.0
var owner_body: Node2D
var _age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	cs.shape = shape
	add_child(cs)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://resources/anim/sword.tres")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(1.5, 1.5)
	add_child(sprite)
	sprite.play("spin")
	add_child(Art.make_light(Color(1.0, 0.85, 0.6), 50.0, 0.9))


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(owner_body) or _age > 3.0:
		queue_free()
		return
	if _age < REACH_TIME:
		position.x += direction * SPEED * (1.0 - _age / REACH_TIME * 0.7) * delta
	else:
		var hand := owner_body.position + Vector2(0, -14)
		position = position.move_toward(hand, SPEED * delta)
		if position.distance_to(hand) < 14.0:
			queue_free()
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_damage(1, global_position)
