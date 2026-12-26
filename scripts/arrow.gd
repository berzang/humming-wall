extends Node2D
## An arrow from Aren's bow. It flies in a flat curve, hurts one enemy (a strong shot goes through) and
## sticks in walls, where it can be picked up again. An arrow that touches fire burns: it lights lamps and burns thorns.
##
## Things that react to arrows are in the group "arrow_target" and have two functions:
##   arrow_area() -> Rect2          where they can be hit (global)
##   arrow_hit(arrow) -> bool       true = the arrow stops here

const Brazier := preload("res://scripts/world/brazier.gd")
const LAYER_WORLD := 1
const LAYER_ENEMY := 4
const GRAVITY := 120.0
const LIFETIME := 4.0
const STUCK_TIME := 14.0
const PICKUP := 18.0

var velocity := Vector2.RIGHT * 400.0
var damage := 1
var pierce := false      ## Strong shot: flies on through enemies and does not sink
var burning := false
var free_shot := false   ## Archery game: does not go back into the quiver

var lift := 0.0          ## The bow is higher than the middle of the body: the picture starts there and sinks to the real path
var _age := 0.0
var _stuck := false
var _hits := {}
var _ball := CircleShape2D.new()


func _ready() -> void:
	add_to_group("arrow")
	_ball.radius = 4.0
	rotation = velocity.angle()
	if burning:
		ignite()


func ignite() -> void:
	burning = true
	if get_child_count() == 0:
		add_child(Art.make_light(Color(1.0, 0.7, 0.35), 80.0, 1.1))


func _physics_process(delta: float) -> void:
	_age += delta
	lift = move_toward(lift, 0.0, 70.0 * delta)
	queue_redraw()
	if _stuck:
		_wait_for_pickup()
		return
	if _age > LIFETIME:
		queue_free()
		return
	if not pierce:
		velocity.y += GRAVITY * delta
	rotation = velocity.angle()
	var from := position
	position += velocity * delta
	if _hit_targets() or _hit_enemies():
		queue_free()
		return
	_hit_wall(from)


func _hit_targets() -> bool:
	for target in get_tree().get_nodes_in_group("arrow_target"):
		if target.arrow_area().grow(3.0).has_point(global_position) and target.arrow_hit(self):
			return true
	return false


func _hit_enemies() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _ball
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = LAYER_ENEMY
	query.collide_with_areas = true
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		var other: Object = hit["collider"]
		if _hits.has(other.get_instance_id()):
			continue
		_hits[other.get_instance_id()] = true
		if other is Area2D:
			if other.is_in_group("projectile"):
				other.call("pop")
		elif other.has_method("take_hit"):
			other.call("take_hit", damage + (1 if burning else 0), velocity.normalized())
			Sound.play("hit")
			if not pierce:
				return true
	return false


func _hit_wall(from: Vector2) -> void:
	var ray := PhysicsRayQueryParameters2D.create(from, position, LAYER_WORLD)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	var room := get_parent() as Room
	if velocity.y < 0.0 and room and room.cell(int(position.x / 16.0), int(position.y / 16.0)) == "-":
		return  # thin platforms let arrows through from below
	if hit["normal"] == Vector2.ZERO:
		queue_free()
		return
	position = hit["position"] - velocity.normalized() * 2.0
	_stuck = true
	_age = 0.0
	Sound.play("arrow_stick")


func _wait_for_pickup() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and not free_shot and player.global_position.distance_to(global_position) < PICKUP and Game.arrows < Game.max_arrows():
		Game.add_arrows(1)
		Sound.play("coin")
		queue_free()
	elif _age > (1.0 if free_shot else STUCK_TIME):
		queue_free()


func _draw() -> void:
	if _stuck and _age > STUCK_TIME - 2.0 and fmod(_age, 0.2) < 0.1:
		return
	draw_set_transform(Vector2(0, -lift).rotated(-rotation))
	if pierce and not _stuck:
		draw_rect(Rect2(-46, -1, 34, 2), Color(1, 0.97, 0.85, 0.35))
		draw_rect(Rect2(-30, -0.5, 20, 1), Color(1, 1, 1, 0.6))
	draw_rect(Rect2(-12, -0.5, 14, 1), Color(0.8, 0.68, 0.5))
	draw_rect(Rect2(-14, -1.5, 4, 1), Color(0.9, 0.88, 0.82))
	draw_rect(Rect2(-14, 0.5, 4, 1), Color(0.9, 0.88, 0.82))
	draw_rect(Rect2(1, -1, 3, 2), Color(0.88, 0.92, 0.97))
	if burning:
		draw_set_transform(Vector2(2, 0) + Vector2(0, -lift).rotated(-rotation), -rotation)
		Brazier.draw_flame(self, Vector2(0, 3), 0.4, _age)
