extends Enemy
## The Shadow Warden (first boss). A state machine with three phases.
##   Scythe combo : close range. Raises the scythe, then cuts; from phase 2 a second cut follows.
##   Reaping leap : jumps on the player, the landing sends a shockwave to both sides.
##   Ghost charge : flies across the hall. Hitting the wall stuns him: the best time to attack.
##                  It passes under the high boards. It is always his first attack, so the player learns it.
##   Shadow burst : gathers power, then spikes burst out around him. Punishes standing too close.
##   Shadow rain  : (phase 2, or when the player stays up on the boards) orbs fall where the marks appear.
##   Spirits      : (phase 2) summons small spirits that chase the player.
## A lamp that falls on him stuns him too (three hang in his court, an arrow cuts the rope).
## Phase 2 starts at 65% health, phase 3 at 30%: faster, and attacks follow each other without a rest.

const ShockwaveScript := preload("res://scripts/enemies/shockwave.gd")
const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const SpiritScript := preload("res://scripts/enemies/spirit.gd")
const FRAMES := preload("res://resources/anim/warden.tres")

const BOSS_ID := "warden"
const BOSS_NAME := "The Warden"
const BOSS_SUBTITLE := "He chooses who goes to the wall"
const GRAVITY := 900.0
const LEAP_UP := 430.0
const TRIGGER_X := 9 * 16.0  ## The fight starts when the player passes this x
const HALF_HEIGHT := 30.0    ## Lower than the boards (64 pixels), so the charge passes under them
const SPRITE_SCALE := 2.0
const MAX_SPIRITS := 3
const MIN_SLASH_WARNING := 0.42  ## A running player needs 0.4 s to leave the reach of the scythe
const COLORS := [Color(0.62, 0.34, 1.0), Color(1.0, 0.3, 0.62), Color(1.0, 0.24, 0.2)]  ## Outline per phase

enum S { SLEEP, ROAR, IDLE, WALK, LEAP_WINDUP, LEAP, RECOVER, CHARGE_WINDUP, CHARGE, STUNNED, ORBS, DYING,
		SLASH_WINDUP, SLASH, BURST_WINDUP, BURST, SUMMON }

@export_group("Movement")
@export var walk_speed := 75.0
@export var charge_speed := 365.0

@export_group("Phases")
@export var phase_2_at := 0.65       ## Share of health
@export var phase_3_at := 0.3
@export var phase_speed: Array[float] = [1.0, 1.2, 1.4]

@export_group("Warning times (seconds)")
@export var slash_warning := 0.5
@export var leap_warning := 0.5
@export var charge_warning := 0.65
@export var burst_warning := 0.75
@export var orb_warning := 0.7

@export_group("Openings (seconds)")
@export var stun_time := 1.6
@export var lamp_stun_time := 2.2    ## After a lamp fell on him
@export var rest_time := 0.43
@export var stun_damage_bonus := 1   ## Extra damage taken while stunned

var _state := S.SLEEP
var _timer := 0.0
var _face := -1.0
var _phase := 1
var _was_airborne := false
var _last_attack := ""
var _first := true        ## The first attack is the charge
var _orbs_next := false   ## Phase 2 always opens with the shadow rain
var _combo_left := 0      ## Cuts left in the current combo
var _hit_done := false    ## One cut hurts only once
var _sprite: AnimatedSprite2D
var _material: ShaderMaterial
var _aura: PointLight2D
var _ghost_timer := 0.0
var _cracks := 0
var _taught := {}


func _init() -> void:
	max_hp = 40
	contact_damage = 1
	gold_drop = 0  # the reward comes from the death scene
	knockback_strength = 0.0
	body_color = Color(0.16, 0.14, 0.2)
	eye_color = Color(0.75, 0.35, 1.0)


func _ready() -> void:
	add_to_group("boss")
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(34, HALF_HEIGHT * 2.0)
	cs.shape = shape
	cs.position = Vector2(0, 20 - HALF_HEIGHT)  # the feet stay where the room put them
	add_child(cs)

	_material = ShaderMaterial.new()
	_material.shader = BOSS_SHADER
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FRAMES
	_sprite.material = _material
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.offset = Vector2(-49, -84)  # the bottom of the robe in the picture
	_sprite.position = Vector2(0, 20)
	_sprite.modulate.a = 0.0  # invisible until the fight starts
	add_child(_sprite)
	_sprite.play("idle")
	_aura = Art.make_light(COLORS[0], 150.0, 0.0)
	_aura.position = Vector2(0, -20)
	add_child(_aura)
	_set_color(COLORS[0])


# ------------------------------------------------------------------ State machine

func _physics_process(delta: float) -> void:
	_tick(delta)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	_timer -= delta
	if not is_on_floor() and _state != S.LEAP:
		velocity.y = minf(velocity.y + GRAVITY * delta, 500.0)

	match _state:
		S.SLEEP:
			velocity.x = 0.0
			if player.global_position.x > TRIGGER_X:
				_start_fight(player)
		S.ROAR, S.SUMMON, S.ORBS:
			velocity.x = 0.0
			if _timer <= 0.0:
				_rest()
		S.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_face_player(player)
			if _timer <= 0.0:
				_choose_attack(player)
		S.WALK:
			_face_player(player)
			velocity.x = _face * walk_speed * _speed()
			if _timer <= 0.0 or _distance(player) < 60.0:
				_choose_attack(player)
		S.SLASH_WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_slash()
		S.SLASH:
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			_hurt_in_area(player, Rect2(0.0, -62.0, 82.0, 84.0))
			if _timer <= 0.0:
				_end_slash(player)
		S.BURST_WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_burst()
		S.BURST:
			_hurt_in_area(player, Rect2(-80.0, -52.0, 160.0, 74.0))
			if _timer <= 0.0:
				_go(S.RECOVER, 0.5 / _speed())
		S.LEAP_WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_leap_at(player)
		S.LEAP:
			velocity.y = minf(velocity.y + GRAVITY * delta, 500.0)
			_trail(delta)
			if velocity.y < 0.0 or not is_on_floor():
				_was_airborne = true
			elif _was_airborne and not _on_boards():
				_slam()
		S.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _timer <= 0.0:
				_rest()
		S.CHARGE_WINDUP:
			velocity.x = -_face * 14.0  # leans back before flying forward
			if _timer <= 0.0:
				Sound.play("dash")
				_go(S.CHARGE, 3.0)
		S.CHARGE:
			velocity.x = _face * charge_speed * _speed()
			_trail(delta)
			if is_on_wall() or _timer <= 0.0:
				_crash()
		S.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if _timer <= 0.0:
				_go(S.IDLE, 0.3)
			_teach("lamp", Lang.t("%s: shoot the rope of a lamp when he stands under it.") % InputSetup.prompt("bow"))
		S.DYING:
			velocity = Vector2.ZERO
	move_and_slide()
	if is_on_floor() and _on_boards():
		position.y += 3.0  # he is too heavy for the boards and falls through
	_update_sprite()


func _go(state: S, time: float) -> void:
	_state = state
	_timer = time
	_hit_done = false
	match state:
		S.IDLE, S.WALK, S.STUNNED, S.RECOVER, S.ROAR:
			_sprite.play("idle")
		S.LEAP_WINDUP, S.CHARGE_WINDUP:
			_sprite.play("windup_2")
		S.BURST_WINDUP:
			_sprite.play("gather")
		S.ORBS, S.SUMMON:
			_sprite.play("summon")
	queue_redraw()


## A short pause between attacks. In phase 3 there is almost none.
func _rest() -> void:
	_go(S.IDLE, 0.15 if _phase == 3 else rest_time / _speed())


func _speed() -> float:
	return phase_speed[_phase - 1]


func _distance(player: Node2D) -> float:
	return absf(player.global_position.x - global_position.x)


func _face_player(player: Node2D) -> void:
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		_face = signf(dx)


## Picks an attack that fits the distance, and never the same one twice in a row.
func _choose_attack(player: Node2D) -> void:
	_face_player(player)
	var options: Array[String] = ["leap", "charge"]
	if _distance(player) < 100.0:
		options.append_array(["slash", "slash", "burst"])
	else:
		options.append_array(["walk", "charge"])
	if _phase >= 2:
		options.append("orbs")
		if get_tree().get_nodes_in_group("spirit").size() == 0:
			options.append("summon")
	elif player.global_position.y < global_position.y - 20.0:
		options.append_array(["orbs", "orbs"])  # no resting on the boards in phase 1
	var fresh := options.filter(func(o: String) -> bool: return o != _last_attack)
	var pick: String = fresh.pick_random()
	if _first:
		_first = false
		pick = "charge"
	elif _orbs_next:
		_orbs_next = false
		pick = "orbs"
	_last_attack = pick
	match pick:
		"slash":
			_combo_left = _phase - 1
			_sprite.play("windup")
			_go(S.SLASH_WINDUP, maxf(slash_warning / _speed(), MIN_SLASH_WARNING))
		"burst":
			_go(S.BURST_WINDUP, burst_warning / _speed())
		"leap":
			_go(S.LEAP_WINDUP, leap_warning / _speed())
		"charge":
			var warning := charge_warning / _speed()
			if not _taught.has("charge"):
				warning += 0.6  # the first one is slow: time to read and to jump
			_teach("charge", Lang.t("%s: up on the boards! His charge passes under them.") % InputSetup.prompt("jump"))
			_go(S.CHARGE_WINDUP, warning)
		"walk":
			_go(S.WALK, 1.2)
		"orbs":
			_rain_orbs(player)
			_go(S.ORBS, orb_warning + 0.3)
		"summon":
			_summon()
			_go(S.SUMMON, 0.9)


# ------------------------------------------------------------------ Attacks

func _slash() -> void:
	var cuts_done := _phase - 1 - _combo_left
	_sprite.play("slash" if cuts_done % 2 == 0 else "slash_2")
	velocity.x = _face * 135.0  # steps into the cut
	Sound.play("slash")
	_go(S.SLASH, 0.3)


func _end_slash(player: Node2D) -> void:
	if _combo_left > 0:
		_combo_left -= 1
		_face_player(player)
		_sprite.play("windup_2")
		_go(S.SLASH_WINDUP, slash_warning * 0.7 / _speed())
	else:
		_go(S.RECOVER, 0.6 / _speed())


func _burst() -> void:
	_sprite.play("burst")
	Sound.play("cast")
	_shake(4.0, 0.25)
	_go(S.BURST, 0.42)


## Hurts the player inside the area. It is written for facing right and mirrored for facing left.
func _hurt_in_area(player: Player, area: Rect2) -> void:
	if _hit_done:
		return
	if _face < 0.0:
		area.position.x = -area.end.x
	var body := Rect2(player.global_position - Vector2(5, 11), Vector2(10, 22))
	if Rect2(global_position + area.position, area.size).intersects(body):
		_hit_done = true
		player.take_damage(1, global_position)


func _leap_at(player: Node2D) -> void:
	var air_time := 2.0 * LEAP_UP / GRAVITY
	var vx := clampf((player.global_position.x - global_position.x) / air_time, -280.0, 280.0)
	velocity = Vector2(vx, -LEAP_UP)
	_was_airborne = false
	Sound.play("dash")
	_go(S.LEAP, 3.0)


func _slam() -> void:
	Sound.play("slam")
	_shake(7.0, 0.4)
	_dust_ring()
	for dir: float in [-1.0, 1.0]:
		var wave: Node2D = ShockwaveScript.new()
		wave.position = position + Vector2(dir * 16.0, 20.0)
		wave.direction = dir
		wave.speed = 200.0 * _speed()
		get_parent().add_child(wave)
	_go(S.RECOVER, 0.7 / _speed())


## Hits the wall: a long opening for the player.
func _crash() -> void:
	velocity.x = -_face * 60.0
	Sound.play("slam")
	_shake(6.0, 0.35)
	_crack(position.x + _face * 17.0, _face)
	_teach("dazed", "He is dazed. Now strike!")
	_go(S.STUNNED, stun_time)


## Short advice, each one once per fight.
func _teach(id: String, text: String) -> void:
	if _taught.has(id):
		return
	_taught[id] = true
	get_tree().call_group("hud", "show_toast", text, 2.6)


## A lamp on his head.
func crushed() -> void:
	if not _alive or _state in [S.SLEEP, S.ROAR, S.DYING]:
		return
	velocity.x = 0.0
	_combo_left = 0
	_shake(6.0, 0.35)
	_go(S.STUNNED, lamp_stun_time)


## Is he standing on boards only? Real ground carries him.
func _on_boards() -> bool:
	var room := get_parent() as Room
	if room == null:
		return false
	var row := int((position.y + 24.0) / 16.0)
	var boards := false
	for dx: float in [-16.0, 0.0, 16.0]:
		var c := room.cell(int((position.x + dx) / 16.0), row)
		if Room.is_solid(c):
			return false
		boards = boards or c == "-"
	return boards


func is_solid() -> bool:
	return super() and not _state in [S.SLEEP, S.ROAR, S.LEAP, S.CHARGE, S.DYING]


## Broken stone where he ran into the wall. It stays, and shows the player what the walls are good for.
func _crack(x: float, side: float) -> void:
	var scar := Node2D.new()
	scar.position = Vector2(x, position.y + 20.0)
	scar.z_index = 1
	var mark := _cracks
	_cracks += 1
	scar.draw.connect(func() -> void:
		for i in 7:
			var size := Vector2(2 + int(Art.hash01(i, mark, 1) * 3) * 2, 2 + int(Art.hash01(i, mark, 2) * 2) * 2)
			var at := Vector2(-side * roundf(Art.hash01(i, mark, 3) * 22.0), -size.y)
			scar.draw_rect(Rect2(at, size), Color(0.3, 0.3, 0.27) if i % 2 else Color(0.2, 0.21, 0.2))
			scar.draw_rect(Rect2(at, Vector2(size.x, 1)), Color(0.46, 0.45, 0.38)))
	get_parent().add_child(scar)
	var dust := _death_burst()
	dust.position = Vector2(x, position.y - 10.0)
	dust.color = Color(0.5, 0.48, 0.42)
	dust.gravity = Vector2(0, 260)
	get_parent().call_deferred("add_child", dust)


func _rain_orbs(player: Node2D) -> void:
	var count := 5 if _phase == 3 else 3
	for i in count:
		var x := player.global_position.x + (i - (count - 1) * 0.5) * 52.0
		var mark := _orb_mark(x)
		var t := create_tween()
		t.tween_interval(orb_warning + i * 0.08)
		t.tween_callback(func() -> void:
			mark.queue_free()
			_drop_orb(x))


func _drop_orb(x: float) -> void:
	if not _alive:
		return
	var orb: Area2D = ProjectileScript.new()
	orb.tint = COLORS[_phase - 1].lightened(0.2)
	orb.position = Vector2(x, 40.0)
	orb.velocity = Vector2(0, 230.0)
	get_parent().add_child(orb)


## Thin beam that shows where an orb will fall.
func _orb_mark(x: float) -> Node2D:
	var mark := Node2D.new()
	mark.position = Vector2(x, 0)
	var color: Color = COLORS[_phase - 1]
	mark.draw.connect(func() -> void:
		mark.draw_rect(Rect2(-5, 16, 10, 336), Color(color, 0.12))
		mark.draw_rect(Rect2(-1, 16, 2, 336), Color(color, 0.45)))
	get_parent().add_child(mark)
	return mark


func _summon() -> void:
	Sound.play("cast")
	for i in mini(_phase, MAX_SPIRITS):
		var spirit: Enemy = SpiritScript.new()
		spirit.position = position + Vector2((i - 0.5) * 60.0, -80.0)
		get_parent().add_child(spirit)


# ------------------------------------------------------------------ Entrance and phases

## The boss forms out of the shadows while the camera shows him. After the first time the scene is short.
func _start_fight(player: Player) -> void:
	var seen: bool = Game.flags.has("seen_warden")
	Game.flags["seen_warden"] = true
	var length := 1.05 if seen else 2.4
	_go(S.ROAR, length)
	_face_player(player)
	Sound.music("")
	get_tree().call_group("room", "lock_doors")
	_sprite.play_backwards("death")
	var t := create_tween()
	t.tween_property(_sprite, "modulate:a", 1.0, 0.3)
	t.parallel().tween_property(_aura, "energy", 1.0, length * 0.6)
	t.tween_interval(length * 0.4)
	t.tween_callback(func() -> void:
		Sound.play("roar")
		Sound.music("boss")
		_sprite.play("idle")
		_shake(5.0, 0.9)
		get_tree().call_group("hud", "show_boss", BOSS_NAME, hp, max_hp, BOSS_SUBTITLE, [phase_2_at, phase_3_at]))
	if not seen:
		get_tree().call_group("world", "boss_camera", self, length)


func take_hit(damage: int, dir: Vector2) -> void:
	if _state == S.SLEEP or _state == S.DYING or (_state == S.ROAR and _phase == 1):
		return
	if _state == S.STUNNED:
		damage += stun_damage_bonus
	super(damage, dir)
	get_tree().call_group("hud", "update_boss", hp, max_hp)
	if hp <= 0:
		return
	var share := float(hp) / max_hp
	if share <= phase_3_at and _phase < 3:
		_enter_phase(3)
	elif share <= phase_2_at and _phase < 2:
		_enter_phase(2)


func _enter_phase(phase: int) -> void:
	_phase = phase
	_orbs_next = true
	_combo_left = 0
	_set_color(COLORS[phase - 1])
	Sound.play("roar")
	_shake(7.0, 0.8)
	_dust_ring()
	_go(S.ROAR, 1.0)
	create_tween().tween_property(_aura, "energy", 1.0 + phase * 0.3, 0.8)


func _set_color(color: Color) -> void:
	_material.set_shader_parameter("outline", color)
	_aura.color = color


func _shake(strength: float, duration: float) -> void:
	get_tree().call_group("world", "shake", strength, duration)


# ------------------------------------------------------------------ Death and reward

func _die() -> void:
	_alive = false
	_go(S.DYING, 99.0)
	collision_layer = 0
	get_tree().call_group("spirit", "vanish")
	get_tree().call_group("projectile", "pop")
	Sound.music("")
	Sound.play("roar")
	_shake(8.0, 1.6)
	_sprite.pause()
	get_tree().call_group("world", "slow_motion", 0.25, 0.7)
	var t := create_tween()
	for i in 5:
		t.tween_callback(func() -> void: _flash = 0.1)
		t.tween_interval(0.12)
	t.tween_callback(_sprite.play.bind("death"))
	t.tween_interval(1.2)
	t.tween_callback(_finish_death)


func _finish_death() -> void:
	var parent := get_parent()
	for i in 60:
		var coin: RigidBody2D = GoldCoinScript.new()
		coin.position = position + Vector2(randf_range(-8, 8), -30)
		coin.linear_velocity = Vector2(randf_range(-160, 160), randf_range(-340, -160))
		parent.call_deferred("add_child", coin)
	parent.call_deferred("add_child", _death_burst())
	Game.bosses[BOSS_ID] = true
	Game.abilities["dash"] = true
	get_tree().call_group("hud", "hide_boss")
	get_tree().call_group("world", "play_room_music")
	get_tree().call_group("hud", "show_lines", [
		"The Warden's cloak still moves like a shadow. You put it on.",
		Lang.t("Shadow Dash  -  press %s to dash, even in the air") % InputSetup.prompt("dash")])
	get_tree().call_group("room", "unlock_doors")
	get_tree().call_group("world", "remember", BOSS_ID)
	queue_free()


# ------------------------------------------------------------------ Looks

func _update_sprite() -> void:
	_sprite.scale = Vector2(_face * SPRITE_SCALE, SPRITE_SCALE)
	var warning := _state in [S.SLASH_WINDUP, S.LEAP_WINDUP, S.CHARGE_WINDUP, S.BURST_WINDUP]
	var blink := 0.35 + 0.35 * sin(_t * 40.0) if warning and _timer < 0.25 else 0.0
	_material.set_shader_parameter("flash", 1.0 if _flash > 0.0 else blink)
	_sprite.position.y = 20.0 + sin(_t * 2.5) * 2.0
	_sprite.rotation = 0.0
	_sprite.position.x = 0.0
	if _state == S.CHARGE:  # he lies flat in the air, so the picture passes under the boards too
		_sprite.rotation = _face * 1.5
		_sprite.position += Vector2(-_face * 48.0, 4.0)
	elif _state == S.STUNNED:
		_sprite.rotation = -_face * 0.18 + sin(_t * 12.0) * 0.04


## Fading copies behind him during fast moves.
func _trail(delta: float) -> void:
	_ghost_timer -= delta
	if _ghost_timer > 0.0:
		return
	_ghost_timer = 0.05
	var ghost := Sprite2D.new()
	ghost.texture = FRAMES.get_frame_texture(_sprite.animation, _sprite.frame)
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.centered = false
	ghost.offset = _sprite.offset
	ghost.material = _material
	ghost.position = position + _sprite.position
	ghost.scale = _sprite.scale
	ghost.rotation = _sprite.rotation
	ghost.modulate = Color(1, 1, 1, 0.45)
	ghost.z_index = -1
	get_parent().add_child(ghost)
	var t := ghost.create_tween()
	t.tween_property(ghost, "modulate:a", 0.0, 0.3)
	t.tween_callback(ghost.queue_free)


func _dust_ring() -> void:
	var p := _death_burst()
	p.position = position + Vector2(0, 16)
	p.amount = 30
	p.direction = Vector2.UP
	p.spread = 85.0
	p.initial_velocity_max = 200.0
	p.color = COLORS[_phase - 1].lightened(0.3)
	get_parent().call_deferred("add_child", p)


## Stars above his head while stunned.
func _draw() -> void:
	if _state != S.STUNNED:
		return
	for i in 4:
		var a := _t * 5.0 + i * TAU / 4.0
		draw_rect(Rect2(Vector2(cos(a) * 20.0, -84 + sin(a) * 5.0).round(), Vector2(3, 3)), Color(1, 0.9, 0.5))
