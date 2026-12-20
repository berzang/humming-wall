extends Enemy
## GÖLGE MUHAFIZI (boss). Saldırılar:
##   Sıçrayış: oyuncunun üstüne atlar, yere vurunca iki yana şok dalgası yollar.
##   Hücum:   eğilip parlar, sonra duvara kadar koşar; duvara çarpınca sersemler (vurma fırsatı).
##   Gölge yağmuru (2. evre): tavandan oyuncunun üstüne gölge topları düşürür.
## Canı yarıya inince 2. evreye geçer: daha hızlı saldırır.

const ShockwaveScript := preload("res://scripts/enemies/shockwave.gd")
const ProjectileScript := preload("res://scripts/enemies/projectile.gd")

const BOSS_ID := "warden"
const BOSS_NAME := "GÖLGE MUHAFIZI"
const GRAVITY := 900.0
const WALK_SPEED := 46.0
const CHARGE_SPEED := 290.0
const LEAP_UP := 430.0
const TRIGGER_X := 9 * 16.0  ## Oyuncu bu x'i geçince dövüş başlar

enum S { SLEEP, ROAR, IDLE, WALK, LEAP_WINDUP, LEAP, RECOVER, CHARGE_WINDUP, CHARGE, STUNNED, ORBS, DYING }

var _state := S.SLEEP
var _timer := 0.0
var _face := -1.0
var _phase := 1
var _was_airborne := false
var _last_attack := ""
var _orbs_next := false  ## 2. evre her zaman yeni saldırıyla (gölge yağmuru) başlar


func _init() -> void:
	max_hp = 36
	contact_damage = 1
	gold_drop = 0  # ödül ölüm sahnesinde
	knockback_strength = 0.0
	body_color = Color(0.16, 0.14, 0.2)
	eye_color = Color(0.75, 0.35, 1.0)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 40)
	cs.shape = shape
	add_child(cs)


# ------------------------------------------------------------------ Durum makinesi

func _physics_process(delta: float) -> void:
	_tick(delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	_timer -= delta
	var speed_mult := 1.3 if _phase == 2 else 1.0

	if not is_on_floor() and _state != S.LEAP:
		velocity.y = minf(velocity.y + GRAVITY * delta, 500.0)

	match _state:
		S.SLEEP:
			velocity.x = 0.0
			if player.global_position.x > TRIGGER_X:
				_start_fight()
		S.ROAR:
			velocity.x = 0.0
			if _timer <= 0.0:
				_go(S.IDLE, 0.5)
		S.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_face_player(player)
			if _timer <= 0.0:
				_choose_attack(player)
		S.WALK:
			_face_player(player)
			velocity.x = _face * WALK_SPEED * speed_mult
			if _timer <= 0.0 or absf(player.global_position.x - global_position.x) < 30.0:
				_choose_attack(player)
		S.LEAP_WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_leap_at(player)
		S.LEAP:
			velocity.y = minf(velocity.y + GRAVITY * delta, 500.0)
			if velocity.y < 0.0 or not is_on_floor():
				_was_airborne = true
			elif _was_airborne:
				_slam()
		S.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _timer <= 0.0:
				_go(S.IDLE, 0.45 / speed_mult)
		S.CHARGE_WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_go(S.CHARGE, 3.0)
		S.CHARGE:
			velocity.x = _face * CHARGE_SPEED * speed_mult
			if is_on_wall() or _timer <= 0.0:
				velocity.x = -_face * 60.0
				_shake(5.0, 0.35)
				_go(S.STUNNED, 1.3 / speed_mult)
		S.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if _timer <= 0.0:
				_go(S.IDLE, 0.3)
		S.ORBS:
			velocity.x = 0.0
			if _timer <= 0.0:
				_go(S.IDLE, 0.6)
		S.DYING:
			velocity = Vector2.ZERO
	move_and_slide()


func _go(state: S, time: float) -> void:
	_state = state
	_timer = time
	queue_redraw()


func _face_player(player: Node2D) -> void:
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 4.0:
		_face = signf(dx)


func _choose_attack(player: Node2D) -> void:
	var dist := absf(player.global_position.x - global_position.x)
	var options := ["leap", "charge"]
	if dist > 140.0:
		options.append("walk")
	if _phase == 2:
		options.append("orbs")
	var pick: String = options[randi() % options.size()]
	if pick == _last_attack:  # aynı saldırıyı üst üste yapmasın
		pick = options[(options.find(pick) + 1) % options.size()]
	if _orbs_next:
		_orbs_next = false
		pick = "orbs"
	_last_attack = pick
	match pick:
		"leap":
			_go(S.LEAP_WINDUP, 0.5)
		"charge":
			_face_player(player)
			_go(S.CHARGE_WINDUP, 0.65)
		"walk":
			_go(S.WALK, 1.1)
		"orbs":
			_rain_orbs(player)
			_go(S.ORBS, 0.9)


func _start_fight() -> void:
	Sound.music("boss")
	Sound.play("roar")
	_go(S.ROAR, 1.4)
	_shake(4.0, 0.8)
	get_tree().call_group("room", "lock_doors")
	get_tree().call_group("hud", "show_boss", BOSS_NAME, hp, max_hp)


func _leap_at(player: Node2D) -> void:
	var air_time := 2.0 * LEAP_UP / GRAVITY
	var vx := clampf((player.global_position.x - global_position.x) / air_time, -260.0, 260.0)
	velocity = Vector2(vx, -LEAP_UP)
	_was_airborne = false
	_go(S.LEAP, 3.0)


func _slam() -> void:
	Sound.play("slam")
	_shake(6.0, 0.4)
	for dir: float in [-1.0, 1.0]:
		var wave: Node2D = ShockwaveScript.new()
		wave.position = position + Vector2(dir * 16.0, 20.0)
		wave.direction = dir
		wave.speed = 200.0 * (1.25 if _phase == 2 else 1.0)
		get_parent().add_child(wave)
	_go(S.RECOVER, 0.7)


func _rain_orbs(player: Node2D) -> void:
	for i in 3:
		var orb: Area2D = ProjectileScript.new()
		orb.position = Vector2(player.global_position.x + (i - 1) * 56.0, 40.0 + i * 18.0)
		orb.velocity = Vector2(0, 120.0)
		get_parent().add_child(orb)


func take_hit(damage: int, dir: Vector2) -> void:
	if _state == S.SLEEP or _state == S.DYING:
		return
	super(damage, dir)
	get_tree().call_group("hud", "update_boss", hp, max_hp)
	if _phase == 1 and hp <= max_hp / 2 and hp > 0:
		_phase = 2
		_orbs_next = true
		_shake(5.0, 0.6)
		_go(S.ROAR, 0.9)


func _shake(strength: float, duration: float) -> void:
	get_tree().call_group("world", "shake", strength, duration)


# ------------------------------------------------------------------ Ölüm ve ödül

func _die() -> void:
	_alive = false
	_state = S.DYING
	collision_layer = 0
	_shake(7.0, 1.6)
	var t := create_tween()
	for i in 6:
		t.tween_callback(func() -> void: _flash = 0.12)
		t.tween_interval(0.22)
	t.tween_callback(_finish_death)


func _finish_death() -> void:
	var parent := get_parent()
	for i in 60:
		var coin: RigidBody2D = GoldCoinScript.new()
		coin.position = position + Vector2(randf_range(-8, 8), -10)
		coin.linear_velocity = Vector2(randf_range(-160, 160), randf_range(-340, -160))
		parent.call_deferred("add_child", coin)
	parent.call_deferred("add_child", _death_burst())
	Game.bosses[BOSS_ID] = true
	Game.abilities["dash"] = true
	get_tree().call_group("hud", "hide_boss")
	get_tree().call_group("world", "play_room_music")
	get_tree().call_group("hud", "show_lines", [
		"Yeni yetenek: GÖLGE ATILIMI  —  %s ile atıl, havada da kullanabilirsin" % InputSetup.prompt("dash")])
	get_tree().call_group("room", "unlock_doors")
	queue_free()


# ------------------------------------------------------------------ Çizim

func _draw() -> void:
	draw_set_transform(Vector2(0, 20), 0.0, Vector2(_face, 1))  # (0,0) = ayaklar
	var iron := _color(body_color)
	var iron_light := _color(body_color.lightened(0.25))
	var iron_dark := _color(body_color.darkened(0.5))
	var glow := eye_color
	var crouch := 0.0
	var lean := 0.0
	match _state:
		S.LEAP_WINDUP, S.CHARGE_WINDUP:
			crouch = 5.0
		S.CHARGE:
			lean = 6.0
		S.STUNNED:
			crouch = 7.0
			lean = -3.0
		S.SLEEP:
			crouch = 3.0
	var breathe := sin(_t * 2.0) * 0.6

	# Pelerin (arkada, yırtık)
	var cape := PackedVector2Array([Vector2(-6 + lean, -36 + crouch), Vector2(-14 + lean * 0.5, -30 + crouch)])
	for i in 6:
		cape.append(Vector2(-18 + i * 2.5 + sin(_t * 3.0 + i) * 1.2, -2.0 + (3.0 if i % 2 == 0 else 0.0)))
	cape.append(Vector2(-3, -10))
	draw_colored_polygon(cape, _color(Color(0.22, 0.05, 0.12)))

	# Bacaklar
	draw_rect(Rect2(-9, -14 + crouch * 0.5, 7, 14 - crouch * 0.5), iron_dark)
	draw_rect(Rect2(3, -14 + crouch * 0.5, 7, 14 - crouch * 0.5), iron_dark)
	draw_rect(Rect2(-11, -3, 10, 3), iron)
	draw_rect(Rect2(2, -3, 11, 3), iron)

	# Gövde zırhı ve parlayan çekirdek
	var body_c := Vector2(lean * 0.6, -26 + crouch + breathe)
	draw_colored_polygon(Art.ellipse(body_c, Vector2(13, 14), 24), iron)
	draw_colored_polygon(Art.ellipse(body_c + Vector2(-2, -3), Vector2(8, 8), 18), iron_light)
	Art.glow(self, body_c + Vector2(2, 2), 14.0, Color(glow, 0.55))
	draw_circle(body_c + Vector2(2, 2), 3.2, _color(glow.lightened(0.3)))
	# Omuzluklar
	draw_colored_polygon(Art.ellipse(body_c + Vector2(-9, -9), Vector2(7, 5), 14, PI, TAU), iron_light)
	draw_colored_polygon(Art.ellipse(body_c + Vector2(9, -9), Vector2(7, 5), 14, PI, TAU), iron_light)

	# Dev kılıç / satır (önde)
	var hand := body_c + Vector2(13 + lean * 0.4, 2)
	var tip := hand + (Vector2(26, -6) if _state == S.CHARGE else Vector2(10, 22))
	if _state == S.LEAP_WINDUP or _state == S.ORBS or _state == S.ROAR:
		tip = hand + Vector2(-4, -30)
	var blade_dir := (tip - hand).normalized()
	var side := Vector2(-blade_dir.y, blade_dir.x) * 3.0
	draw_colored_polygon(PackedVector2Array([hand + side, tip + side * 0.4, tip + blade_dir * 4.0,
			tip - side * 0.4, hand - side]), _color(Color(0.55, 0.55, 0.62)))
	draw_line(hand + blade_dir * 3.0, tip, _color(Color(0.8, 0.8, 0.88)), 1.0)
	draw_line(hand - side * 1.8, hand + side * 1.8, iron_dark, 2.5)

	# Boynuzlu miğfer ve göz yarığı
	var head := body_c + Vector2(3 + lean * 0.3, -17)
	draw_colored_polygon(Art.ellipse(head, Vector2(8, 8.5), 20), iron)
	for s: float in [-1.0, 1.0]:
		var horn := Art.bezier(head + Vector2(4 * s, -5), head + Vector2(12 * s, -9), head + Vector2(10 * s, -19), 10)
		draw_colored_polygon(Art.tapered(horn, 4.0, 0.5), iron_dark)
	var eye_alpha := 1.0 if _state != S.STUNNED else 0.35
	if _state == S.CHARGE_WINDUP or _state == S.LEAP_WINDUP:
		Art.glow(self, head + Vector2(4, 0), 18.0, Color(glow, 0.7))
	draw_line(head + Vector2(0, 0), head + Vector2(8, 0), Color(glow.lightened(0.3), eye_alpha), 2.0)
	Art.glow(self, head + Vector2(4, 0), 10.0, Color(glow, 0.5 * eye_alpha))

	# Sersemleyince başının üstünde dönen kıvılcımlar
	if _state == S.STUNNED:
		for i in 3:
			var a := _t * 5.0 + i * TAU / 3.0
			draw_circle(head + Vector2(cos(a) * 9.0, -14 + sin(a) * 3.0), 1.4, Color(1, 0.9, 0.5))
