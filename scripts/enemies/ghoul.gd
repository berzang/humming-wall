extends Enemy
## Burning Ghoul (old town): wanders, and when it sees the player it runs straight at them, burning.
## It cannot stop quickly: let it run past, or jump over it, and strike from behind.

const GRAVITY := 900.0
const WALK := 34.0
const RUN := 172.0
const SIGHT := 190.0
const WARNING := 0.45

enum S { WANDER, READY, RUN, TIRED }

var _state := S.WANDER
var _timer := 0.0
var _dir := -1.0


func _init() -> void:
	max_hp = 3
	gold_drop = 5
	contact_damage = 1
	knockback_strength = 90.0
	body_color = Color(0.7, 0.3, 0.12)
	eye_color = Color(1.0, 0.6, 0.2)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 28)
	cs.shape = shape
	cs.position = Vector2(0, -6)
	add_child(cs)
	use_sprite("ghoul", Vector2(28, 57), 8.0)
	add_child(Art.make_light(Color(1.0, 0.6, 0.25), 80.0, 0.9))


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)
	var player := get_tree().get_first_node_in_group("player") as Player
	var vx := 0.0
	var blocked := is_on_wall() and get_wall_normal().x * _dir < 0.0 or not ground_ahead(_dir)
	match _state:
		S.WANDER:
			if is_on_floor() and blocked:
				_dir *= -1.0
			vx = _dir * WALK
			if player and absf(player.global_position.y - global_position.y) < 40.0 and can_see(player, SIGHT):
				_dir = signf(player.global_position.x - global_position.x)
				_go(S.READY, WARNING)
		S.READY:
			if _timer <= 0.0:
				_go(S.RUN, 1.15)
		S.RUN:
			vx = _dir * RUN
			if blocked or _timer <= 0.0:
				_go(S.TIRED, 0.8)
		S.TIRED:
			if _timer <= 0.0:
				_go(S.WANDER, 0.0)
	velocity.x = vx + _knock.x
	move_and_slide()
	_anim.speed_scale = {S.WANDER: 0.5, S.READY: 0.2, S.RUN: 1.5}.get(_state, 0.25)
	_update_anim(_dir, 1.0 if _state == S.READY else 0.0)


func _go(state: S, time: float) -> void:
	_state = state
	_timer = time
