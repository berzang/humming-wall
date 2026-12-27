extends Enemy
## Gölge Yarasası. Durumları:
##   PATROL: yuvasının etrafında süzülür.
##   CHASE:  oyuncuyu görünce kovalar. Araya duvar girerse A* ile etrafından dolaşır, bulamazsa yuvasına döner.
##   FLEE:   canı 1'e inince kısa süre kaçar, sonra yeniden saldırır.
##   AIM:    yaklaşınca durup titrer (uyarı).   BITE: gördüğü yere doğru hızla atılıp ısırır.
## Ayarlar: resources/flyer.tres

const ACCEL := 280.0

enum S { PATROL, CHASE, FLEE, AIM, BITE }

var stats: EnemyStats = preload("res://resources/flyer.tres")
var _state := S.PATROL
var _timer := 0.0

var _bite_cd := 0.6
var _bite_dir := Vector2.RIGHT
var _home := Vector2.ZERO
var _face := 1.0


func _init() -> void:
	max_hp = stats.max_hp
	gold_drop = stats.gold_drop
	contact_damage = 1
	knockback_strength = 230.0
	body_color = Color(0.22, 0.12, 0.28)
	eye_color = Color(1.0, 0.25, 0.3)


func _ready() -> void:
	super()
	_home = global_position
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	cs.shape = shape
	add_child(cs)
	use_sprite("eye", Vector2(47, 38), 0.0)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	_bite_cd -= delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var sees := player != null and can_see(player, stats.sight_range)
	var target := _home + Vector2(sin(_t * 1.3) * 14.0, sin(_t * 2.1) * 6.0)

	match _state:
		S.PATROL:
			if global_position.distance_to(_home) > 40.0:
				target = _next_step(_home)
			if sees:
				_state = S.CHASE
				_timer = stats.memory_time
		S.CHASE:
			if sees:
				_timer = stats.memory_time  # gördükçe süre yenilenir
				target = player.global_position + Vector2(0, -4)
				if _bite_cd <= 0.0 and global_position.distance_to(target) < stats.attack_range:
					_state = S.AIM
					_timer = stats.warning_time * (1.5 if Game.easy() else 1.0)
			elif player == null or _timer <= 0.0:
				_state = S.PATROL  # izini kaybetti
			else:
				target = _next_step(player.global_position)
		S.FLEE:
			if player:
				target = global_position + (global_position - player.global_position)
			if _timer <= 0.0:
				_state = S.CHASE
				_timer = stats.memory_time

		S.AIM:
			target = global_position
			if player:
				_bite_dir = (player.global_position - global_position).normalized()
				_face = signf(_bite_dir.x) if _bite_dir.x != 0.0 else _face
			if _timer <= 0.0:
				_state = S.BITE
				_timer = 0.38
				velocity = _bite_dir * stats.chase_speed
		S.BITE:
			if _timer <= 0.0 or get_slide_collision_count() > 0:
				_state = S.CHASE
				_timer = stats.memory_time
				_bite_cd = stats.rest_time

	var to_target := target - global_position
	var desired := to_target.normalized() * stats.speed if to_target.length() > 2.0 else Vector2.ZERO

	if _knock != Vector2.ZERO:
		velocity = _knock
		_knock = Vector2.ZERO
	if _state != S.BITE:
		velocity = velocity.move_toward(desired, (ACCEL * 3.0 if _state == S.AIM else ACCEL) * delta)
	if absf(velocity.x) > 5.0 and _state != S.AIM:
		_face = signf(velocity.x)
	move_and_slide()
	play_anim({S.AIM: "windup", S.BITE: "bite"}.get(_state, "fly"))
	_update_anim(_face, 1.0 if _state == S.AIM else 0.0)


## Duvarların etrafından dolaşan yoldaki (A*) bir sonraki nokta.
func _next_step(goal: Vector2) -> Vector2:
	var room := get_parent() as Room
	if room == null:
		return goal
	var path := room.find_path(global_position, goal)
	return path[1] if path.size() > 1 else goal


func take_hit(damage: int, dir: Vector2) -> void:
	super(damage, dir)
	if _alive and hp == 1:
		_state = S.FLEE
		_timer = stats.flee_time


## The bite goes through the player, otherwise he can push it away.
func is_solid() -> bool:
	return super() and _state != S.BITE
