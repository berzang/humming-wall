extends Enemy
## Servant of Morvath: throws a slow ball of fire that follows the player for a moment.
## When it is hit, or the player comes too close, it vanishes and appears somewhere else nearby.

const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const GRAVITY := 900.0
const SIGHT := 240.0
const CLOSE := 52.0
const STEPS := [-112.0, 112.0, -80.0, 80.0]   ## Places it may move to

enum S { WAIT, CAST, AFTER, VANISH }

var _state := S.WAIT
var _timer := 0.8
var _face := -1.0


func _init() -> void:
	max_hp = 4
	gold_drop = 7
	contact_damage = 1
	knockback_strength = 0.0
	body_color = Color(0.45, 0.05, 0.3)
	eye_color = Color(1.0, 0.65, 0.25)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 34)
	cs.shape = shape
	cs.position = Vector2(0, -9)
	add_child(cs)
	use_sprite("cultist", Vector2(41, 65), 8.0)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	velocity = Vector2(0, minf(velocity.y + GRAVITY * delta, 400.0))
	move_and_slide()
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var to := player.global_position - global_position
	match _state:
		S.WAIT:
			if absf(to.x) > 3.0:
				_face = signf(to.x)
			if to.length() < CLOSE:
				_vanish()
			elif _timer <= 0.0 and can_see(player, SIGHT):
				_go(S.CAST, 0.7, "cast")
		S.CAST:
			if _timer <= 0.0:
				_throw(player)
				_go(S.AFTER, 0.6, "after")
		S.AFTER:
			if _timer <= 0.0:
				_go(S.WAIT, 1.0, "idle")
		S.VANISH:
			_anim.modulate.a = move_toward(_anim.modulate.a, 0.0, delta * 5.0)
			if _timer <= 0.0:
				_appear()
	_update_anim(_face, 1.0 if _state == S.CAST and _timer < 0.3 else 0.0)


func _go(state: S, time: float, anim: String) -> void:
	_state = state
	_timer = time
	play_anim(anim)


func _throw(player: Node2D) -> void:
	Sound.play("cast")
	var ball: Area2D = ProjectileScript.new()
	ball.position = position + Vector2(_face * 14.0, -20)
	ball.velocity = (player.global_position - ball.global_position).normalized() * 125.0
	ball.follow = player
	ball.tint = eye_color
	get_parent().add_child(ball)


func _on_hurt() -> void:
	if hp > 0 and _state != S.VANISH:
		_vanish()


func _vanish() -> void:
	Sound.play("vanish")
	collision_layer = 0
	_go(S.VANISH, 0.5, "idle")


## Looks for a free place on the same floor.
func _appear() -> void:
	var steps := STEPS.duplicate()
	steps.shuffle()
	var space := get_world_2d().direct_space_state
	for step: float in steps:
		var at := global_position + Vector2(step, -4)
		var way := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), at, LAYER_WORLD)
		var ground := PhysicsRayQueryParameters2D.create(at, at + Vector2(0, 24), LAYER_WORLD)
		if space.intersect_ray(way).is_empty() and not space.intersect_ray(ground).is_empty():
			global_position = at
			reset_physics_interpolation()
			break
	collision_layer = LAYER_ENEMY
	_anim.modulate.a = 1.0
	_go(S.WAIT, 0.7, "idle")
