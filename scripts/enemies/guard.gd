extends Enemy
## Yeminli İskelet: kalkanı önden gelen vuruşları keser.
## Kalkanına iki kez vurulursa sabrı taşar ve hemen karşı saldırıya geçer.
## Arkasından, üstünden ya da hamlesinden sonra kalkanı inmişken vurulur.

const GRAVITY := 900.0
const LUNGE_RANGE := 74.0
const LUNGE_SPEED := 215.0
const TURN_DELAY := 0.38  ## Oyuncu arkasına geçince dönmesi bu kadar sürer (vurma fırsatı)

enum S { PATROL, WINDUP, LUNGE, OPEN }

var stats: EnemyStats = preload("res://resources/guard.tres")  ## Ayarlar Inspector'dan değişir
var _state := S.PATROL
var _timer := 0.0
var _dir := -1.0
var _turn := 0.0
var _cooldown := 0.6
var _block := 0.0
var _blocked_hits := 0


func _init() -> void:
	max_hp = stats.max_hp
	gold_drop = stats.gold_drop
	contact_damage = 1
	knockback_strength = 110.0
	body_color = Color(0.2, 0.26, 0.42)
	eye_color = Color(0.5, 0.9, 1.0)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 24)
	cs.shape = shape
	cs.position = Vector2(0, -4)
	add_child(cs)
	use_sprite("skeleton", Vector2(47, 61), 8.0, 1.0, Color(0.5, 0.85, 1.0, 0.4))


func shield_up() -> bool:
	return _state == S.PATROL or _state == S.WINDUP


func take_hit(damage: int, dir: Vector2) -> void:
	if shield_up() and dir.x != 0.0 and signf(dir.x) != _dir:
		_block = 0.18
		_knock = Vector2(signf(dir.x) * 60.0, 0)
		_spark()
		Sound.play("hit")
		_blocked_hits += 1
		if _blocked_hits >= 2 and _state == S.PATROL:
			_blocked_hits = 0
			_state = S.WINDUP
			_timer = 0.3
		return
	super(damage, dir)


## A strong strike breaks through the shield: the shield goes down and he stands open.
func power_hit(damage: int, dir: Vector2) -> void:
	if shield_up():
		_spark()
		_blocked_hits = 0
		_state = S.OPEN
		_timer = 1.5
	super(damage, dir)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	_cooldown -= delta
	_block = maxf(_block - delta, 0.0)
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	_knock = _knock.move_toward(Vector2.ZERO, 600.0 * delta)
	var player := get_tree().get_first_node_in_group("player") as Player
	var to := player.global_position - global_position if player else Vector2(9999, 0)
	var sees := player != null and absf(to.y) < 44.0 and can_see(player, stats.sight_range)
	var vx := 0.0

	match _state:
		S.PATROL:
			if sees:
				if signf(to.x) != _dir and absf(to.x) > 4.0:
					_turn += delta
					if _turn >= TURN_DELAY:
						_turn = 0.0
						_dir = signf(to.x)
				else:
					_turn = 0.0
					if absf(to.x) < LUNGE_RANGE and _cooldown <= 0.0:
						_state = S.WINDUP
						_timer = 0.45
			elif is_on_wall() and get_wall_normal().x * _dir < 0.0:
				_dir *= -1.0
			if _state == S.PATROL:
				if _ground_ahead():
					vx = _dir * stats.speed if _turn <= 0.0 else 0.0
				elif not sees:
					_dir *= -1.0
		S.WINDUP:
			if _timer <= 0.0:
				_state = S.LUNGE
				_timer = 0.28
		S.LUNGE:
			if player:
				hurt_in_area(player, Rect2(0, -30, 58, 38), _dir)
			vx = _dir * LUNGE_SPEED if _ground_ahead() else 0.0
			if _timer <= 0.0:
				_state = S.OPEN
				_timer = 1.0
		S.OPEN:
			if _timer <= 0.0:
				_state = S.PATROL
				_cooldown = 0.8
	velocity.x = vx + _knock.x
	move_and_slide()
	match _state:
		S.WINDUP: play_anim("windup")
		S.LUNGE: play_anim("attack")
		S.OPEN: play_anim("idle")
		_: play_anim("shield" if sees else "walk")
	_update_anim(_dir, 1.0 if _state == S.WINDUP or _block > 0.0 else 0.0)


func _ground_ahead() -> bool:
	var from := global_position + Vector2(_dir * 12.0, 0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 18), LAYER_WORLD)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _spark() -> void:
	var p := _death_burst()
	p.position = position + Vector2(_dir * 12.0, -6)
	p.amount = 7
	p.lifetime = 0.25
	p.color = Color(0.8, 0.97, 1.0)
	get_parent().call_deferred("add_child", p)
