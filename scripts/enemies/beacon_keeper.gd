extends MiniBoss
## The Beacon Keeper (mini boss, Beacon Tower). She burns so that somebody can find the way home.
##   VOLLEY  : throws fireballs in a fan. They can be cut with the sword.
##   BEACONS : fire columns rise where the ground glows. She is tired afterwards: hit her now.
##   POUNCE  : jumps to the player's side when they stay far away.
## If the player has lit all the lamps of the tower first (lamp.gd), she does not fight: she can rest.
## In phase 2 the columns come as a wave across the floor.

const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const ColumnScript := preload("res://scripts/enemies/fire_column.gd")
const GRAVITY := 900.0
const FIRE := Color(1.0, 0.5, 0.2)

enum S { IDLE, VOLLEY_READY, VOLLEY, BURN, TIRED, POUNCE_READY, POUNCE }

var _state := S.IDLE
var _last := ""
var _volleys := 0
var _air := false


func _init() -> void:
	super()
	max_hp = 60
	boss_id = "beacon"
	boss_name = "The Beacon Keeper"
	subtitle = "She will not let the light go out"
	body_color = Color(0.4, 0.1, 0.12)
	eye_color = Color(1.0, 0.55, 0.2)


func _ready() -> void:
	super()
	add_shape(Vector2(40, 74), Vector2(0, -29))
	use_sprite("beast", Vector2(40, 69), 8.0, 2.0, Color(1.0, 0.45, 0.15, 0.6))


func _wake(player: Player) -> void:
	if not Game.flags.has("lamps:beacon"):
		super(player)
		return
	awake = true
	dying = true  # stops the state machine
	collision_layer = 0
	look_at_player(player)
	_update_anim(face)
	await get_tree().get_first_node_in_group("world").say([
		["Beacon Keeper", "The lamps... Somebody lit all the lamps."],
		["Beacon Keeper", "Then he found the way home. I do not have to burn any more."],
	])
	var t := create_tween()
	t.tween_property(_anim, "modulate:a", 0.0, 1.4)
	t.tween_callback(_finish_death)


func enter_phase() -> void:
	_go(S.IDLE, 0.7)


func think(delta: float, player: Player) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 450.0)
	if _state != S.POUNCE:
		velocity.x = 0.0
	match _state:
		S.IDLE:
			look_at_player(player)
			if timer <= 0.0:
				_choose(player)
		S.VOLLEY_READY:
			look_at_player(player)
			if timer <= 0.0:
				_throw_fire(player)
				_go(S.VOLLEY, 0.45)
		S.VOLLEY:
			if timer <= 0.0:
				_volleys -= 1
				if _volleys > 0:
					_go(S.VOLLEY_READY, 0.35)
				else:
					_go(S.IDLE, 0.55)
		S.BURN:
			if timer <= 0.0:
				_go(S.TIRED, 1.7 if phase == 1 else 1.4)
		S.TIRED:
			if timer <= 0.0:
				_go(S.IDLE, 0.3)
		S.POUNCE_READY:
			if timer <= 0.0:
				var air_time := 2.0 * 330.0 / GRAVITY
				velocity = Vector2(clampf((player.global_position.x - global_position.x) / air_time, -250.0, 250.0), -330.0)
				_air = false
				_go(S.POUNCE, 2.0)
		S.POUNCE:
			if not is_on_floor():
				_air = true
			elif _air:
				Sound.play("slam")
				shake(6.0, 0.35)
				_go(S.TIRED, 0.9)
	move_and_slide()
	match _state:
		S.VOLLEY_READY, S.VOLLEY: play_anim("breath")
		S.BURN: play_anim("burn")
		_: play_anim("idle")
	_anim.speed_scale = 0.45 if _state == S.TIRED else 1.0
	_update_anim(face, 1.0 if _state in [S.VOLLEY_READY, S.POUNCE_READY] else 0.0)


func _choose(player: Player) -> void:
	var far := absf(player.global_position.x - global_position.x) > 190.0
	var options := ["volley", "beacons", "pounce"] if far else ["volley", "beacons"]
	options.erase(_last)
	_last = options.pick_random()
	match _last:
		"volley":
			_volleys = phase
			_go(S.VOLLEY_READY, 0.6)
		"beacons":
			_raise_columns(player)
			_go(S.BURN, 1.5)
		"pounce":
			_go(S.POUNCE_READY, 0.55)


func _throw_fire(player: Player) -> void:
	Sound.play("cast")
	var from := position + Vector2(face * 30.0, -44)
	var aim := (player.global_position - from).angle()
	var count := 3 if phase == 1 else 4
	for i in count:
		var ball: Area2D = ProjectileScript.new()
		ball.position = from
		ball.velocity = Vector2.from_angle(aim + (i - (count - 1) * 0.5) * 0.22) * 190.0
		ball.tint = FIRE
		get_parent().add_child(ball)


## Phase 1: around the player. Phase 2: one after another, away from her.
func _raise_columns(player: Player) -> void:
	Sound.play("cast")
	var count := 3 if phase == 1 else 6
	for i in count:
		var column: Area2D = ColumnScript.new()
		if phase == 1:
			column.position.x = player.global_position.x + (i - 1) * 74.0
			column.delay = absi(i - 1) * 0.15
		else:
			column.position.x = global_position.x + face * (62.0 + i * 58.0)
			column.delay = i * 0.17
		column.position.y = position.y + 8.0
		get_parent().add_child(column)


func _go(state: S, time: float) -> void:
	_state = state
	timer = time


func give_reward() -> void:
	Game.abilities["oathfire"] = true
	reward_text = "New ability: Oathfire  -  at full health your sword throws a wave of light"
