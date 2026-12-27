extends Enemy
## GÖLGE LORDU MORVATH (son boss). Bir durum makinesiyle çalışır: her an tek bir durumdadır (_state),
## durumun süresi (_timer) bitince sıradaki duruma geçer.
##   1. evre: ışınlanıp pençe atar, gölge topu fırlatır.
##   2. evre: yüksek dalga (çift zıplama ister) ve hızlı hücum eklenir.
##   3. evre: şimşek eklenir ve şövalyenin kılığına girer. Runa bir kez onu sersemletir.
## Bulunan her anı canını azaltır (memory_weakness): her anı ondan bir parça güç alır.
## Bütün ayarlar scenes/morvath.tscn açılınca Inspector'da görünür.

const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const ShockwaveScript := preload("res://scripts/enemies/shockwave.gd")
const LightningScript := preload("res://scripts/enemies/lightning.gd")

const BOSS_NAME := "Morvath, the Memory Eater"
const FLOOR_Y := 22 * 16.0
const GROUND_Y := FLOOR_Y - 28.0   ## Yerin biraz üstünde süzülür
const LEFT := 40.0
const RIGHT := 728.0
const SPEECH_COLOR := Color(1.0, 0.42, 0.48)

enum S { SLEEP, TALK, HOVER, VANISH, CLAW_READY, WAVE_READY, RUSH_READY, RUSH, CAST, REST, STUNNED, DYING }

@export var health := 124
@export var memory_weakness := 14      ## Health lost for each memory the player has found
@export var trigger_x := 610.0        ## Oyuncu bu noktanın soluna geçince konuşma başlar
@export var hover_speed := 145.0

@export_group("Pençe")
@export var claw_warning := 0.42
@export var claw_range := 54.0

@export_group("Gölge topu")
@export var orb_count := 3
@export var orb_speed := 200.0

@export_group("Dalga")
@export var wave_height := 72.0
@export var wave_speed := 197.5

@export_group("Hücum")
@export var rush_warning := 0.75
@export var rush_speed := 435.0

@export_group("Şimşek")
@export var lightning_count := 5
@export var lightning_gap := 52.0

@export_group("Dinlenme (vurma fırsatı)")
@export var rest_time := 0.75
@export var stun_time := 3.0

var _state := S.SLEEP
var _timer := 0.0
var _phase := 1
var _face := 1.0
var _side := 1.0               ## Oyuncunun hangi yanında duracağı
var _last_attack := ""
var _next_attack := ""         ## Doluysa sıradaki saldırı budur (her evre yeni saldırısıyla başlar)
var _rushes_left := 0
var _runa_helped := false
var _claw_fx := 0.0
var _player: Player

@onready var _figure: Figure = $Figure


func _ready() -> void:
	add_to_group("boss")
	max_hp = health - memory_weakness * Memories.count()
	gold_drop = 0
	knockback_strength = 0.0
	body_color = Color(0.2, 0.08, 0.28)
	eye_color = Color(1.0, 0.2, 0.28)
	super()
	collision_mask = 0  # uçar, platformlara takılmaz


# ------------------------------------------------------------------ Durum makinesi

func _physics_process(delta: float) -> void:
	_tick(delta)
	_claw_fx = maxf(_claw_fx - delta, 0.0)
	_figure.scale.x = _face
	_figure.pose = _pose()
	_figure.modulate = Color(5, 5, 5, _figure.modulate.a) if _flash > 0.0 else Color(1, 1, 1, _figure.modulate.a)
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null:
		return
	_timer -= delta

	match _state:
		S.SLEEP:
			if _player.global_position.x < trigger_x:
				_start_fight()
		S.HOVER:
			_look_at_player()
			_fly_to(Vector2(_player.global_position.x + _side * 78.0, GROUND_Y + sin(_t * 3.0) * 4.0), hover_speed, delta)
			if _timer <= 0.0:
				_choose_attack()
		S.VANISH:
			_figure.modulate.a = move_toward(_figure.modulate.a, 0.0, delta * 5.0)
			if _timer <= 0.0:
				_appear_near_player()
		S.CLAW_READY:
			if _timer <= 0.0:
				_claw()
		S.WAVE_READY:
			_fly_to(Vector2(position.x, GROUND_Y - 60.0), 160.0, delta)
			if _timer <= 0.0:
				_send_waves()
		S.RUSH_READY:
			var start_x := LEFT if _face > 0.0 else RIGHT
			_fly_to(Vector2(start_x, GROUND_Y), 900.0, delta)
			if _timer <= 0.0:
				_go(S.RUSH, 3.0)
				Sound.play("dash")
		S.RUSH:
			position.x += _face * rush_speed * delta
			if position.x <= LEFT or position.x >= RIGHT:
				_end_rush()
		S.CAST:
			if _timer <= 0.0:
				_go(S.REST, rest_time * 0.6)
		S.REST:
			_fly_to(Vector2(position.x, GROUND_Y), 200.0, delta)
			if _timer <= 0.0:
				_side = -_side
				_go(S.HOVER, 0.675 if _phase == 1 else 0.45)
		S.STUNNED:
			_fly_to(Vector2(position.x, GROUND_Y), 200.0, delta)
			if _timer <= 0.0:
				_go(S.HOVER, 0.5)


func _go(new_state: S, time: float) -> void:
	_state = new_state
	_timer = time


func _fly_to(target: Vector2, speed: float, delta: float) -> void:
	target.x = clampf(target.x, LEFT, RIGHT)
	position = position.move_toward(target, speed * delta)


func _look_at_player() -> void:
	_face = 1.0 if _player.global_position.x > global_position.x else -1.0


# ------------------------------------------------------------------ Dövüşün başlaması

func _start_fight() -> void:
	_go(S.TALK, 0.0)
	_look_at_player()
	get_tree().call_group("room", "lock_doors")
	if not Game.flags.has("morvath_met"):  # konuşma sadece ilk seferde
		Game.flags["morvath_met"] = true
		var world := get_tree().get_first_node_in_group("world")
		await world.say([
			["Morvath", "You again. She does not even know you."],
			["Runa", "Who is that man? Why does he look so sad?"],
			["Aren", "I came to take her home."],
			["Morvath", "Home? I ate that word this morning."],
		])
	get_tree().call_group("hud", "show_boss", BOSS_NAME, hp, max_hp, "He has Runa", [0.667, 0.333])
	get_tree().call_group("world", "shake", 5.0, 0.6)
	Sound.music("final")
	Sound.play("roar")
	_go(S.HOVER, 0.9)


# ------------------------------------------------------------------ Saldırılar

func _choose_attack() -> void:
	var attacks := ["claw", "orbs"]
	if _phase >= 2:
		attacks.append("wave")
		attacks.append("rush")
	if _phase >= 3:
		attacks.append("lightning")
	attacks.erase(_last_attack)  # aynı saldırıyı üst üste yapmasın
	_last_attack = attacks.pick_random()
	if _next_attack != "":
		_last_attack = _next_attack
		_next_attack = ""

	match _last_attack:
		"claw":
			collision_layer = 0  # kaybolurken vurulamaz ve çarpmaz
			Sound.play("vanish")
			_go(S.VANISH, 0.4)
		"orbs":
			_throw_orbs()
			_go(S.CAST, 0.6)
		"wave":
			_go(S.WAVE_READY, 0.75)
		"rush":
			_rushes_left = 2 if _phase == 3 else 1
			_face = 1.0 if _player.global_position.x > (LEFT + RIGHT) * 0.5 else -1.0  # oyuncudan uzak duvardan başla
			_go(S.RUSH_READY, rush_warning)
		"lightning":
			_call_lightning()
			_go(S.CAST, 1.2)


## Oyuncunun yanında belirir ve pençesini kaldırır.
func _appear_near_player() -> void:
	var side := 1.0 if _player.global_position.x < (LEFT + RIGHT) * 0.5 else -1.0  # boş tarafta belir
	position = Vector2(_player.global_position.x + side * 44.0, minf(_player.global_position.y - 17.0, GROUND_Y))
	_figure.modulate.a = 1.0
	collision_layer = LAYER_ENEMY
	_look_at_player()
	_go(S.CLAW_READY, claw_warning)


func _claw() -> void:
	_claw_fx = 0.2
	Sound.play("slash")
	var to_player := _player.global_position - global_position
	var in_front := signf(to_player.x) == _face
	if in_front and absf(to_player.x) < claw_range and absf(to_player.y) < 38.0:
		_player.take_damage(1, global_position)
	_go(S.REST, rest_time)


func _throw_orbs() -> void:
	Sound.play("cast")
	var count := orb_count + _phase - 1
	var aim := (_player.global_position - global_position).angle()
	for i in count:
		var orb := ProjectileScript.new()
		orb.position = position + Vector2(_face * 12.0, -8.0)
		orb.velocity = Vector2.from_angle(aim + (i - (count - 1) * 0.5) * 0.28) * orb_speed
		orb.tint = eye_color
		get_parent().add_child(orb)


func _send_waves() -> void:
	get_tree().call_group("world", "shake", 6.0, 0.4)
	Sound.play("slam")
	for dir: float in [-1.0, 1.0]:
		var wave := ShockwaveScript.new()
		wave.position = Vector2(position.x + dir * 16.0, FLOOR_Y)
		wave.direction = dir
		wave.speed = wave_speed
		wave.height = wave_height
		get_parent().add_child(wave)
	_go(S.REST, rest_time)


func _end_rush() -> void:
	position.x = clampf(position.x, LEFT, RIGHT)
	get_tree().call_group("world", "shake", 4.0, 0.25)
	_rushes_left -= 1
	_face = -_face
	if _rushes_left > 0:
		_go(S.RUSH_READY, 0.5)
	else:
		_go(S.REST, rest_time)


func _call_lightning() -> void:
	Sound.play("cast")
	for i in lightning_count:
		var bolt := LightningScript.new()
		var x := _player.global_position.x + (i - (lightning_count - 1) * 0.5) * lightning_gap
		bolt.position = Vector2(clampf(x, 24.0, 744.0), FLOOR_Y)
		get_parent().add_child(bolt)


# ------------------------------------------------------------------ Hasar, evreler, ölüm

func take_hit(damage: int, dir: Vector2) -> void:
	if _state == S.SLEEP or _state == S.TALK or _state == S.DYING:
		return
	super(damage, dir)
	get_tree().call_group("hud", "update_boss", hp, max_hp)
	if hp <= 0:
		return
	if _phase == 1 and hp <= max_hp * 2 / 3:
		_phase = 2
		_next_attack = "wave"
		_say("Why fight for someone who has forgotten you?")
	elif _phase == 2 and hp <= max_hp / 3:
		_phase = 3
		_next_attack = "lightning"
		_show_true_face()
		_runa_helps()


## Phase 3: he takes the shape of the hero, to fool Runa.
func _show_true_face() -> void:
	var shadow := Figure.new()
	shadow.kind = Figure.Kind.SHADOW
	shadow.position = _figure.position
	_figure.queue_free()
	_figure = shadow
	add_child(shadow)
	get_parent().add_child(_death_burst())
	get_tree().call_group("hud", "show_boss", "Morvath", hp, max_hp, "He wears your face", [0.667, 0.333])
	_say("Then I will be you. She will love me instead!")


## Which animation fits the state: [robe, shadow hero]
func _pose() -> String:
	var poses: Array = {
		S.CLAW_READY: ["windup", "idle"], S.WAVE_READY: ["cast", "kneel"], S.RUSH_READY: ["windup", "kneel"],
		S.RUSH: ["run", "dash"], S.CAST: ["cast", "attack_2"], S.STUNNED: ["idle", "hurt"], S.DYING: ["death", "kneel"],
	}.get(_state, ["idle", "idle"])
	if _claw_fx > 0.0 or (_state == S.REST and _last_attack == "claw"):
		poses = ["claw", "attack_1"]
	return poses[1 if _phase == 3 else 0]


func _say(text: String) -> void:
	Art.speech(self, Vector2(0, -56), text, SPEECH_COLOR)
	Sound.play("roar")
	get_tree().call_group("world", "shake", 5.0, 0.5)


## 3. evre başlarken Runa ışığıyla Morvath'ı bir kez sersemletir.
func _runa_helps() -> void:
	if _runa_helped:
		return
	_runa_helped = true
	get_tree().call_group("cage", "shine", global_position)
	get_tree().call_group("world", "shake", 5.0, 0.5)
	Sound.play("heal")
	_figure.modulate.a = 1.0
	_go(S.STUNNED, stun_time)


func _die() -> void:
	_alive = false
	_go(S.DYING, 0.0)
	collision_layer = 0
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.safe = true  # final sahnesinde hasar almasın
	get_tree().call_group("projectile", "pop")
	get_tree().call_group("world", "shake", 7.0, 1.6)
	Sound.play("roar")
	Art.speech(self, Vector2(0, -56), "But... they were so warm...", SPEECH_COLOR, 1.4)
	var t := create_tween()
	for i in 6:
		t.tween_callback(func() -> void: _flash = 0.12)
		t.tween_interval(0.25)
	t.tween_property(_figure, "modulate:a", 0.0, 0.8)
	t.tween_callback(_finish_death)


func _finish_death() -> void:
	get_parent().add_child(_death_burst())
	get_tree().call_group("world", "morvath_defeated")
	queue_free()


# ------------------------------------------------------------------ Çizim (gövdeyi Figure çizer, burada sadece uyarılar var)

func _draw() -> void:
	match _state:
		S.CLAW_READY:
			Art.glow(self, Vector2(_face * 18.0, -6.0), 22.0, Color(1.0, 0.3, 0.35, 0.8))
		S.WAVE_READY:
			Art.glow(self, Vector2(0, 16), 40.0, Color(0.75, 0.35, 1.0, 0.8))
		S.RUSH_READY:
			draw_line(Vector2.ZERO, Vector2(_face * 700.0, 0), Color(1.0, 0.25, 0.3, 0.35), 3.0)
		S.STUNNED:
			for i in 4:
				var a := _t * 5.0 + i * TAU / 4.0
				draw_circle(Vector2(cos(a) * 14.0, -32.0 + sin(a) * 4.0), 1.8, Color(1, 0.9, 0.5))
	if _claw_fx > 0.0:
		for i in 3:
			var y := -14.0 + i * 11.0
			draw_line(Vector2(_face * 8.0, y - 6.0), Vector2(_face * claw_range, y + 6.0), Color(1.0, 0.4, 0.5, _claw_fx * 5.0), 2.5)


## It flies: nothing to run into.
func is_solid() -> bool:
	return false
