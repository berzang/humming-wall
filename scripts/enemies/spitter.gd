extends Enemy
## Spore Shaman: stands still. From far away it spits two spore balls (they can be cut with the sword).
## When the player comes close it bursts a cloud of spores around itself, so standing next to it is not safe.

const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const GRAVITY := 900.0
const RANGE := 230.0
const FIRE_INTERVAL := 1.9
const SHOT_SPEED := 147.5
const CLOSE := 46.0           ## The burst starts when the player is this close
const BURST_WARNING := 0.55

var _face := -1.0
var _cooldown := 1.0
var _charge := 0.0        ## Counts down before a shot
var _burst := 0.0         ## Counts down before the spore burst
var _burst_cd := 0.0
var _cloud := 0.0         ## The cloud is dangerous while this is above zero


func _init() -> void:
	max_hp = 4
	gold_drop = 5
	contact_damage = 1
	knockback_strength = 40.0
	body_color = Color(0.45, 0.12, 0.14)
	eye_color = Color(1.0, 0.45, 0.35)


func _ready() -> void:
	super()
	_cooldown = randf_range(0.6, 1.4)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 26)
	cs.shape = shape
	cs.position = Vector2(0, -5)
	add_child(cs)
	use_sprite("mushroom", Vector2(46, 61), 8.0)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	_knock = _knock.move_toward(Vector2.ZERO, 600.0 * delta)
	velocity.x = _knock.x
	move_and_slide()

	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var to_player := player.global_position - global_position
	if absf(to_player.x) > 2.0 and _charge <= 0.0:
		_face = signf(to_player.x)
	_cooldown -= delta
	_burst_cd -= delta
	_cloud -= delta
	if _cloud > 0.0 and hurt_in_area(player, Rect2(-46, -40, 92, 50), _face):
		_cloud = 0.0

	if _burst > 0.0:
		_burst -= delta
		if _burst <= 0.0:
			_burst_now()
	elif _charge > 0.0:
		_charge -= delta
		if _charge <= 0.0:
			_fire(player)
	elif to_player.length() < CLOSE and _burst_cd <= 0.0:
		_burst = BURST_WARNING
		play_anim("spores")
	elif _cooldown <= 0.0 and can_see(player, RANGE):
		_charge = 0.45
		play_anim("windup")
	elif not _anim.is_playing():
		play_anim("idle")
	_update_anim(_face, 1.0 if _burst > 0.0 or _charge > 0.0 else 0.0)


## A hit breaks the shot it is preparing, but not the spore burst.
func _on_hurt() -> void:
	if _charge > 0.0:
		_charge = 0.0
		_cooldown = 1.0


func _fire(player: Node2D) -> void:
	_cooldown = FIRE_INTERVAL
	play_anim("attack")
	Sound.play("cast")
	var aim := (player.global_position - global_position + Vector2(0, -2)).angle()
	for spread: float in [-0.14, 0.14]:
		var p: Area2D = ProjectileScript.new()
		p.position = position + Vector2(_face * 8.0, -10)
		p.velocity = Vector2.from_angle(aim + spread) * SHOT_SPEED
		p.tint = eye_color
		get_parent().add_child(p)


func _burst_now() -> void:
	_burst_cd = 1.8
	_cloud = 0.4
	Sound.play("vanish")
	var p := _death_burst()
	p.amount = 34
	p.lifetime = 0.7
	p.initial_velocity_max = 130.0
	p.color = Color(0.85, 0.3, 0.3, 0.8)
	get_parent().add_child(p)
