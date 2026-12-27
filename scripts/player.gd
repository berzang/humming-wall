class_name Player
extends CharacterBody2D
## Aren, the young hunter: running, jumping, sword (side / up / down in the air), bow, health and damage.
## Değerleri Inspector'dan oyun açıkken bile değiştirip "his" ayarı yapabilirsin.

const OathfireScript := preload("res://scripts/oathfire.gd")
const ArrowScript := preload("res://scripts/arrow.gd")

signal died
signal jumped
signal attacked(dir: Vector2)
signal shot(strong: bool)
signal blocked(perfect: bool)

const LOOK_AHEAD := 34.0
const RIDE_LOOK_AHEAD := 150.0  ## On the horse the camera shows more of the road
const FLAME_TIME := 10.0        ## Seconds until the carried flame goes out
const Brazier := preload("res://scripts/world/brazier.gd")
const BOW_HAND := Vector2(0, -14)  ## Where arrows start when he aims freely
const BODY := Vector2(10, 22)
const TOUCH := 3.0               ## Pixels a body may reach into an enemy
const PUSH_SPEED := 360.0
const DASH_EXTRA := 0.14         ## Seconds a dash may last longer to get through an enemy
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_HAZARD := 16

@export_group("Koşu")
@export var run_speed := 162.5
@export var ground_accel := 2100.0   ## Yerde hızlanma (yüksek = daha keskin)
@export var ground_decel := 2450.0   ## Yerde durma
@export var air_accel := 1500.0
@export var air_decel := 1050.0

@export_group("Zıplama")
@export var jump_height := 66.0       ## Piksel cinsinden en yüksek nokta (~4 karo)
@export var time_to_peak := 0.34      ## Tepeye çıkış süresi (saniye)
@export var fall_gravity_mult := 1.775  ## Düşerken yerçekimi çarpanı (daha "ağır" iniş)
@export var jump_cut_mult := 0.4      ## Tuş erken bırakılınca kalan yukarı hız oranı
@export var max_fall_speed := 450.0
@export var coyote_time := 0.1        ## Kenardan düştükten sonra zıplama hakkı
@export var jump_buffer_time := 0.12  ## Yere değmeden önce basılan zıplamayı hatırla

@export_group("Düşerken Zıplama")
## Zıplamadan bir kenardan düşerse, kullanılmamış zıplama hakkını havada kullanabilir.
## (Yerden zıpladıysa havada ek hakkı yoktur — bu double jump değil.)
@export var can_jump_after_falling := true

@export_group("Saldırı")
@export var attack_cooldown := 0.235   ## İki vuruş arası süre (saniye)
@export var attack_active_time := 0.09
@export var attack_buffer_time := 0.12 ## Biraz erken basılan saldırıyı hatırla (hızlı basınca vuruş kaybolmasın)
@export var pogo_velocity := -320.0   ## Havada aşağı vurunca zıplama hızı
@export var recoil_speed := 55.0     ## Yana vurunca geri sekme

@export_group("Strong Strike")
@export var power_time := 0.55       ## Hold the sword key this long, then let go
@export var power_factor := 3        ## Damage compared with a normal stroke
@export var power_walk := 0.4        ## He walks slowly while he gathers strength

@export_group("Bow")
@export var arrow_speed := 400.0
@export var strong_arrow_speed := 560.0
@export var draw_time := 0.5          ## Hold this long for a strong shot that flies through enemies
@export var bow_cooldown := 0.28
@export var bow_root_time := 0.12     ## A quick shot does not slow the run; after this he stands still to aim

@export_group("Block")
@export var perfect_time := 0.17      ## A hit so soon after the key was pressed is a perfect block
@export var guard_max := 3            ## Hits he can hold before the guard breaks
@export var guard_regen := 1.1        ## Seconds until one of them comes back
@export var stagger_time := 0.9       ## How long an enemy is stunned after a perfect block

@export_group("Shadow Dash")
@export var dash_speed := 385.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.385

@export_group("Wall Grip")
@export var wall_slide_speed := 57.5
@export var wall_jump_push := 192.5   ## Speed away from the wall
@export var wall_jump_lock := 0.13    ## The player cannot steer back to the wall at once

@export_group("İksir")
@export var potion_time := 0.425        ## İçme süresi: bu sırada hareket edemez, vurulursa yarım kalır

@export_group("Hasar")
@export var invuln_time := 2.5      ## Hasar aldıktan sonra dokunulmazlık süresi (saniye)
@export var hurt_knockback := Vector2(160, -170)
@export var hurt_lock_time := 0.215
@export var hazard_hop := 215.0      ## Diken hasarında yukarı hafif savrulma (~22 piksel)

var facing := 1
var input_enabled := true             ## Menü açıkken / geçişte kapatılır
var safe := false                     ## Final sahnesinde hasar almaz

var _gravity := 0.0
var _jump_velocity := 0.0
var _coyote_timer := 0.0
var _buffer_timer := 0.0
var _was_on_floor := false
var _jump_available := false
var _squash_tween: Tween
var _dead := false

var _invuln := 0.0
var _hurt_lock := 0.0
var _attack_cd := 0.0
var _attack_buffer := 0.0
var _glint_pending := false  ## Dokunulmazlık bitince küçük parıltı göster
var _fall_speed := 0.0
var _step_timer := 0.0
var _slash_left := 0.0
var _power := 0.0             ## How long the sword key has been held
var _power_armed := false     ## The key was pressed in this fight, not in a menu or before he was hurt
var _strong := false          ## The stroke that is under way is a strong one
var _power_light: PointLight2D
var _slash_dir := Vector2.RIGHT
var _slash_hits: Dictionary = {}
var _slash: Area2D
var _slash_shape: CollisionShape2D
var _hurtbox: Area2D
var _dash_left := 0.0
var _dash_extra := 0.0
var _dash_cd := 0.0
var _air_dash_available := true
var _ghost_timer := 0.0
var _double_available := true   ## Kuzgun Kanadı: havadaki ek zıplama
var _potion_left := 0.0
var _wall_coyote := 0.0       ## Wall Grip: he may still jump a moment after letting go
var _left_wall := 0.0
var _wall_side := 0.0          ## Wall Grip: -1 wall on the left, 1 on the right, 0 none
var _steer_lock := 0.0
var blocking := false
var guard := 3.0               ## Hits he can still hold
var _block_time := 0.0         ## Since the key was pressed
var _block_cd := 0.0
var _block_hit := 0.0          ## Shows the sparks
var _grace := 0.0              ## After a blocked hit the same attack does not count again
var _guard_rest := 0.0
var _input_rest := 0.0         ## After a menu or a talk the click that closed it is not a stroke
var _lock: Node2D = null       ## What the bow aims at by itself
var _by_hand := false          ## No target wanted: straight, up or diagonally
var aiming := false            ## Holding the bow drawn (interactable.gd ignores "up" meanwhile)
var _aim_time := 0.0
var _bow_cd := 0.0
var _shot_left := 0.0          ## The pose after the shot
var _aim_dir := Vector2.RIGHT
var _overlay := false          ## Aim line or shields are on the screen
var _guard_shown := 0.0        ## The shields over his head stay a little longer
var riding := false            ## On Ember (ride.gd): she runs by herself
var _ride_speed := 0.0
var _horse: AnimatedSprite2D
var _ride_act_left := 0.0      ## A stroke or a shot from the saddle is still to be seen
var _flame := 0.0              ## Seconds left of the carried flame (lamp.gd)

@onready var _visual: Node2D = $Visual
@onready var _body: Node2D = $Visual/Body
@onready var _figure: Figure = $Visual/Body/Figure
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	collision_layer = LAYER_PLAYER
	collision_mask = LAYER_WORLD
	_build_attack_area()
	_build_hurtbox()
	_power_light = Art.make_light(Color(1.0, 0.78, 0.4), 90.0, 0.0)
	_power_light.position = Vector2(-14, 6)
	add_child(_power_light)
	camera.zoom = Vector2.ONE  # pixel art tam katlarla büyüsün, oda daha geniş görünsün
	# Şövalyenin etrafındaki yumuşak ışık (karanlık odalarda yolu aydınlatır)
	var glow := Art.make_light(Color(1.0, 0.93, 0.82), 170.0, 0.55)  # zırh detayı kaybolmasın diye yumuşak
	glow.position = Vector2(0, -6)
	add_child(glow)


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_input_rest = 0.06


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_input_rest -= delta

	if _flame > 0.0:
		_flame -= delta
		queue_redraw()
		if _flame <= 0.0:
			_flame_out()

	# Fizik değerlerini her karede hesapla: Inspector'dan canlı ayar yapılabilsin.
	_gravity = 2.0 * jump_height / (time_to_peak * time_to_peak)
	_jump_velocity = -2.0 * jump_height / time_to_peak

	_invuln = maxf(_invuln - delta, 0.0)
	if _invuln <= 0.0 and _glint_pending:
		_glint_pending = false
		_spawn_glint()
	_hurt_lock = maxf(_hurt_lock - delta, 0.0)
	_attack_cd -= delta
	_bow_cd -= delta
	_shot_left -= delta
	if riding:
		_ride_physics(delta)
		return

	var on_floor := is_on_floor()
	var can_control := input_enabled and _hurt_lock <= 0.0 and _potion_left <= 0.0 and _input_rest <= 0.0
	_update_potion(delta, on_floor, can_control)
	if _potion_left > 0.0:
		can_control = false
	_dash_cd -= delta
	if on_floor:
		_air_dash_available = true
		_double_available = true

	# --- Gölge Atılımı (Muhafız'dan kazanılan yetenek) ---
	if can_control and Game.has_ability("dash") and Input.is_action_just_pressed("dash") \
			and _dash_cd <= 0.0 and _dash_left <= 0.0 and (on_floor or _air_dash_available):
		_dash_left = dash_time
		_dash_extra = 0.0
		_dash_cd = dash_cooldown
		if not on_floor:
			_air_dash_available = false
		var dir_in := Input.get_axis("move_left", "move_right")
		if dir_in != 0.0:
			facing = 1 if dir_in > 0.0 else -1
		_squash(Vector2(1.35, 0.75))
		Sound.play("dash")
		aiming = false
	if _dash_left > 0.0:
		_dash_left -= delta
		if _dash_left <= 0.0 and _inside_enemy():
			_grace = maxf(_grace, 0.2)  # coming out of an enemy does not hurt
			if _dash_extra < DASH_EXTRA and not is_on_wall():
				_dash_extra += delta
				_dash_left = 0.001  # a little further, until he is behind it
		velocity = Vector2(facing * dash_speed, 0.0)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_spawn_ghost()
		move_and_slide()
		_update_visual(delta)
		return

	# --- Zamanlayıcılar ---
	_coyote_timer = coyote_time if on_floor else _coyote_timer - delta
	if on_floor:
		_jump_available = true
	if can_control and Input.is_action_just_pressed("jump"):
		_buffer_timer = jump_buffer_time
	else:
		_buffer_timer -= delta

	# --- Yatay hareket ---
	# signf: çubuk hafif itilse de klavyedeki gibi tam hız (zıplama mesafeleri hep aynı kalsın)
	var dir := signf(Input.get_axis("move_left", "move_right")) if can_control else 0.0
	_update_bow(delta, can_control, dir)
	if dir != 0.0 and aiming and not InputSetup.mouse_aim() and _lock == null:
		facing = 1 if dir > 0.0 else -1
	if aiming and on_floor and _aim_time > bow_root_time:
		dir = 0.0
	_update_block(delta, can_control, on_floor)
	if blocking:
		if dir != 0.0:
			facing = 1 if dir > 0.0 else -1
		dir = 0.0
	_steer_lock = maxf(_steer_lock - delta, 0.0)
	_wall_side = _find_wall(dir)
	if _steer_lock > 0.0:
		dir = signf(velocity.x)
	var accel: float
	if _hurt_lock > 0.0:
		accel = 300.0  # geri itilme biraz sürsün
	elif on_floor:
		accel = ground_accel if dir != 0.0 else ground_decel
	else:
		accel = air_accel if dir != 0.0 else air_decel
	_update_power(delta, can_control)
	var speed := run_speed * (power_walk if _gathers() and on_floor else 1.0)
	velocity.x = move_toward(velocity.x, dir * speed, accel * delta)
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1

	# --- Yerçekimi ---
	var g := _gravity * (fall_gravity_mult if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)
	if _wall_side != 0.0:
		velocity.y = minf(velocity.y, wall_slide_speed)
		_air_dash_available = true
		_double_available = true
		facing = -int(_wall_side)
		_left_wall = _wall_side
		_wall_coyote = coyote_time
		if can_control and _buffer_timer > 0.0:
			_wall_jump()
	elif _wall_coyote > 0.0:  # he may press away from the wall a moment before he jumps
		_wall_coyote -= delta
		if can_control and _buffer_timer > 0.0 and not on_floor:
			_wall_side = _left_wall
			_wall_jump()

	# --- Zıplama ---
	# Yerdeyken (ya da kenardan yeni çıkmışken) normal zıplama.
	# Zıplamadan düştüyse hak hâlâ duruyor: havada da kullanabilir.
	var near_ground := _coyote_timer > 0.0
	var falling_with_jump := can_jump_after_falling and _jump_available and not on_floor
	var double_jump := Game.has_ability("double_jump") and _double_available and not on_floor \
			and not near_ground and not falling_with_jump
	if _buffer_timer > 0.0 and (near_ground or falling_with_jump or double_jump):
		if double_jump:
			_double_available = false
			_spawn_wings()
		velocity.y = _jump_velocity
		_buffer_timer = 0.0
		_coyote_timer = 0.0
		_jump_available = false
		_squash(Vector2(0.8, 1.2))
		_dust(5 if near_ground else 10, 70.0)  # havada kullanıldığı daha belli olsun
		Sound.play("jump")
		jumped.emit()

	# Tuş erken bırakılırsa kısa zıpla
	if can_control and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_mult

	# --- Saldırı ---
	if can_control and Input.is_action_just_pressed("attack"):
		_attack_buffer = attack_buffer_time
	else:
		_attack_buffer -= delta
	if can_control and _attack_buffer > 0.0 and _attack_cd <= 0.0:
		_attack_buffer = 0.0
		_start_slash()
	if _slash_left > 0.0:
		_slash_left -= delta
		_check_slash_hits()
		if _slash_left <= 0.0:
			_slash_shape.disabled = true

	_fall_speed = velocity.y
	move_and_slide()

	# --- Düşmana çarpma ve diken ---
	# Her karede bakılır: dikenin içinde kalan oyuncu, dokunulmazlığı bittikçe tekrar hasar alır.
	if _invuln <= 0.0:
		for area in _hurtbox.get_overlapping_areas():
			if area.is_in_group("hazard"):
				hit_hazard()
				break
		for body in _hurtbox.get_overlapping_bodies():
			var enemy := body as Enemy
			if enemy and enemy.is_alive():
				take_damage(enemy.contact_damage, enemy.global_position)
				break
	_keep_apart(delta)

	# --- Görsel ---
	if is_on_floor() and not _was_on_floor and _fall_speed > 120.0:
		var impact := clampf(_fall_speed / max_fall_speed, 0.0, 1.0)
		_squash(Vector2(1.0 + 0.25 * impact, 1.0 - 0.2 * impact))
		_dust(int(3 + 6 * impact), 50.0)
	_was_on_floor = is_on_floor()
	_update_visual(delta)


# ------------------------------------------------------------------ Riding (Ember) and carrying the flame

func start_riding(speed: float) -> void:
	_drop_power()
	riding = true
	_ride_speed = speed
	facing = 1
	_figure.pose = "ride"
	_horse = AnimatedSprite2D.new()
	_horse.sprite_frames = load("res://resources/anim/nightmare.tres")
	_horse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_horse.centered = false
	_horse.offset = Vector2(-76, -95)
	_visual.add_child(_horse)
	_visual.move_child(_horse, 0)  # behind him: his leg hangs down on this side of her
	_horse.play("gallop")
	_sit_on_horse()


func stop_riding() -> void:
	if not riding:
		return
	riding = false
	z_index = 0
	_figure.pose = ""
	_figure.position = Vector2.ZERO
	_horse.queue_free()


## He sits in the saddle and moves with her back. While he strikes or shoots only the arms change.
func _sit_on_horse() -> void:
	_figure.position = Vector2(9, -16 + [0, 0, -1, 1][_horse.frame % 4])
	if _ride_act_left <= 0.0:
		_figure.pose = "ride" if is_on_floor() else "ride_air"


## The horse runs by herself. The player jumps (hold for a longer jump) and strikes.
func _ride_physics(delta: float) -> void:
	var on_floor := is_on_floor()
	facing = 1
	_coyote_timer = coyote_time if on_floor else _coyote_timer - delta
	_buffer_timer = jump_buffer_time if input_enabled and Input.is_action_just_pressed("jump") else _buffer_timer - delta
	velocity.x = move_toward(velocity.x, _ride_speed, 1000.0 * delta)
	velocity.y = minf(velocity.y + _gravity * (fall_gravity_mult if velocity.y > 0.0 else 1.0) * delta, max_fall_speed)
	if _buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = _jump_velocity
		_buffer_timer = 0.0
		_coyote_timer = 0.0
		_dust(8, 80.0)
		Sound.play("jump")
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_mult
	if input_enabled and Input.is_action_just_pressed("attack") and _attack_cd <= 0.0:
		_start_slash()
		_ride_act("ride_attack", 0.21)
	if input_enabled and Input.is_action_just_pressed("bow") and _bow_cd <= 0.0 and Game.has_arrows():
		_aim_dir = _bow_direction(1.0)
		_shoot(false)
		_ride_act("ride_shoot", 0.22)
	if _slash_left > 0.0:
		_slash_left -= delta
		_check_slash_hits()
		_slash_shape.disabled = _slash_left <= 0.0
	move_and_slide()
	if _hurtbox.get_overlapping_areas().any(func(a: Area2D) -> bool: return a.is_in_group("hazard")) \
			or _hurtbox.get_overlapping_bodies().any(func(b: Node2D) -> bool: return b is Enemy and b.is_alive()):
		ride_hit()
	_update_visual(delta)
	_horse.speed_scale = 1.0 if on_floor else 0.25
	_ride_act_left -= delta
	z_index = -3 if riding and position.y > 20 * 16 else 0  # in a pit she is behind the edge, not in front of it
	_sit_on_horse()
	_visual.rotation = lerpf(_visual.rotation, 0.0 if on_floor else clampf(velocity.y / 900.0, -0.25, 0.25), 0.2)


func _ride_act(anim: String, seconds: float) -> void:
	_figure.pose = ""       # the same stroke again starts from its first picture
	_figure.play_again(anim)
	_figure.pose = anim
	_ride_act_left = seconds


## A hit on the ride costs a heart but never throws the player off the horse.
func ride_hit() -> void:
	if safe or _invuln > 0.0 or _dead:
		return
	_hurt(1)


# ------------------------------------------------------------------ Bow

## Hold the key to draw the bow, let go to shoot. A short press is a quick shot, a long one a strong shot.
func _update_bow(delta: float, can_control: bool, dir: float) -> void:
	if not aiming:
		if can_control and _bow_cd <= 0.0 and Input.is_action_just_pressed("bow"):
			if Game.has_arrows():
				aiming = true
				_aim_time = 0.0
				_by_hand = false
				_lock = null if _free_aim() else _best_target(Vector2.UP if Input.is_action_pressed("move_up") else Vector2(facing, 0))
				Sound.play("bow_draw")
			else:
				get_tree().call_group("hud", "show_toast", "No arrows. Every hit with the sword brings one back.", 1.8)
		return
	if not can_control:
		aiming = false  # hurt or in a conversation: the arrow stays in the quiver
		return
	if not _free_aim():
		_choose_target()
	var before := _aim_time
	_aim_time += delta
	_aim_dir = _bow_direction(dir)
	if before < _full_draw() and _aim_time >= _full_draw():
		_spawn_glint(Vector2(facing * 2, -14) + _aim_dir * 16.0)
		Sound.play("menu")
	if not Input.is_action_pressed("bow"):
		aiming = false
		_shoot(_aim_time >= _full_draw())


## With the mouse: exactly where it points. With the keys: straight ahead, up, or diagonally up when up and a side
## are held together. With a controller the right stick aims, too.
func _bow_direction(dir: float) -> Vector2:
	if _lock and not riding:
		var line := _target_point(_lock) - (global_position + BOW_HAND)
		if absf(line.x) > 3.0:
			facing = 1 if line.x > 0.0 else -1
		if _aim_time < _full_draw():  # a quick arrow sinks a little on its way
			var t := line.length() / arrow_speed
			line.y -= 0.5 * ArrowScript.GRAVITY * t * t
		return line.normalized()
	if InputSetup.mouse_aim():
		var mouse := get_global_mouse_position() if InputSetup.test_mouse == Vector2.INF else InputSetup.test_mouse
		var to_mouse := mouse - (global_position + BOW_HAND)
		if to_mouse.length() > 6.0:
			if absf(to_mouse.x) > 3.0:
				facing = 1 if to_mouse.x > 0.0 else -1
			var angle := clampf(atan2(-to_mouse.y, absf(to_mouse.x)), deg_to_rad(-75.0), PI * 0.5)
			return Vector2(cos(angle) * facing, -sin(angle))
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if InputSetup.using_pad and stick.length() > 0.5:
		if absf(stick.x) > 0.2:
			facing = 1 if stick.x > 0.0 else -1
		return stick.normalized()
	if Input.is_action_pressed("move_up"):
		return Vector2(facing, -1).normalized() if dir != 0.0 else Vector2.UP
	return Vector2(facing, 0)


## Edda has shown him how to draw faster.
func _full_draw() -> float:
	return draw_time * (0.6 if Game.flags.has("freed:archer") else 1.0)


## The mouse or the right stick aims, not the bow itself.
func _free_aim() -> bool:
	if InputSetup.mouse_aim():
		return true
	return InputSetup.using_pad and Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)).length() > 0.5


func _target_point(target: Node2D) -> Vector2:
	return target.arrow_area().get_center() if target.has_method("arrow_area") else target.global_position


## Everything on the screen an arrow could hit: enemies, and bells, ropes and the like that still wait for one.
func _targets() -> Array[Node2D]:
	var found: Array[Node2D] = []
	var hand := global_position + BOW_HAND
	for node in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("arrow_target"):
		if node.is_queued_for_deletion() or (node is Enemy and not node.is_alive()) or (node.has_method("wants_arrow") and not node.wants_arrow()):
			continue
		var at := _target_point(node)
		if absf(at.x - hand.x) > 300.0 or absf(at.y - hand.y) > 175.0:
			continue
		var wall := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(hand, at, LAYER_WORLD))
		if wall.is_empty() or wall["collider"] == node:
			found.append(node)
	return found


## The nearest target that lies about in the wanted direction.
func _best_target(wanted: Vector2) -> Node2D:
	var best: Node2D = null
	var best_cost := INF
	for target in _targets():
		var line := _target_point(target) - (global_position + BOW_HAND)
		var turn := absf(line.angle_to(wanted))
		var cost := line.length() + turn * 90.0
		if turn < deg_to_rad(50.0 if wanted == Vector2.UP else 82.0) and cost < best_cost:
			best = target
			best_cost = cost
	return best


## While the bow is drawn, a tap on an arrow key jumps to the next target on that side.
func _choose_target() -> void:
	if _lock and (not is_instance_valid(_lock) or not _lock in _targets()):
		_lock = null
	if _lock == null and not _by_hand:
		_lock = _best_target(Vector2(facing, 0))
	for key: Array in [["move_left", Vector2.LEFT], ["move_right", Vector2.RIGHT], ["move_up", Vector2.UP], ["move_down", Vector2.DOWN]]:
		if not Input.is_action_just_pressed(key[0]) or _aim_time <= 0.0:
			continue
		var from := _target_point(_lock) if _lock else global_position + BOW_HAND
		var next: Node2D = null
		for target in _targets():
			var line := _target_point(target) - from
			if target != _lock and line.normalized().dot(key[1]) > 0.35 \
					and (next == null or line.length() < (_target_point(next) - from).length()):
				next = target
		if next:
			_lock = next
			_by_hand = false
		elif key[1].x != 0.0 and signf(key[1].x) != facing:
			facing = int(key[1].x)
			_by_hand = false
			_lock = _best_target(key[1])
		elif key[1] == Vector2.UP:  # nothing up there: he aims by hand
			_lock = null
			_by_hand = true


func _shoot(strong: bool) -> void:
	_bow_cd = bow_cooldown
	_shot_left = 0.16
	Game.use_arrow()
	var arrow: Node2D = ArrowScript.new()
	arrow.velocity = _aim_dir * (strong_arrow_speed if strong else arrow_speed)
	if riding:
		arrow.velocity.x += _ride_speed
	arrow.damage = 2 if strong else 1
	arrow.pierce = strong
	arrow.burning = has_flame()
	arrow.free_shot = Game.endless_arrows
	var free_aim := _free_aim() or _lock != null
	arrow.lift = 5.0 if _aim_dir.y == 0.0 and not riding and not free_aim else 0.0
	arrow.position = position + (BOW_HAND if free_aim else Vector2(facing * 2, -9 if _aim_dir.y == 0.0 else -16)) + _aim_dir * 14.0 - (Vector2(0, 26) if riding else Vector2.ZERO)
	get_parent().add_child(arrow)
	Sound.play("bow_shot")
	shot.emit(strong)


# ------------------------------------------------------------------ Block

## Hold the key: hits from the front land on the sword. Pressed at the last moment it is a perfect block:
## it costs nothing, stuns the enemy and gives an arrow back.
func _update_block(delta: float, can_control: bool, on_floor: bool) -> void:
	_block_cd -= delta
	_block_hit -= delta
	_guard_shown -= delta
	_grace = maxf(_grace - delta, 0.0)
	var hold := can_control and on_floor and not aiming and _slash_left <= 0.0 and Input.is_action_pressed("block")
	if not hold:
		_stop_block()
	elif not blocking and _block_cd <= 0.0 and _attack_cd <= 0.05:
		blocking = true
		_block_time = 0.0
		Sound.play("guard")
	if blocking:
		_block_time += delta
	_guard_rest -= delta
	if not blocking and _guard_rest <= 0.0 and guard < guard_max:
		guard = minf(guard + delta / guard_regen, guard_max)
		queue_redraw()


func _stop_block() -> void:
	if blocking:
		blocking = false
		_block_cd = 0.22  # tapping the key all the time is not a perfect block


## Does the sword cover this side? Things that come straight from above are not covered.
func _guards(from: Vector2) -> bool:
	if not blocking:
		return false
	var d := from - global_position
	return signf(d.x) == facing or absf(d.x) < 6.0 if d.y > -34.0 or absf(d.x) > 20.0 else false


func _hold_hit(from: Vector2) -> void:
	var perfect := _block_time <= perfect_time * (1.6 if Game.easy() else 1.0)
	_grace = 0.4
	_block_hit = 0.14
	_guard_rest = 1.0
	_guard_shown = 1.5
	if perfect:
		velocity.x = -facing * 40.0
		Game.add_arrows(1)
		Sound.play("parry")
		_spawn_glint(Vector2(facing * 15, -14))
		_hitstop(0.09)
		_stun_enemy(from)
	else:
		velocity.x = -facing * 130.0
		guard -= 1.0
		Sound.play("block")
		_hitstop(0.04)
		if guard < 0.0:  # too many hits: the guard breaks, but it costs no heart
			guard = 0.0
			_stop_block()
			_block_cd = 1.0
			_hurt_lock = 0.45
			velocity = Vector2(-facing * 190.0, -90.0)
			Sound.play("slam")
	blocked.emit(perfect)
	queue_redraw()


func _stun_enemy(from: Vector2) -> void:
	var nearest: Enemy = null
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy and enemy.is_alive() and enemy.global_position.distance_to(from) < 60.0 \
				and (nearest == null or enemy.global_position.distance_to(from) < nearest.global_position.distance_to(from)):
			nearest = enemy
	if nearest:
		nearest.stun(stagger_time, facing)


## Small shields over the head: the hits he can still hold.
func _draw_guard() -> void:
	for i in guard_max:
		var at := Vector2((i - (guard_max - 1) * 0.5) * 9.0, -46)
		var full := guard >= i + 1.0
		var color := Color(0.86, 0.78, 0.6) if full else Color(0.3, 0.26, 0.3, 0.8)
		draw_rect(Rect2(at + Vector2(-4, -4), Vector2(8, 6)), UiStyle.INK)
		draw_rect(Rect2(at + Vector2(-3, 1), Vector2(6, 3)), UiStyle.INK)
		draw_rect(Rect2(at + Vector2(-3, -3), Vector2(6, 4)), color)
		draw_rect(Rect2(at + Vector2(-2, 1), Vector2(4, 1)), color)
		draw_rect(Rect2(at + Vector2(-1, 2), Vector2(2, 1)), color)


## Four corners around the target.
func _draw_lock(at: Vector2) -> void:
	var size := 12.0 + 1.5 * sin(Time.get_ticks_msec() / 90.0)
	at = at.round()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := (at + Vector2(x, y) * size).round()
			for part: Array in [[UiStyle.INK, 1.0], [UiStyle.LAMP, 0.0]]:
				var g: float = part[1]
				draw_rect(Rect2(minf(corner.x, corner.x - x * 5.0) - g, corner.y - g, 5.0 + g * 2.0, 2.0 + g * 2.0), part[0])
				draw_rect(Rect2(corner.x - g, minf(corner.y, corner.y - y * 5.0) - g, 2.0 + g * 2.0, 5.0 + g * 2.0), part[0])


## Dotted line where the arrow will fly. The strong shot flies straight and further.
func _draw_aim() -> void:
	var strong := _aim_time >= _full_draw()
	var speed := strong_arrow_speed if strong else arrow_speed
	var at := (BOW_HAND if _free_aim() or _lock else Vector2(facing * 2, -14 if _aim_dir.y == 0.0 else -16)) + _aim_dir * 22.0
	var fly := _aim_dir * speed
	for i in 13:
		for step in 2:
			at += fly * 0.022
			if not strong:
				fly.y += ArrowScript.GRAVITY * 0.022
		draw_rect(Rect2((at - Vector2.ONE).round() - Vector2.ONE, Vector2(4, 4)), Color(UiStyle.INK, 0.7 * (1.0 - i / 13.0)))
		draw_rect(Rect2((at - Vector2.ONE).round(), Vector2(2, 2)), Color(UiStyle.LAMP if strong else UiStyle.PARCHMENT, 0.75 * (1.0 - i / 13.0)))


func carry_flame() -> void:
	_flame = FLAME_TIME
	queue_redraw()


func has_flame() -> bool:
	return _flame > 0.0


func drop_flame() -> void:
	_flame = 0.0
	queue_redraw()


func _flame_out() -> void:
	drop_flame()
	Sound.play("vanish")
	get_tree().call_group("hud", "show_toast", "The flame went out.", 1.8)


## The carried flame floats over the head and gets smaller as its time runs out.
func _draw() -> void:
	if aiming:
		_draw_aim()
		if _lock and is_instance_valid(_lock):
			_draw_lock(to_local(_target_point(_lock)))
	if blocking or _guard_shown > 0.0 or guard < guard_max:
		_draw_guard()
	if _flame > 0.0:
		Brazier.draw_flame(self, Vector2(facing * 9, -30), 0.45 + 0.55 * _flame / FLAME_TIME, _flame * 1.7)


## Wall Grip (Ember's gift): which wall is the player holding? Only while falling and pressing towards it.
func _find_wall(dir: float) -> float:
	if not Game.has_ability("wall_grip") or is_on_floor() or dir == 0.0 or velocity.y < 0.0 or _steer_lock > 0.0:
		return 0.0
	return dir if is_on_wall() and signf(get_wall_normal().x) == -dir else 0.0


func _wall_jump() -> void:
	velocity = Vector2(-_wall_side * wall_jump_push, _jump_velocity * 0.94)
	facing = -int(_wall_side)
	_steer_lock = wall_jump_lock
	_wall_coyote = 0.0
	_wall_side = 0.0
	_buffer_timer = 0.0
	_jump_available = false
	_squash(Vector2(0.8, 1.2))
	_dust(6, 60.0)
	Sound.play("jump")
	jumped.emit()


## Duruşu günceller: öne eğilme, koşu tozu, dokunulmazlık titreşimi.
func _update_visual(delta: float) -> void:
	var on_floor := is_on_floor()
	var running := on_floor and absf(velocity.x) > 10.0
	var speed_k := velocity.x / run_speed * facing
	_visual.scale.x = facing
	_figure.hurt = _hurt_lock > 0.0
	_figure.dashing = _dash_left > 0.0
	_figure.on_wall = _wall_side != 0.0
	_figure.aim = Figure.aim_pose(_aim_dir)
	_figure.power = 0 if not _gathers() else (2 if _power >= power_time else 1)
	_figure.block = 0 if not blocking else (2 if _block_hit > 0.0 else 1)
	var overlay := aiming or blocking or guard < guard_max or _guard_shown > 0.0
	if overlay or _overlay:  # once more after the last frame, so nothing stays on the screen
		queue_redraw()
	_overlay = overlay
	_figure.bow = 1 if aiming else (2 if _shot_left > 0.0 else 0)
	_figure.walking = running
	_figure.sway = speed_k
	_figure.airborne = not on_floor
	_figure.vertical = clampf(velocity.y / 300.0, -1.0, 1.0)

	# The camera looks a little ahead in the running direction
	if input_enabled:
		camera.position.x = lerpf(camera.position.x, (RIDE_LOOK_AHEAD if riding else facing * LOOK_AHEAD), 1.0 - exp(-3.5 * delta))
	_step_timer -= delta
	if running and absf(velocity.x) > run_speed * 0.8 and _step_timer <= 0.0:
		_step_timer = 0.26
		_dust(2, 35.0)

	# Dokunulmazken yumuşakça soluklaşıp parlar; bitmesine yakın hızlanır
	if _invuln > 0.0:
		var rate := 22.0 if _invuln < 0.6 else 12.0
		_visual.modulate.a = 0.68 + 0.27 * sin(_invuln * rate)
	else:
		_visual.modulate.a = 1.0


# ------------------------------------------------------------------ Saldırı

func _build_attack_area() -> void:
	_slash = Area2D.new()
	_slash.name = "Slash"
	_slash.collision_layer = 0
	_slash.collision_mask = LAYER_ENEMY | LAYER_HAZARD
	_slash.monitorable = false
	_slash_shape = CollisionShape2D.new()
	_slash_shape.shape = RectangleShape2D.new()
	_slash_shape.disabled = true
	_slash.add_child(_slash_shape)
	add_child(_slash)


func _build_hurtbox() -> void:
	_hurtbox = Area2D.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = 0
	_hurtbox.collision_mask = LAYER_ENEMY | LAYER_HAZARD
	_hurtbox.monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 18)
	cs.shape = shape
	_hurtbox.add_child(cs)
	add_child(_hurtbox)


## Keep the sword key pressed after a stroke: he gathers strength. Let go when the blade shines: a strong strike.
## A hit, the bow or the block end it. The dash does not.
func _update_power(delta: float, can_control: bool) -> void:
	if not can_control or aiming or blocking or _wall_side != 0.0:
		_power = 0.0
		_power_armed = false
	elif Input.is_action_pressed("attack"):
		_power_armed = _power_armed or Input.is_action_just_pressed("attack")
		if _power_armed:
			var before := _power
			_power += delta
			if before < power_time and _power >= power_time:
				_spawn_glint(Vector2(-facing * 26, -4))
				Sound.play("guard")
	else:
		if _power >= power_time:
			_start_slash(true)
		_power = 0.0
		_power_armed = false
	_power_light.position.x = -facing * 18.0
	_power_light.energy = 0.0 if not _gathers() else (1.3 if _power >= power_time else 0.5 * _power / power_time)


func _drop_power() -> void:
	_power = 0.0
	_power_armed = false
	_power_light.energy = 0.0


## A short press is only a stroke; after this moment he visibly gathers strength.
func _gathers() -> bool:
	return _power > 0.24


func _start_slash(strong := false) -> void:
	_strong = strong
	aiming = false
	_stop_block()
	_shot_left = 0.0
	_attack_cd = attack_cooldown * (1.8 if strong else 1.0)
	_slash_left = attack_active_time * (1.5 if strong else 1.0)
	_slash_hits.clear()
	if Input.is_action_pressed("move_up"):
		_slash_dir = Vector2.UP
	elif Input.is_action_pressed("move_down") and not is_on_floor():
		_slash_dir = Vector2.DOWN
	else:
		_slash_dir = Vector2(facing, 0)

	var reach := Game.sword_reach() * (1.35 if strong else 1.0)
	var shape := _slash_shape.shape as RectangleShape2D
	if _slash_dir.y == 0.0:
		shape.size = Vector2(40 * reach, 30)  # animasyondaki kılıç izi kadar
		_slash_shape.position = Vector2(facing * (4 + 20 * reach), -5)
		if riding:  # from the saddle down to the road
			shape.size = Vector2(56 * reach, 62)
			_slash_shape.position = Vector2(12 + 28 * reach, -22)
	else:
		shape.size = Vector2(24, 26 * reach)
		_slash_shape.position = Vector2(0, _slash_dir.y * (11 + 13 * reach))
	_slash_shape.disabled = false
	if strong and _slash_dir.y == 0.0:
		velocity.x = facing * 190.0  # a step into the strike
		_shake(2.5, 0.15)
	if _slash_dir.y != 0.0 or reach > 1.0 or riding:
		_spawn_slash_fx(reach)  # yan vuruşun izi zaten animasyonda; uzun kılıç ek iz bırakır
	_figure.swing(0 if _slash_dir.y == 0.0 else (1 if _slash_dir.y < 0.0 else 2))  # hep aynı yönde
	Sound.play("slash")
	if _slash_dir.y == 0.0 and Game.oathfire_ready():
		var wave: Area2D = OathfireScript.new()
		wave.direction = facing
		wave.position = position + Vector2(facing * 22, -5)
		get_parent().add_child(wave)
	attacked.emit(_slash_dir)


func _check_slash_hits() -> void:
	for body in _slash.get_overlapping_bodies():
		var id := body.get_instance_id()
		if body.has_method("take_hit") and not _slash_hits.has(id):
			_slash_hits[id] = true
			if _strong and body is Enemy:
				body.power_hit(Game.sword_damage() * power_factor, _slash_dir)
			else:
				body.call("take_hit", Game.sword_damage(), _slash_dir)
			if body is Enemy:
				Game.add_arrows(1)  # sword and bow feed each other
			_on_slash_connected(true)
	for area in _slash.get_overlapping_areas():
		if area.is_in_group("projectile"):
			area.call("pop")  # gölge topunu kılıçla yok et
			_on_slash_connected(false)
		elif _slash_dir == Vector2.DOWN and area.is_in_group("hazard") and not _slash_hits.has("hazard"):
			_slash_hits["hazard"] = true
			_on_slash_connected(false)  # dikenin üstünden sek


func _on_slash_connected(hit_something_alive: bool) -> void:
	if _slash_dir == Vector2.DOWN:
		velocity.y = pogo_velocity  # dikenin / düşmanın üstünden sek
		_air_dash_available = true
		_double_available = true
	elif _slash_dir.y == 0.0 and not riding:  # a horse does not stop because of a sword
		velocity.x = -facing * recoil_speed
	if hit_something_alive:
		_hitstop(0.09 if _strong else 0.04)
		Sound.play("slam" if _strong else "hit")
		if _strong:
			_shake(5.0, 0.2)


func _spawn_slash_fx(reach: float) -> void:
	var fx := Node2D.new()
	fx.position = Vector2(14, -34) if riding else Vector2(0, -6)
	add_child(fx)
	var ang := _slash_dir.angle()
	var outer := 34.0 * reach
	var inner := 24.0 * reach
	var dir := _slash_dir
	var glow := Color(1.0, 0.72, 0.3) if _strong else Color(0.7, 0.9, 1.0)
	var trail := Color(1.0, 0.86, 0.5) if _strong else Color(0.92, 0.97, 1.0)
	fx.draw.connect(func() -> void:
		# Üç katmanlı hilal: dış parıltı, ana iz, parlak çekirdek
		var layers := [[outer + 4.0, inner - 2.0, 1.35, Color(glow, 0.22)],
				[outer, inner, 1.2, Color(trail, 0.85)],
				[outer - 1.5, outer - 7.0, 1.0, Color(1, 1, 1, 1)]]
		for l: Array in layers:
			var pts := PackedVector2Array()
			var n := 14
			var spread: float = l[2]
			for i in n + 1:
				pts.append(Vector2.from_angle(ang - spread + 2.0 * spread * i / n) * float(l[0]))
			for i in range(n, -1, -1):
				pts.append(Vector2.from_angle(ang - spread * 0.85 + 1.7 * spread * i / n) * float(l[1]) + dir * 3.0)
			fx.draw_colored_polygon(pts, l[3])
	)
	fx.queue_redraw()
	var flash := Art.make_light(glow, 110.0 if _strong else 60.0, 1.2)
	flash.position = dir * 18.0
	fx.add_child(flash)
	var t := fx.create_tween().set_parallel()
	t.tween_property(fx, "modulate:a", 0.0, 0.16)
	t.tween_property(fx, "scale", Vector2(1.12, 1.12), 0.16)
	t.tween_property(flash, "energy", 0.0, 0.16)
	t.chain().tween_callback(fx.queue_free)


func _shake(strength: float, seconds: float) -> void:
	get_tree().call_group("world", "shake", strength, seconds)


## Vuruş anında oyunu bir anlığına yavaşlatır: darbeye ağırlık verir.
func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	var timer := get_tree().create_timer(duration, true, false, true)
	timer.timeout.connect(Callable(Engine, "set").bind("time_scale", 1.0))


# ------------------------------------------------------------------ Bodies

func _inside_enemy() -> bool:
	var me := Rect2(global_position - BODY * 0.5, BODY)
	return get_tree().get_nodes_in_group("enemy").any(func(node: Node) -> bool:
		return node is Enemy and node.is_solid() and me.intersects(node.body_box()))


## Nobody walks through anybody. If the player and an enemy overlap, each one gives back its own step.
## They still touch by a few pixels (TOUCH), so running into an enemy hurts. The Shadow Dash goes through.
func _keep_apart(delta: float) -> void:
	if _dash_left > 0.0 or riding or _dead:
		return
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_solid():
			continue
		var me := Rect2(global_position - BODY * 0.5, BODY)
		var other := enemy.body_box()
		var overlap := me.intersection(other)
		if overlap.size.x <= TOUCH or overlap.size.y < 4.0:
			continue
		var side := signf(me.get_center().x - other.get_center().x)
		if side == 0.0:
			side = -facing
		var step := minf(overlap.size.x - TOUCH, PUSH_SPEED * delta)
		var mine := step
		if not enemy.is_in_group("boss"):  # a boss never gives way
			mine = minf(step, maxf(-velocity.x * side, 0.0) * delta)
			if enemy.move_and_collide(Vector2(-side * (step - mine), 0)):
				mine = step  # it stands at a wall
		move_and_collide(Vector2(side * mine, 0))


# ------------------------------------------------------------------ Hasar ve ölüm

## can_block: false for things a sword cannot stop (lightning, fire, falling weights).
func take_damage(amount: int, from: Vector2, can_block := true) -> void:
	if safe or _invuln > 0.0 or _grace > 0.0 or _dead or not is_physics_processing():
		return  # oda geçişi sırasında (ekran kararıkken) hasar alınmaz
	if can_block and _guards(from):
		_hold_hit(from)
		return
	_hurt_lock = hurt_lock_time
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * hurt_knockback.x, hurt_knockback.y)
	_hurt(amount)


## Hasarın ortak kısmı: can, dokunulmazlık, kırmızı parlama, ölüm.
func _hurt(amount: int) -> void:
	Game.set_hp(Game.hp - amount)
	_invuln = invuln_time * (1.4 if Game.easy() else 1.0)
	if _flame > 0.0:
		_flame_out()
	_potion_left = 0.0  # iksir yarım kaldı (harcanmaz)
	_drop_power()
	_glint_pending = true
	_hitstop(0.07)
	Sound.play("hurt")
	_figure.modulate = Color(1, 0.35, 0.35)
	create_tween().tween_property(_figure, "modulate", Color.WHITE, 0.3)
	if Game.hp <= 0:
		_die()


## Diken vb. tehlikeye değince çağrılır: 1 hasar ve yukarı hafif savrulma. Oyuncu olduğu yerden devam eder;
## içinde kaldıkça dokunulmazlığı her bittiğinde yeniden hasar alır.
func hit_hazard() -> void:
	if safe or _invuln > 0.0 or _dead or not is_physics_processing():
		return  # oda geçişinde yeni odanın dikenleri eski konumu "görmesin"
	velocity.y = minf(velocity.y, -hazard_hop)
	_hurt_lock = 0.12
	_squash(Vector2(0.85, 1.18))
	_hurt(1)


func _die() -> void:
	_dead = true
	_figure.dead = true
	Sound.play("death")
	velocity = Vector2.ZERO
	_glint_pending = false
	_visual.modulate.a = 1.0
	_slash_left = 0.0
	_slash_shape.set_deferred("disabled", true)
	var t := create_tween()
	t.tween_property(_body, "modulate", Color(1, 0.45, 0.45), 0.1)
	t.tween_interval(0.55)  # düşme animasyonu
	t.tween_property(_body, "modulate:a", 0.0, 0.3)
	t.tween_callback(died.emit)


## Ölümden sonra dünya tarafından çağrılır.
func revive() -> void:
	drop_flame()
	aiming = false
	blocking = false
	guard = guard_max
	Game.refill_arrows()
	_dead = false
	_figure.dead = false
	_invuln = 0.0
	_hurt_lock = 0.0
	velocity = Vector2.ZERO
	_body.modulate = Color.WHITE


func is_dead() -> bool:
	return _dead


## Oda değişince yeni yere yerleştirir. side: girilen kapının odadaki kenarı.
func place_at(pos: Vector2, side: String) -> void:
	global_position = pos
	reset_physics_interpolation()  # no gliding across the screen after a teleport
	camera.position = Vector2(LOOK_AHEAD * (-1 if side == "right" else 1), 0)
	_dash_left = 0.0
	_potion_left = 0.0
	_drop_power()
	aiming = false
	_attack_buffer = 0.0
	_buffer_timer = 0.0
	_slash_left = 0.0
	_slash_shape.disabled = true
	match side:
		"left":
			facing = 1
			velocity.y = 0.0
		"right":
			facing = -1
			velocity.y = 0.0
		"down":  # aşağıdan çıktı: yukarı fırlat, kenara yönelebilsin
			velocity = Vector2(0, -430)
			_jump_available = true
		"up":
			velocity = Vector2(velocity.x * 0.3, 0)
		_:
			velocity = Vector2.ZERO


# ------------------------------------------------------------------ Efektler

## Ayakların altında küçük bir toz bulutu (koşu, zıplama, iniş).
func _dust(amount: int, speed: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 85.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, -10)
	p.damping_min = 80.0
	p.damping_max = 120.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color = Color(0.8, 0.84, 0.95, 0.45)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	# Dünyaya ekle (oyuncuyla birlikte hareket etmesin)
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(0, 11)
	p.reset_physics_interpolation()
	p.emitting = true
	p.finished.connect(p.queue_free)


## Dokunulmazlık bitince gövdeden açılan ince, kısa bir ışık halkası.
func _spawn_glint(at := Vector2(0, -12)) -> void:
	var fx := Node2D.new()
	fx.position = at
	add_child(fx)
	fx.draw.connect(func() -> void:
		fx.draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 32, Color(0.75, 0.93, 1.0, 0.55), 1.2, true)
		Art.glow(fx, Vector2.ZERO, 18.0, Color(0.7, 0.9, 1.0, 0.3))
	)
	fx.scale = Vector2(0.6, 0.6)
	var t := fx.create_tween().set_parallel()
	t.tween_property(fx, "scale", Vector2(1.25, 1.25), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(fx, "modulate:a", 0.0, 0.28)
	t.chain().tween_callback(fx.queue_free)


# ------------------------------------------------------------------ İksir

func _update_potion(delta: float, on_floor: bool, can_control: bool) -> void:
	if _potion_left > 0.0:
		_potion_left -= delta
		if _potion_left <= 0.0 and Game.drink_potion():
			_heal_fx()
		return
	if not can_control or not Input.is_action_just_pressed("potion"):
		return
	if Game.potions <= 0:
		get_tree().call_group("hud", "show_toast", "No tonic left. Lenny brews more.", 1.8)
	elif Game.hp >= Game.max_hp:
		get_tree().call_group("hud", "show_toast", "You are not hurt.", 1.5)
	elif on_floor:
		_potion_left = potion_time
		_squash(Vector2(1.08, 0.92))


func _heal_fx() -> void:
	Sound.play("heal")
	_squash(Vector2(0.9, 1.12))
	_figure.modulate = Color(0.7, 1.5, 0.9)
	create_tween().tween_property(_figure, "modulate", Color.WHITE, 0.5)
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.7
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(8, 10)
	p.direction = Vector2.UP
	p.spread = 15.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 45.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.5, 1.0, 0.65, 0.8)
	p.emitting = true
	p.finished.connect(p.queue_free)
	add_child(p)


## Çift zıplamada sırtta bir an beliren kristal kanatlar.
func _spawn_wings() -> void:
	var fx := Node2D.new()
	fx.position = Vector2(0, -4)
	fx.z_index = -1
	add_child(fx)
	fx.draw.connect(func() -> void:
		for s: float in [-1.0, 1.0]:
			for i in 4:
				var out := Vector2(s * cos(0.55 - i * 0.38), -sin(0.55 - i * 0.38))
				var side := Vector2(-out.y, out.x) * 2.2
				fx.draw_colored_polygon(PackedVector2Array([side, out * (22.0 - i * 3.0), -side]), Color(0.65, 0.92, 1.0, 0.75))
	)
	var t := fx.create_tween().set_parallel()
	t.tween_property(fx, "scale", Vector2(1.15, 0.7), 0.28)
	t.tween_property(fx, "modulate:a", 0.0, 0.28)
	t.chain().tween_callback(fx.queue_free)


## Atılırken arkada kalan solgun gölge kopyası.
func _spawn_ghost() -> void:
	var ghost := Figure.new()
	ghost.kind = Figure.Kind.HERO
	ghost.dashing = true
	ghost.global_position = _visual.global_position
	ghost.scale = Vector2(facing, 1)
	ghost.modulate = Color(0.55, 0.8, 1.0, 0.55)
	get_parent().add_child(ghost)
	var t := ghost.create_tween()
	t.tween_property(ghost, "modulate:a", 0.0, 0.22)
	t.tween_callback(ghost.queue_free)


func _squash(amount: Vector2) -> void:
	if _squash_tween:
		_squash_tween.kill()
	_body.scale = amount
	_squash_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_body, "scale", Vector2.ONE, 0.2)
