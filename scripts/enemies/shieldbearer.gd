extends MiniBoss
## Bram the Shieldbearer (mini boss, Chapel of Oaths). He guards the chapel where the wedding was planned.
##   GUARD : walks behind his shield. Hits from the front are blocked.
##   CUT   : a wide sword cut. Afterwards the shield is down: hit him now.
##   BASH  : runs with the shield. Jump over him, he is slow to turn around.
##   THROW : (phase 2) throws his sword, it comes back like a boomerang.

const SwordScript := preload("res://scripts/enemies/thrown_sword.gd")
const GRAVITY := 900.0
const TURN_DELAY := 0.55   ## Time he needs to turn when the player gets behind him

enum S { GUARD, CUT_READY, CUT, BASH_READY, BASH, THROW, OPEN }

@export var walk_speed := 49.0
@export var bash_speed := 255.0

var _state := S.GUARD
var _turn := 0.0
var _cuts := 0
var _hit_done := false
var _last := ""


func _init() -> void:
	super()
	max_hp = 24
	boss_id = "bram"
	boss_name = "Bram the Shieldbearer"
	subtitle = "He guards a wedding that never was"
	reward_text = "Bram gives you his heart: one more heart"
	body_color = Color(0.4, 0.38, 0.32)
	eye_color = Color(1.0, 0.8, 0.45)


func _ready() -> void:
	super()
	add_shape(Vector2(26, 46), Vector2(0, -15))  # low enough to jump over
	use_sprite("skeleton", Vector2(47, 61), 8.0, 2.0, Color(1.0, 0.75, 0.35, 0.8))


func enter_phase() -> void:
	_go(S.GUARD, 0.8)


func shield_up() -> bool:
	return _state in [S.GUARD, S.BASH_READY, S.BASH]


func take_hit(damage: int, dir: Vector2) -> void:
	if awake and shield_up() and dir.x != 0.0 and signf(dir.x) != face:
		Sound.play("hit")
		var spark := _death_burst()
		spark.position = position + Vector2(face * 26.0, -26)
		spark.amount = 8
		spark.lifetime = 0.25
		spark.color = Color(1.0, 0.9, 0.6)
		get_parent().call_deferred("add_child", spark)
		return
	super(damage, dir)


func think(delta: float, player: Player) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	velocity.x = 0.0
	var dx := player.global_position.x - global_position.x
	match _state:
		S.GUARD:
			if signf(dx) != face and absf(dx) > 6.0:
				_turn += delta
				if _turn > TURN_DELAY:
					_turn = 0.0
					face = signf(dx)
			else:
				_turn = 0.0
				velocity.x = face * walk_speed if absf(dx) > 60.0 else 0.0
			if timer <= 0.0 and signf(dx) == face:
				_choose(absf(dx))
		S.CUT_READY:
			if timer <= 0.0:
				_hit_done = false
				Sound.play("slash")
				_go(S.CUT, 0.24)
		S.CUT:
			velocity.x = face * 70.0
			if not _hit_done:
				_hit_done = hurt_in_area(player, Rect2(-10, -62, 104, 70), face)
			if timer <= 0.0:
				_cuts -= 1
				if _cuts > 0:
					look_at_player(player)
					_go(S.CUT_READY, 0.5)
				else:
					_go(S.OPEN, 1.5 if phase == 1 else 1.2)
		S.BASH_READY:
			if timer <= 0.0:
				Sound.play("dash")
				_go(S.BASH, 0.95)
		S.BASH:
			velocity.x = face * bash_speed * (1.2 if phase == 2 else 1.0)
			if is_on_wall() and get_wall_normal().x * face < 0.0:
				shake(5.0, 0.3)
				Sound.play("slam")
				_go(S.OPEN, 1.5)
			elif timer <= 0.0:
				_go(S.OPEN, 0.8)
		S.THROW:
			if timer <= 0.0:
				_go(S.OPEN, 0.9)
		S.OPEN:
			if timer <= 0.0:
				look_at_player(player)
				_go(S.GUARD, 0.6)
	move_and_slide()
	_animate()


func _choose(distance: float) -> void:
	var pick := "cut" if distance < 95.0 else ("throw" if phase == 2 and _last != "throw" else "bash")
	if pick == _last and pick == "cut":
		pick = "bash"
	_last = pick
	match pick:
		"cut":
			_cuts = phase
			_go(S.CUT_READY, 0.68)
		"bash":
			_go(S.BASH_READY, 0.6)
		"throw":
			var sword: Area2D = SwordScript.new()
			sword.owner_body = self
			sword.position = position + Vector2(face * 24.0, -14)
			sword.direction = face
			get_parent().add_child(sword)
			Sound.play("dash")
			_go(S.THROW, 1.3)


func _go(state: S, time: float) -> void:
	_state = state
	timer = time


func _animate() -> void:
	match _state:
		S.GUARD, S.BASH_READY, S.BASH: play_anim("shield")
		S.CUT_READY: play_anim("windup")
		S.CUT, S.THROW: play_anim("attack")
		S.OPEN: play_anim("idle")
	_update_anim(face, 1.0 if _state in [S.CUT_READY, S.BASH_READY] else 0.0)


func give_reward() -> void:
	Game.max_hp += 1
	Game.heal_full()
