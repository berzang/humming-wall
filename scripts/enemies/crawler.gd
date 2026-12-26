extends Enemy
## Grave Goblin. States:
##   PATROL: walks and turns at walls and ledges.
##   CHASE:  runs after the player it has seen; forgets them after stats.memory_time.
##   WINDUP: raises the blade (blinks). Step back, or hit it: a hit breaks the attack.
##   SLASH:  a wide cut on both sides.
##   HOP:    jumps back out of reach, then attacks again.
## Settings: resources/goblin.tres

const GRAVITY := 900.0
const HOP := Vector2(150.0, -170.0)

enum S { PATROL, CHASE, WINDUP, SLASH, HOP }

var stats: EnemyStats = preload("res://resources/goblin.tres")
var _state := S.PATROL
var _timer := 0.0
var _memory := 0.0
var _dir := -1.0
var _hit_done := false


func _init() -> void:
	max_hp = stats.max_hp
	gold_drop = stats.gold_drop
	contact_damage = 1
	knockback_strength = 130.0
	body_color = Color(0.2, 0.32, 0.16)
	eye_color = Color(0.8, 1.0, 0.35)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 24)
	cs.shape = shape
	cs.position = Vector2(0, -6)
	add_child(cs)
	use_sprite("goblin", Vector2(46, 61), 6.0)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	_memory -= delta
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)
	var player := get_tree().get_first_node_in_group("player") as Player
	var to := player.global_position - global_position if player else Vector2(9999, 0)
	if player and absf(to.y) < 46.0 and can_see(player, stats.sight_range):
		_memory = stats.memory_time
	var vx := 0.0

	match _state:
		S.PATROL:
			var hit_wall := is_on_wall() and get_wall_normal().x * _dir < 0.0
			if is_on_floor() and (hit_wall or not ground_ahead(_dir)):
				_dir *= -1.0
			vx = _dir * stats.speed
			if _memory > 0.0:
				_state = S.CHASE
		S.CHASE:
			if absf(to.x) > 6.0:
				_dir = signf(to.x)
			vx = _dir * stats.chase_speed if ground_ahead(_dir) else 0.0
			if absf(to.x) < stats.attack_range and absf(to.y) < 34.0 and _timer <= 0.0:
				_go(S.WINDUP, stats.warning_time * (1.5 if Game.easy() else 1.0))
			elif _memory <= 0.0:
				_state = S.PATROL
		S.WINDUP:
			if _timer <= 0.0:
				_hit_done = false
				Sound.play("slash")
				_go(S.SLASH, 0.2)
		S.SLASH:
			if player and not _hit_done:
				_hit_done = hurt_in_area(player, Rect2(-22, -28, 64, 34), _dir)
			if _timer <= 0.0:
				if ground_ahead(-_dir, 40.0):
					velocity.y = HOP.y
				_go(S.HOP, stats.rest_time)
		S.HOP:
			if not is_on_floor():
				vx = -_dir * HOP.x
			if _timer <= 0.0:
				_state = S.CHASE
				_timer = 0.15
	velocity.x = vx + _knock.x
	move_and_slide()
	_animate()


## A hit during the wind-up breaks the attack: striking first is rewarded.
func _on_hurt() -> void:
	if _state == S.WINDUP:
		_go(S.HOP, 0.4)


func _go(state: S, time: float) -> void:
	_state = state
	_timer = time


func _animate() -> void:
	match _state:
		S.PATROL, S.CHASE: play_anim("run" if absf(velocity.x) > 5.0 else "idle")
		S.WINDUP: play_anim("windup")
		S.SLASH: play_anim("attack")
		S.HOP: play_anim("idle")
	_update_anim(_dir, 1.0 if _state == S.WINDUP else 0.0)
