extends Enemy
## Donmuş Kafatası: havada süzülür, nişan alır ve arka arkaya iki buz topu atar.
## Nişan çizgisi sabitlendikten sonra kıpırdayan oyuncu kurtulur.

const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const SPEED := 61.0
const RANGE := 190.0
const KEEP := 95.0
const AIM_TIME := 0.75
const LOCK_TIME := 0.3     ## Atıştan bu kadar önce nişan sabitlenir
const SHOT_SPEED := 270.0

var _home := Vector2.ZERO
var _cooldown := 1.2
var _aim := 0.0
var _aim_dir := Vector2.RIGHT
var _shots_left := 0


func _init() -> void:
	max_hp = 4
	gold_drop = 6
	contact_damage = 1
	knockback_strength = 200.0
	body_color = Color(0.3, 0.4, 0.6)
	eye_color = Color(0.45, 0.9, 1.0)


func _ready() -> void:
	super()
	_home = global_position
	_cooldown = randf_range(0.8, 1.8)
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 8.0
	cs.shape = shape
	add_child(cs)
	use_sprite("skull", Vector2(24, 32), 0.0)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	var sees := to.length() < RANGE and _can_see(player)
	var goal := _home + Vector2(sin(_t * 0.9) * 16.0, sin(_t * 1.7) * 7.0)
	if sees:
		# Oyuncunun çaprazında, biraz yukarısında dur; yuvasından çok uzaklaşma
		goal = player.global_position + Vector2(-signf(to.x) * KEEP, -38.0 + sin(_t * 1.7) * 6.0)
		goal = _home + (goal - _home).limit_length(110.0)
	var desired := (goal - global_position).limit_length(SPEED)
	if _aim > 0.0:
		desired = Vector2.ZERO
	if _knock != Vector2.ZERO:
		velocity = _knock
		_knock = Vector2.ZERO
		_aim = 0.0  # vurulunca nişanı bozulur
		_cooldown = maxf(_cooldown, 0.8)
	velocity = velocity.move_toward(desired, 260.0 * delta)
	move_and_slide()

	_cooldown -= delta
	if _aim > 0.0:
		_aim -= delta
		if _aim > LOCK_TIME:
			_aim_dir = to.normalized()
		if _aim <= 0.0:
			_fire()
			_shots_left -= 1
			if _shots_left > 0:
				_aim = LOCK_TIME + 0.12  # ikinci atış: oyuncuya kısa bir an daha döner
				_aim_dir = to.normalized()
	elif sees and _cooldown <= 0.0:
		_aim = AIM_TIME
		_shots_left = 2
		_aim_dir = to.normalized()


func _process(_delta: float) -> void:
	_update_anim(1.0 if _aim_dir.x >= 0.0 else -1.0, 1.0 if _aim > 0.0 else 0.0)


func _can_see(player: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _fire() -> void:
	_cooldown = 2.0
	var p: Area2D = ProjectileScript.new()
	p.position = position + _aim_dir * 10.0
	p.velocity = _aim_dir * SHOT_SPEED
	p.tint = eye_color
	get_parent().add_child(p)
	velocity = -_aim_dir * 70.0


func _draw() -> void:
	if _aim > 0.0:
		var locked := _aim <= LOCK_TIME
		draw_line(_aim_dir * 14.0, _aim_dir * 210.0, Color(eye_color, 0.5 if locked else 0.18), 2.0 if locked else 1.0)
