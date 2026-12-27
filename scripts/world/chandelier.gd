extends Node2D
## A heavy iron lamp on a rope. An arrow cuts the rope: the lamp falls and hurts everything below it.

const DAMAGE := 4
const REACH := Vector2(44, 30)
const LONGEST_ROPE := 200.0

var _vy := 0.0
var _falling := false
var _broken := false
var _t := 0.0
var _rope := 0.0
var _light: PointLight2D


func _ready() -> void:
	add_to_group("arrow_target")
	_light = Art.make_light(Color(1.0, 0.76, 0.42), 120.0, 1.0)
	add_child(_light)
	var room := get_parent() as Room
	if room and room.open_sky():
		_light.energy = 0.45  # the sky behind it would glow
	while room and not Room.is_solid(room.cell(int(position.x / 16.0), int((position.y - _rope) / 16.0))) and _rope < LONGEST_ROPE:
		_rope += 4.0
	if _rope >= LONGEST_ROPE:
		_rope = 120.0  # no ceiling up there


## Is this worth an arrow now? (the bow aims by itself, player.gd)
func wants_arrow() -> bool:
	return not _falling and not _broken


func arrow_area() -> Rect2:
	return Rect2() if _falling or _broken else Rect2(global_position + Vector2(-12, -maxf(_rope, 8.0)), Vector2(24, maxf(_rope, 8.0) + 10))


func arrow_hit(_arrow: Node2D) -> bool:
	if _falling or _broken:
		return false
	_falling = true
	Sound.play("bow_shot")
	return true


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not _falling:
		return
	_vy = minf(_vy + 900.0 * delta, 460.0)
	position.y += _vy * delta
	_strike()
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 12), 1)
	var floor_hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not floor_hit.is_empty() and floor_hit["collider"].has_method("smash"):
		floor_hit["collider"].smash()  # breaks through thick boards and falls on
		_vy = 60.0
	elif not floor_hit.is_empty() or position.y > 4000.0:
		_crash()


var _struck := {}

func _strike() -> void:
	var area := Rect2(global_position - Vector2(REACH.x * 0.5, 8), REACH)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not _struck.has(enemy.get_instance_id()) and enemy is Enemy and area.grow(6.0).has_point(enemy.global_position):
			_struck[enemy.get_instance_id()] = true
			enemy.take_hit(DAMAGE, Vector2.DOWN)
			enemy.crushed()
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and area.has_point(player.global_position):
		player.take_damage(1, global_position, false)


func _crash() -> void:
	_falling = false
	_broken = true
	_strike()
	Sound.play("slam")
	get_tree().call_group("world", "shake", 4.0, 0.25)
	create_tween().tween_property(_light, "energy", 0.0, 0.4)


func _draw() -> void:
	var iron := Color(0.36, 0.32, 0.36)
	if not _falling and not _broken:
		draw_rect(Rect2(-1, -_rope, 2, _rope - 4), Color(0.6, 0.48, 0.34))
	var tilt := 0.25 if _broken else (0.0 if _falling else sin(_t * 1.6) * 0.04)
	draw_set_transform(Vector2(0, 6 if _broken else 0), tilt)
	draw_rect(Rect2(-14, 2, 28, 3), iron)
	draw_rect(Rect2(-14, 2, 28, 1), iron.lightened(0.35))
	draw_rect(Rect2(-1, -5, 2, 8), iron)
	for x: int in [-13, -5, 3, 11]:
		draw_rect(Rect2(x, -3, 3, 5), Color(0.92, 0.88, 0.76))
		if not _broken:
			var h := 3.0 + roundf(absf(sin(_t * 8.0 + x)) * 2.0)
			draw_rect(Rect2(x, -3 - h, 3, h), Color(1.0, 0.72, 0.3))
			draw_rect(Rect2(x + 1, -1 - h, 1, h - 1), Color(1.0, 0.95, 0.7))
	if not _broken:
		Art.glow(self, Vector2(0, -4), 30.0, Color(1.0, 0.72, 0.35, 0.35))
