class_name MiniBoss
extends Enemy
## What all mini bosses share: waking up, locked doors, health bar, second phase, death, reward and memory.
## The attacks are in the child classes (shieldbearer.gd, nightmare.gd, beacon_keeper.gd).

const WAKE_DISTANCE := 185.0

var boss_id := ""
var boss_name := ""
var subtitle := ""
var reward_text := ""
var phase := 1
var face := -1.0
var timer := 0.0
var awake := false
var dying := false


func _init() -> void:
	knockback_strength = 0.0
	gold_drop = 0
	contact_damage = 1


func _physics_process(delta: float) -> void:
	_tick(delta)
	timer -= delta
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or dying:
		return
	if awake:
		think(delta, player)
	else:
		velocity = Vector2(0, minf(velocity.y + 900.0 * delta, 400.0))
		move_and_slide()
		var to := player.global_position - global_position
		if absf(to.x) < WAKE_DISTANCE and absf(to.y) < 60.0 and player.is_on_floor():
			_wake(player)


## One step of the state machine. Each mini boss writes its own.
func think(_delta: float, _player: Player) -> void:
	pass


## Called when the fight starts and when phase 2 begins.
func enter_phase() -> void:
	pass


func add_shape(size: Vector2, center: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = center
	add_child(cs)


func look_at_player(player: Node2D) -> void:
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		face = signf(dx)


func shake(strength: float, duration: float) -> void:
	get_tree().call_group("world", "shake", strength, duration)


func _wake(player: Player) -> void:
	awake = true
	look_at_player(player)
	Sound.music("boss")
	Sound.play("roar")
	shake(4.0, 0.6)
	get_tree().call_group("room", "lock_doors")
	get_tree().call_group("hud", "show_boss", boss_name, hp, max_hp, subtitle, [0.5])
	enter_phase()


func take_hit(damage: int, dir: Vector2) -> void:
	if not awake or dying:
		return
	super(damage, dir)
	get_tree().call_group("hud", "update_boss", hp, max_hp)
	if phase == 1 and hp > 0 and hp <= max_hp / 2:
		phase = 2
		Sound.play("roar")
		shake(5.0, 0.5)
		enter_phase()


func _die() -> void:
	dying = true
	_alive = false
	collision_layer = 0
	Sound.music("")
	Sound.play("roar")
	shake(7.0, 1.0)
	get_tree().call_group("projectile", "pop")
	get_tree().call_group("world", "slow_motion", 0.3, 0.5)
	var t := create_tween()
	for i in 5:
		t.tween_callback(func() -> void:
			_flash = 0.1
			_update_anim(face))
		t.tween_interval(0.07)
		t.tween_callback(func() -> void:
			_flash = 0.0
			_update_anim(face))
		t.tween_interval(0.07)
	t.tween_callback(_finish_death)


func _finish_death() -> void:
	var parent := get_parent()
	for i in 40:
		var coin: RigidBody2D = GoldCoinScript.new()
		coin.position = position + Vector2(randf_range(-8, 8), -24)
		coin.linear_velocity = Vector2(randf_range(-150, 150), randf_range(-320, -150))
		parent.call_deferred("add_child", coin)
	var burst := _death_burst()
	burst.amount = 40
	burst.initial_velocity_max = 190.0
	parent.call_deferred("add_child", burst)
	if _anim.sprite_frames.has_animation("death"):
		_leave_body(parent)
	Game.bosses[boss_id] = true
	give_reward()
	get_tree().call_group("hud", "hide_boss")
	get_tree().call_group("world", "play_room_music")
	get_tree().call_group("room", "unlock_doors")
	get_tree().call_group("hud", "show_lines", [reward_text])
	get_tree().call_group("world", "remember", boss_id)
	queue_free()


func give_reward() -> void:
	pass
