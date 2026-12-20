extends Enemy
## KRİSTAL KUZGUN (2. boss, uçar). Saldırılar:
##   Pike:    salonun bir yanından öbür yanına yeri sıyırarak süzülür (üstünden zıpla ya da atıl).
##   Tüy:     oyuncuya yelpaze şeklinde buz tüyleri atar.
##   Gaga:    oyuncunun tepesine çıkıp dikine iner, gagası yere saplanır (en iyi vurma fırsatı).
##   Dikit:   (2. evre) zeminden sırayla buz dikitleri çıkar.
## Yenilince Kuzgun Kanadı'nı (çift zıplama) verir.

const ShockwaveScript := preload("res://scripts/enemies/shockwave.gd")
const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const PillarScript := preload("res://scripts/enemies/ice_pillar.gd")

const BOSS_ID := "raven"
const BOSS_NAME := "KRİSTAL KUZGUN"
const TRIGGER_X := 9 * 16.0
const FLOOR_Y := 22 * 16.0
const LEFT := 60.0
const RIGHT := 668.0
const HOVER_Y := 232.0

enum S { SLEEP, ROAR, HOVER, DIVE_WINDUP, DIVE, FEATHER, SLAM_FOLLOW, SLAM, STUCK, RISE, PILLARS, DYING }

var _state := S.SLEEP
var _timer := 0.0
var _face := -1.0
var _phase := 1
var _last_attack := ""
var _pillars_next := false
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _dive_time := 1.2
var _side := 1.0


func _init() -> void:
	max_hp = 48
	contact_damage = 1
	gold_drop = 0  # ödül ölüm sahnesinde
	knockback_strength = 0.0
	body_color = Color(0.13, 0.16, 0.3)
	eye_color = Color(0.45, 0.92, 1.0)


func _ready() -> void:
	super()
	collision_mask = 0  # uçar: platformlara takılmaz
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(30, 24)
	cs.shape = shape
	add_child(cs)


# ------------------------------------------------------------------ Durum makinesi

func _physics_process(delta: float) -> void:
	_tick(delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	_timer -= delta
	var fast := 1.25 if _phase == 2 else 1.0

	match _state:
		S.SLEEP:
			if player.global_position.x > TRIGGER_X:
				_start_fight()
		S.ROAR:
			_fly_to(Vector2(position.x, HOVER_Y - 30.0), 90.0, delta)
			if _timer <= 0.0:
				_go(S.HOVER, 0.5)
		S.HOVER:
			_face_to(player.global_position.x)
			_fly_to(Vector2(player.global_position.x + _side * 62.0, HOVER_Y + sin(_t * 3.0) * 8.0), 150.0 * fast, delta)
			if _timer <= 0.0:
				_choose_attack(player)
		S.DIVE_WINDUP:
			_fly_to(_from, 330.0, delta)
			_face_to(_to.x)
			if _timer <= 0.0 and position.distance_to(_from) < 12.0:
				_dive_time = 1.2 / fast
				_go(S.DIVE, _dive_time)
		S.DIVE:
			var k := clampf(1.0 - _timer / _dive_time, 0.0, 1.0)
			var mid := Vector2((_from.x + _to.x) * 0.5, (FLOOR_Y - 20.0) * 2.0 - _from.y)
			position = _from.lerp(mid, k).lerp(mid.lerp(_to, k), k)
			if _timer <= 0.0:
				_side = -signf(_to.x - _from.x)
				_go(S.HOVER, 0.8 / fast)
		S.FEATHER:
			_face_to(player.global_position.x)
			if _timer <= 0.0:
				_throw_feathers(player)
				_go(S.HOVER, 1.0 / fast)
		S.SLAM_FOLLOW:
			_fly_to(Vector2(player.global_position.x, 130.0), 340.0, delta)
			if _timer <= 0.0:
				_go(S.SLAM, 2.0)
		S.SLAM:
			# İnmeden önce kısa bir duraksama: kaçma payı
			if _timer < 1.75:
				position.y += 560.0 * delta
			if position.y >= FLOOR_Y - 14.0:
				position.y = FLOOR_Y - 14.0
				_slam()
		S.STUCK:
			if _timer <= 0.0:
				_go(S.RISE, 1.2)
		S.RISE:
			_fly_to(Vector2(position.x, HOVER_Y), 170.0, delta)
			if position.y <= HOVER_Y + 4.0 or _timer <= 0.0:
				_side = -_side
				_go(S.HOVER, 0.5 / fast)
		S.PILLARS:
			_fly_to(Vector2(position.x, HOVER_Y - 20.0), 120.0, delta)
			if _timer <= 0.0:
				_go(S.HOVER, 0.4)
		S.DYING:
			position.y = minf(position.y + 60.0 * delta, FLOOR_Y - 14.0)


func _go(state: S, time: float) -> void:
	_state = state
	_timer = time


func _fly_to(target: Vector2, speed: float, delta: float) -> void:
	target.x = clampf(target.x, LEFT, RIGHT)
	var gap := target - position
	position += gap.limit_length(minf(speed, gap.length() * 6.0) * delta)


func _face_to(x: float) -> void:
	if absf(x - position.x) > 4.0:
		_face = signf(x - position.x)


func _choose_attack(player: Node2D) -> void:
	var options := ["dive", "feather", "slam"]
	if _phase == 2:
		options.append("pillars")
	options.erase(_last_attack)
	var pick: String = options[randi() % options.size()]
	if _pillars_next:
		_pillars_next = false
		pick = "pillars"
	_last_attack = pick
	match pick:
		"dive":
			var from_left := position.x < player.global_position.x
			_from = Vector2(LEFT if from_left else RIGHT, 190.0)
			_to = Vector2(RIGHT if from_left else LEFT, 190.0)
			# Uzak köşeye gitmek yerine oyuncunun bir yanından başla
			_from.x = clampf(player.global_position.x + (-190.0 if from_left else 190.0), LEFT, RIGHT)
			_to.x = clampf(player.global_position.x + (190.0 if from_left else -190.0), LEFT, RIGHT)
			_go(S.DIVE_WINDUP, 0.6)
		"feather":
			_go(S.FEATHER, 0.55)
		"slam":
			_go(S.SLAM_FOLLOW, 0.8)
		"pillars":
			_raise_pillars(player)
			_go(S.PILLARS, 1.4)


func _start_fight() -> void:
	Sound.music("boss")
	Sound.play("roar")
	_go(S.ROAR, 1.6)
	_shake(4.0, 0.8)
	get_tree().call_group("room", "lock_doors")
	get_tree().call_group("hud", "show_boss", BOSS_NAME, hp, max_hp)


func _throw_feathers(player: Node2D) -> void:
	var count := 5 if _phase == 2 else 3
	var aim := (player.global_position - position).angle()
	for i in count:
		var p: Area2D = ProjectileScript.new()
		p.position = position + Vector2(_face * 8.0, 4.0)
		p.velocity = Vector2.from_angle(aim + (i - (count - 1) * 0.5) * 0.24) * 195.0
		p.tint = eye_color
		get_parent().add_child(p)


func _slam() -> void:
	Sound.play("slam")
	_shake(6.0, 0.4)
	for dir: float in [-1.0, 1.0]:
		var wave: Node2D = ShockwaveScript.new()
		wave.position = Vector2(position.x + dir * 18.0, FLOOR_Y)
		wave.direction = dir
		wave.speed = 185.0 * (1.2 if _phase == 2 else 1.0)
		wave.modulate = Color(0.7, 1.4, 1.5)
		get_parent().add_child(wave)
	_go(S.STUCK, 1.5 if _phase == 1 else 1.2)


func _raise_pillars(player: Node2D) -> void:
	for i in 5:
		var pillar: Node2D = PillarScript.new()
		pillar.position = Vector2(clampf(player.global_position.x + (i - 2) * 46.0, 24.0, 744.0), FLOOR_Y)
		pillar.delay = absi(i - 2) * 0.16
		get_parent().add_child(pillar)


func take_hit(damage: int, dir: Vector2) -> void:
	if _state == S.SLEEP or _state == S.DYING:
		return
	super(damage, dir)
	get_tree().call_group("hud", "update_boss", hp, max_hp)
	if _phase == 1 and hp <= max_hp / 2 and hp > 0:
		_phase = 2
		_pillars_next = true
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
	for i in 80:
		var coin: RigidBody2D = GoldCoinScript.new()
		coin.position = position + Vector2(randf_range(-8, 8), -10)
		coin.linear_velocity = Vector2(randf_range(-170, 170), randf_range(-340, -160))
		parent.call_deferred("add_child", coin)
	parent.call_deferred("add_child", _death_burst())
	Game.bosses[BOSS_ID] = true
	Game.abilities["double_jump"] = true
	get_tree().call_group("hud", "hide_boss")
	get_tree().call_group("world", "play_room_music")
	get_tree().call_group("hud", "show_lines", [
		"Yeni yetenek: KUZGUN KANADI  —  havadayken %s ile bir kez daha zıpla" % InputSetup.prompt("jump"),
		"Artık hazırsın. Lenny'ye geri dön."])
	get_tree().call_group("room", "unlock_doors")
	queue_free()


# ------------------------------------------------------------------ Çizim

func _draw() -> void:
	var tilt := 0.0
	var flap := sin(_t * 7.0)
	match _state:
		S.DIVE:
			var k := 1.0 - _timer / _dive_time
			tilt = lerpf(0.9, -0.9, k)
			flap = -0.55
		S.DIVE_WINDUP: flap = 0.9
		S.SLAM: tilt = 1.45; flap = 1.15
		S.SLAM_FOLLOW: flap = sin(_t * 18.0)
		S.STUCK: tilt = 1.3 + sin(_t * 30.0) * 0.04; flap = -0.2 + sin(_t * 22.0) * 0.25
		S.FEATHER: flap = 1.1
		S.SLEEP: flap = -0.9
		S.DYING: tilt = 0.7; flap = -0.7
	draw_set_transform(Vector2.ZERO, tilt * _face, Vector2(_face, 1))
	var body := _color(body_color)
	var dark := _color(body_color.darkened(0.45))
	var light := _color(body_color.lightened(0.2))
	var ice := _color(Color(0.55, 0.86, 1.0))
	Art.glow(self, Vector2.ZERO, 46.0, Color(eye_color, 0.16))

	# Uzak kanat, kuyruk, gövde, yakın kanat
	_wing(Vector2(2, -5), flap * 0.85, dark, ice.darkened(0.35))
	for i in 4:
		var a := PI + 0.35 - i * 0.2
		var tip := Vector2(-10, 2) + Vector2.from_angle(a) * (22.0 - absf(i - 1.5) * 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -2), tip, Vector2(-8, 5)]), dark if i % 2 == 0 else body)
	draw_colored_polygon(Art.ellipse(Vector2(0, 0), Vector2(15, 9.5), 26), body)
	draw_colored_polygon(Art.ellipse(Vector2(5, 3), Vector2(8, 5), 18), light)
	# Göğsündeki kristal
	Art.glow(self, Vector2(7, 3), 13.0, Color(eye_color, 0.7))
	draw_colored_polygon(PackedVector2Array([Vector2(7, -2), Vector2(10, 3), Vector2(7, 9), Vector2(4, 3)]), _color(eye_color.lightened(0.3)))
	# Pençeler
	for px: float in [-2.0, 4.0]:
		draw_line(Vector2(px, 8), Vector2(px + 1, 14), dark, 1.6)
		draw_line(Vector2(px + 1, 14), Vector2(px + 4, 15), ice, 1.2)
	# Baş, kristal taç, gaga, göz
	var head := Vector2(15, -8)
	draw_colored_polygon(Art.ellipse(head, Vector2(8, 7), 20), body)
	for i in 3:
		var b := head + Vector2(-5 + i * 3.0, -5)
		draw_colored_polygon(PackedVector2Array([b + Vector2(-1.6, 1), b + Vector2(-4.0 + i, -9.0 + absf(i - 1) * 2.0), b + Vector2(1.6, 1)]), ice)
	draw_colored_polygon(PackedVector2Array([head + Vector2(6, -3.5), head + Vector2(20, 2.5), head + Vector2(6, 4)]), _color(Color(0.75, 0.9, 1.0)))
	draw_line(head + Vector2(6, 1), head + Vector2(17, 2.2), dark, 1.0)
	Art.glow(self, head + Vector2(2.5, -1), 9.0, Color(eye_color, 0.8))
	draw_circle(head + Vector2(2.5, -1), 1.8, _color(eye_color.lightened(0.4)))
	_wing(Vector2(-2, -5), flap, body, ice)


## Uçları buz tüylü kanat. flap: -1 (aşağıda) .. 1 (yukarıda)
func _wing(root: Vector2, flap: float, color: Color, tip_color: Color) -> void:
	var up := -flap * 0.95
	for i in 6:
		var a := PI + 0.15 - i * 0.16 * (1.0 if flap > 0.0 else 0.8) - up * 0.95
		var length := 40.0 - i * 4.0
		var out := Vector2.from_angle(a)
		var side := Vector2(-out.y, out.x) * 4.2
		var start := root + Vector2(4.0 - i * 1.6, 0)
		var tip := start + out * length
		draw_colored_polygon(PackedVector2Array([start - side, tip, start + side]), color)
		draw_colored_polygon(PackedVector2Array([start.lerp(tip, 0.68) - side * 0.32, tip, start.lerp(tip, 0.68) + side * 0.32]), tip_color)
