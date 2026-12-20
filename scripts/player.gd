class_name Player
extends CharacterBody2D
## Şövalye: koşma, zıplama, kılıç saldırısı (yan / yukarı / havada aşağı), can ve hasar alma.
## Değerleri Inspector'dan oyun açıkken bile değiştirip "his" ayarı yapabilirsin.

signal died
signal jumped
signal attacked(dir: Vector2)

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_HAZARD := 16

@export_group("Koşu")
@export var run_speed := 140.0
@export var ground_accel := 1600.0   ## Yerde hızlanma (yüksek = daha keskin)
@export var ground_decel := 2000.0   ## Yerde durma
@export var air_accel := 1100.0
@export var air_decel := 800.0

@export_group("Zıplama")
@export var jump_height := 66.0       ## Piksel cinsinden en yüksek nokta (~4 karo)
@export var time_to_peak := 0.36      ## Tepeye çıkış süresi (saniye)
@export var fall_gravity_mult := 1.7  ## Düşerken yerçekimi çarpanı (daha "ağır" iniş)
@export var jump_cut_mult := 0.4      ## Tuş erken bırakılınca kalan yukarı hız oranı
@export var max_fall_speed := 420.0
@export var coyote_time := 0.1        ## Kenardan düştükten sonra zıplama hakkı
@export var jump_buffer_time := 0.12  ## Yere değmeden önce basılan zıplamayı hatırla

@export_group("Düşerken Zıplama")
## Zıplamadan bir kenardan düşerse, kullanılmamış zıplama hakkını havada kullanabilir.
## (Yerden zıpladıysa havada ek hakkı yoktur — bu double jump değil.)
@export var can_jump_after_falling := true

@export_group("Saldırı")
@export var attack_cooldown := 0.26   ## İki vuruş arası süre (saniye)
@export var attack_active_time := 0.09
@export var attack_buffer_time := 0.12 ## Biraz erken basılan saldırıyı hatırla (hızlı basınca vuruş kaybolmasın)
@export var pogo_velocity := -320.0   ## Havada aşağı vurunca zıplama hızı
@export var recoil_speed := 110.0     ## Yana vurunca geri sekme

@export_group("Gölge Atılımı")
@export var dash_speed := 340.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.45

@export_group("İksir")
@export var potion_time := 0.5        ## İçme süresi: bu sırada hareket edemez, vurulursa yarım kalır

@export_group("Hasar")
@export var invuln_time := 2.5      ## Hasar aldıktan sonra dokunulmazlık süresi (saniye)
@export var hurt_knockback := Vector2(170, -190)
@export var hurt_lock_time := 0.25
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
var _slash_dir := Vector2.RIGHT
var _slash_hits: Dictionary = {}
var _slash: Area2D
var _slash_shape: CollisionShape2D
var _hurtbox: Area2D
var _dash_left := 0.0
var _dash_cd := 0.0
var _air_dash_available := true
var _ghost_timer := 0.0
var _double_available := true   ## Kuzgun Kanadı: havadaki ek zıplama
var _potion_left := 0.0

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
	camera.zoom = Vector2(1.35, 1.35)  # karaktere daha yakın kamera
	# Şövalyenin etrafındaki yumuşak ışık (karanlık odalarda yolu aydınlatır)
	var glow := Art.make_light(Color(1.0, 0.93, 0.82), 170.0, 0.55)  # zırh detayı kaybolmasın diye yumuşak
	glow.position = Vector2(0, -6)
	add_child(glow)
	var visor := Art.make_light(Color(0.6, 0.95, 1.0), 26.0, 0.8)
	visor.position = Vector2(3, -20)
	_visual.add_child(visor)


func _physics_process(delta: float) -> void:
	if _dead:
		return

	# Fizik değerlerini her karede hesapla: Inspector'dan canlı ayar yapılabilsin.
	_gravity = 2.0 * jump_height / (time_to_peak * time_to_peak)
	_jump_velocity = -2.0 * jump_height / time_to_peak

	_invuln = maxf(_invuln - delta, 0.0)
	if _invuln <= 0.0 and _glint_pending:
		_glint_pending = false
		_spawn_glint()
	_hurt_lock = maxf(_hurt_lock - delta, 0.0)
	_attack_cd -= delta

	var on_floor := is_on_floor()
	var can_control := input_enabled and _hurt_lock <= 0.0 and _potion_left <= 0.0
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
		_dash_cd = dash_cooldown
		if not on_floor:
			_air_dash_available = false
		var dir_in := Input.get_axis("move_left", "move_right")
		if dir_in != 0.0:
			facing = 1 if dir_in > 0.0 else -1
		_squash(Vector2(1.35, 0.75))
		Sound.play("dash")
	if _dash_left > 0.0:
		_dash_left -= delta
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
	var accel: float
	if _hurt_lock > 0.0:
		accel = 300.0  # geri itilme biraz sürsün
	elif on_floor:
		accel = ground_accel if dir != 0.0 else ground_decel
	else:
		accel = air_accel if dir != 0.0 else air_decel
	velocity.x = move_toward(velocity.x, dir * run_speed, accel * delta)
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1

	# --- Yerçekimi ---
	var g := _gravity * (fall_gravity_mult if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)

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

	# --- Görsel ---
	if is_on_floor() and not _was_on_floor and _fall_speed > 120.0:
		var impact := clampf(_fall_speed / max_fall_speed, 0.0, 1.0)
		_squash(Vector2(1.0 + 0.25 * impact, 1.0 - 0.2 * impact))
		_dust(int(3 + 6 * impact), 50.0)
	_was_on_floor = is_on_floor()
	_update_visual(delta)


## Duruşu günceller: öne eğilme, koşu tozu, dokunulmazlık titreşimi.
func _update_visual(delta: float) -> void:
	var on_floor := is_on_floor()
	var running := on_floor and absf(velocity.x) > 10.0
	var speed_k := velocity.x / run_speed * facing
	_visual.scale.x = facing
	var lean := clampf(speed_k, -1.0, 1.5) * (0.07 if on_floor else 0.04)
	if _hurt_lock > 0.0:
		lean = -0.22  # darbe alınca geriye savrulur
	_body.rotation = lerpf(_body.rotation, lean, 1.0 - exp(-14.0 * delta))
	_figure.walking = running
	_figure.sway = speed_k
	_figure.airborne = not on_floor
	_figure.vertical = clampf(velocity.y / 300.0, -1.0, 1.0)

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


func _start_slash() -> void:
	_attack_cd = attack_cooldown
	_slash_left = attack_active_time
	_slash_hits.clear()
	if Input.is_action_pressed("move_up"):
		_slash_dir = Vector2.UP
	elif Input.is_action_pressed("move_down") and not is_on_floor():
		_slash_dir = Vector2.DOWN
	else:
		_slash_dir = Vector2(facing, 0)

	var reach := Game.sword_reach()
	var shape := _slash_shape.shape as RectangleShape2D
	if _slash_dir.y == 0.0:
		shape.size = Vector2(28 * reach, 22)
		_slash_shape.position = Vector2(facing * (5 + 14 * reach), -1)
	else:
		shape.size = Vector2(24, 26 * reach)
		_slash_shape.position = Vector2(0, _slash_dir.y * (11 + 13 * reach))
	_slash_shape.disabled = false
	_spawn_slash_fx(reach)
	_figure.swing(0 if _slash_dir.y == 0.0 else (1 if _slash_dir.y < 0.0 else 2))  # hep aynı yönde
	Sound.play("slash")
	attacked.emit(_slash_dir)


func _check_slash_hits() -> void:
	for body in _slash.get_overlapping_bodies():
		var id := body.get_instance_id()
		if body.has_method("take_hit") and not _slash_hits.has(id):
			_slash_hits[id] = true
			body.call("take_hit", Game.sword_damage(), _slash_dir)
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
	elif _slash_dir.y == 0.0:
		velocity.x = -facing * recoil_speed
	if hit_something_alive:
		_hitstop(0.05)
		Sound.play("hit")


func _spawn_slash_fx(reach: float) -> void:
	var fx := Node2D.new()
	fx.position = Vector2(0, -1)
	add_child(fx)
	var ang := _slash_dir.angle()
	var outer := 26.0 * reach
	var inner := 18.0 * reach
	var dir := _slash_dir
	fx.draw.connect(func() -> void:
		# Üç katmanlı hilal: dış parıltı, ana iz, parlak çekirdek
		var layers := [[outer + 4.0, inner - 2.0, 1.35, Color(0.7, 0.9, 1.0, 0.22)],
				[outer, inner, 1.2, Color(0.92, 0.97, 1.0, 0.85)],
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
	var flash := Art.make_light(Color(0.75, 0.9, 1.0), 60.0, 1.2)
	flash.position = dir * 18.0
	fx.add_child(flash)
	var t := fx.create_tween().set_parallel()
	t.tween_property(fx, "modulate:a", 0.0, 0.16)
	t.tween_property(fx, "scale", Vector2(1.12, 1.12), 0.16)
	t.tween_property(flash, "energy", 0.0, 0.16)
	t.chain().tween_callback(fx.queue_free)


## Vuruş anında oyunu bir anlığına yavaşlatır: darbeye ağırlık verir.
func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	var timer := get_tree().create_timer(duration, true, false, true)
	timer.timeout.connect(Callable(Engine, "set").bind("time_scale", 1.0))


# ------------------------------------------------------------------ Hasar ve ölüm

func take_damage(amount: int, from: Vector2) -> void:
	if safe or _invuln > 0.0 or _dead or not is_physics_processing():
		return  # oda geçişi sırasında (ekran kararıkken) hasar alınmaz
	_hurt_lock = hurt_lock_time
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * hurt_knockback.x, hurt_knockback.y)
	_hurt(amount)


## Hasarın ortak kısmı: can, dokunulmazlık, kırmızı parlama, ölüm.
func _hurt(amount: int) -> void:
	Game.set_hp(Game.hp - amount)
	_invuln = invuln_time
	_potion_left = 0.0  # iksir yarım kaldı (harcanmaz)
	_glint_pending = true
	_hitstop(0.08)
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
	Sound.play("death")
	velocity = Vector2.ZERO
	_glint_pending = false
	_visual.modulate.a = 1.0
	_slash_left = 0.0
	_slash_shape.set_deferred("disabled", true)
	var t := create_tween()
	t.tween_property(_body, "modulate", Color(1, 0.2, 0.2), 0.1)
	t.tween_property(_body, "modulate:a", 0.0, 0.6)
	t.tween_callback(died.emit)


## Ölümden sonra dünya tarafından çağrılır.
func revive() -> void:
	_dead = false
	_invuln = 0.0
	_hurt_lock = 0.0
	velocity = Vector2.ZERO
	_body.modulate = Color.WHITE


func is_dead() -> bool:
	return _dead


## Oda değişince yeni yere yerleştirir. side: girilen kapının odadaki kenarı.
func place_at(pos: Vector2, side: String) -> void:
	global_position = pos
	_dash_left = 0.0
	_potion_left = 0.0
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
	p.emitting = true
	p.finished.connect(p.queue_free)


## Dokunulmazlık bitince gövdeden açılan ince, kısa bir ışık halkası.
func _spawn_glint() -> void:
	var fx := Node2D.new()
	fx.position = Vector2(0, -1)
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
		get_tree().call_group("hud", "show_toast", "Hiç iksirin yok. Lenny'den alabilirsin.", 1.8)
	elif Game.hp >= Game.max_hp:
		get_tree().call_group("hud", "show_toast", "Canın zaten dolu.", 1.5)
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
	ghost.kind = Figure.Kind.KNIGHT
	ghost.sway = 1.0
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
