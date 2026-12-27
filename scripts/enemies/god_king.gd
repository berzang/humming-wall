extends Enemy
## MORVATH, THE GOD-KING (last boss). Three phases, one third of the health bar each:
##   1. The King: a duel with the sword. A perfect block makes him stagger.
##   2. The Storm: he floats, crystals break out of the floor and blades fall. When he is tired he comes down.
##   3. The Broken God: fast and red. Runa swings the great lamp: whoever lures him into the light can strike freely.
## Between the phases there is a short scene (world.gd: scene_begin, scene_look, scene_end).
##
## How it works: every attack is a list of steps, [what to do, seconds until the next step]. _next_step() takes them
## one after the other; when the list is empty, _choose_attack() makes a new one. A scene is such a list, too.

const PillarScript := preload("res://scripts/enemies/king_pillar.gd")
const BladeScript := preload("res://scripts/enemies/king_blade.gd")
const ShardScript := preload("res://scripts/enemies/king_shard.gd")

const FLOOR_Y := 22 * 16.0
const GROUND_Y := FLOOR_Y - 28.0     ## Height of this node when he stands on the floor
const AIR_Y := GROUND_Y - 92.0       ## ... and when he floats
const MIDDLE := 384.0
const LEFT := 60.0
const RIGHT := 708.0
const FEET := 27.0                   ## His feet, seen from this node
const VOICE := Color(0.62, 0.86, 1.0)
const VOICE_RED := Color(1.0, 0.45, 0.42)
const TITLES := ["", "The King", "The Storm", "The Broken God"]

enum S { SLEEP, FIGHT, STAGGER, SCENE, DYING }

@export var health := 220
@export var freed_weakness := 8      ## Health lost for everyone who was brought home
@export var trigger_x := 560.0       ## He wakes when the player comes closer than this

@export_group("Sword")
@export var windup_time := 0.6
@export var sword_reach := 92.0
@export var rest_time := 1.0         ## After an attack: the chance to strike back
@export var stagger_time := 2.0

@export_group("Movement")
@export var walk_speed := 125.0
@export var wheel_speed := 370.0

@export_group("Crystals")
@export var pillar_warning := 0.85
@export var blade_warning := 0.95
@export var shard_speed := 210.0

var _state := S.SLEEP
var _phase := 1
var _steps: Array = []               ## What comes next: [Callable, seconds]
var _timer := 0.0
var _face := -1.0
var _target := Vector2.INF           ## He glides to this place (INF: he stays)
var _speed := 0.0
var _wheel := false                  ## He races over the floor as a wheel of blades
var _strike_left := 0.0              ## The sword is dangerous now
var _struck := false
var _last := ""
var _patience := 0                   ## Hits he has taken without an answer
var _since_rest := 0                 ## Attacks since he last came down (phase 2)
var _hand_glow := 0.0
var _player: Player
var _figure: Figure
var _heart: PointLight2D
var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group("boss")
	max_hp = health - freed_weakness * People.freed()
	gold_drop = 0
	knockback_strength = 0.0
	body_color = Color(0.9, 0.88, 0.94)
	eye_color = Color(0.45, 0.8, 1.0)
	super()
	collision_mask = 0
	position = Vector2(MIDDLE, GROUND_Y)
	_figure = Figure.new()
	_figure.kind = Figure.Kind.KING
	_figure.position = Vector2(0, FEET - 29.0)  # he sits on his throne, above the steps
	_figure.pose = "sleep"
	add_child(_figure)
	_heart = Art.make_light(eye_color, 110.0, 0.8)
	add_child(_heart)
	_shape = CollisionShape2D.new()
	add_child(_shape)
	_set_body(false)


## Standing he can be hit from the hem to the head. As a wheel he is low: jump over him.
func _set_body(low: bool) -> void:
	_wheel = low
	var box := RectangleShape2D.new()
	box.size = Vector2(38, 34) if low else Vector2(28, 80)
	_shape.set_deferred("shape", box)
	_shape.set_deferred("position", Vector2(0, 9) if low else Vector2(0, -13))
	_heart.position = Vector2(0, 8) if low else Vector2(0, -36)


# ------------------------------------------------------------------ Every frame

func _physics_process(delta: float) -> void:
	_tick(delta)
	_hand_glow = maxf(_hand_glow - delta, 0.0)
	_figure.scale.x = _face
	var white := 2.4 if _flash > 0.0 else 1.0
	_figure.modulate = Color(white, white, white, _figure.modulate.a)
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null or _state == S.DYING:
		return
	if _state == S.SLEEP:
		if _player.global_position.x < trigger_x:
			_wake_up()
		return
	if _target != Vector2.INF:
		position = position.move_toward(_target, _speed * delta)
	if _strike_left > 0.0:
		_strike_left -= delta
		_try_to_hit()
	if _phase == 3 and _state == S.FIGHT and not _wheel and collision_layer != 0 and _in_the_light():
		_stagger(2.0)
	_timer -= delta
	if _timer <= 0.0:
		_next_step()


func _next_step() -> void:
	if _steps.is_empty():
		_state = S.FIGHT
		contact_damage = 1
		_choose_attack()
	var step: Array = _steps.pop_front()
	_timer = step[1]
	(step[0] as Callable).call()


func _pose(anim: String) -> void:
	var prefix := "rage_" if _phase == 3 else ""
	_figure.pose = ""
	_figure.play_again(prefix + anim)
	_figure.pose = prefix + anim


func _look_at_player() -> void:
	_face = 1.0 if _player.global_position.x > global_position.x else -1.0


func _glide(to: Vector2, speed: float) -> void:
	_target = Vector2(clampf(to.x, LEFT, RIGHT), to.y)
	_speed = speed


## On which side of the player does he stand? He never walks through him.
func _side() -> float:
	return 1.0 if position.x > _player.global_position.x else -1.0


## Easy: more time to see what is coming.
func _warn(seconds: float) -> float:
	return seconds * (1.3 if Game.easy() else 1.0)


func _nothing() -> void:
	pass


# ------------------------------------------------------------------ Choosing

func _choose_attack() -> void:
	_patience = 0
	var attacks: Array = [["sweep", "double", "shards", "behind"], ["columns", "rain", "shards"], ["wheels", "chase", "ring", "triple"]][_phase - 1]
	if _phase == 2 and _since_rest >= 2:  # tired: he comes down
		_since_rest = 0
		_steps = _come_down()
		return
	_since_rest += 1
	var options: Array = attacks.filter(func(a: String) -> bool: return a != _last)
	_last = options.pick_random()
	match _last:
		"sweep": _steps = _walk(0.7) + _stroke(windup_time, 60.0) + _rest(rest_time)
		"double": _steps = _walk(0.5) + _stroke(windup_time, 90.0) + _stroke(0.42, 150.0) + _rest(rest_time + 0.15)
		"behind": _steps = _appear_behind() + _stroke(windup_time, 40.0) + _rest(rest_time)
		"shards": _steps = _throw_shards(3 if _phase == 1 else 5) + _rest(0.6)
		"columns": _steps = _columns()
		"rain": _steps = _rain()
		"wheels": _steps = _race([0.85, 0.5, 0.5]) + _rest(rest_time)
		"chase": _steps = _chase() + _rest(rest_time * 0.8)
		"ring": _steps = _ring() + _rest(rest_time * 0.8)
		"triple": _steps = _appear_behind() + _stroke(0.5, 70.0) + _stroke(0.36, 130.0) + _stroke(0.36, 170.0) + _rest(rest_time + 0.2)


func _rest(seconds: float) -> Array:
	return [[func() -> void:
		_pose("idle")
		_look_at_player()
		_target = Vector2.INF, seconds]]


# ------------------------------------------------------------------ Phase 1: the sword

## He comes to the tip of his sword, and no closer.
func _walk(seconds: float) -> Array:
	return [[func() -> void:
		_pose("idle")
		_look_at_player()
		_glide(Vector2(_player.global_position.x + _side() * 70.0, GROUND_Y), walk_speed * (1.0 if _phase == 1 else 1.4)), seconds]]


func _stroke(windup: float, step_length: float) -> Array:
	return [[func() -> void:
		_look_at_player()
		_target = Vector2.INF
		_pose("windup")
		_hand_glow = _warn(windup)
		Sound.play("guard"), _warn(windup)],
	[func() -> void:
		_pose("claw")
		Sound.play("slash")
		_strike_left = 0.16
		_struck = false
		_glide(position + Vector2(_face * step_length, 0), step_length / 0.16), 0.3]]


## The hit comes from his side, so that a raised sword can hold it.
func _try_to_hit() -> void:
	var d := _player.global_position - global_position
	if _struck or signf(d.x) != _face or absf(d.x) > sword_reach or absf(d.y) > 60.0:
		return
	_struck = true
	_player.take_damage(1, Vector2(global_position.x, _player.global_position.y))


## A perfect block (player.gd): his sword flies back, and he stands open.
func stun(_seconds: float, _dir: float) -> void:
	if _state == S.FIGHT and _strike_left > 0.0:
		_stagger(stagger_time)


func _stagger(seconds: float) -> void:
	_state = S.STAGGER
	contact_damage = 0  # who reaches him now is not punished for it
	_strike_left = 0.0
	_target = Vector2(position.x, GROUND_Y)
	_speed = 320.0
	_figure.modulate.a = 1.0
	collision_layer = LAYER_ENEMY
	_set_body(false)
	_pose("hurt")
	Sound.play("parry")
	get_tree().call_group("world", "shake", 4.0, 0.3)
	_steps.clear()
	_timer = seconds


func _appear_behind() -> Array:
	return [[func() -> void:
		collision_layer = 0
		_target = Vector2.INF
		Sound.play("vanish")
		create_tween().tween_property(_figure, "modulate:a", 0.0, 0.25), 0.4],
	[func() -> void:
		var side := -_side()
		if absf(_player.global_position.x + side * 72.0 - MIDDLE) > RIGHT - MIDDLE:
			side = -side  # no room behind him
		position = Vector2(_player.global_position.x + side * 72.0, GROUND_Y)
		_look_at_player()
		_pose("windup")
		_figure.modulate.a = 1.0
		collision_layer = LAYER_ENEMY, 0.05]]


## Crystals hang over his head and fly one after the other. The sword breaks them, a block holds them.
func _throw_shards(count: int) -> Array:
	var steps := [[func() -> void:
		_look_at_player()
		_target = Vector2.INF if _phase == 1 else _target
		_pose("cast")
		Sound.play("cast")
		for i in count:
			var shard: Area2D = ShardScript.new()
			shard.king = self
			shard.place = Vector2((i - (count - 1) * 0.5) * 24.0, -92.0 + absf(i - (count - 1) * 0.5) * 7.0)
			shard.delay = _warn(0.75) + i * 0.38
			shard.speed = shard_speed
			shard.position = position + shard.place
			get_parent().add_child(shard), _warn(0.75) + count * 0.38]]
	return steps


# ------------------------------------------------------------------ Phase 2: the storm

## Every second place of the floor breaks open, then the places between them.
func _columns() -> Array:
	var steps := []
	var first := randi() % 2
	for wave in 3:
		steps.append([func() -> void:
			_pose("cast")
			_drift()
			Sound.play("cast")
			for i in 9:
				if i % 2 == (first + wave) % 2:
					_pillar(56.0 + i * 82.0, _warn(pillar_warning)), _warn(pillar_warning) + 0.35])
	return steps + [[_drift, 0.4]]


## Blades fall everywhere, but not in one gap. The second time the gap is somewhere else.
func _rain() -> Array:
	var gap := clampi(int(_player.global_position.x / 64.0) + [-3, -2, 2, 3].pick_random(), 1, 9)
	var next := clampi(gap + (3 if gap < 5 else -3), 1, 9)
	var steps := []
	for free: int in [gap, next]:
		steps.append([func() -> void:
			_pose("cast")
			_drift()
			Sound.play("cast")
			for i in 12:
				if absi(i - free) > 0:
					var blade: Area2D = BladeScript.new()
					blade.warn = _warn(blade_warning)
					blade.position = Vector2(32.0 + i * 64.0, FLOOR_Y)
					get_parent().add_child(blade), _warn(blade_warning) + 0.55])
	return steps


## He floats slowly to and fro, high over the floor: arrows reach him, or a jump from the wooden ledges.
func _drift() -> void:
	var x := clampf(position.x + [-130.0, 130.0].pick_random(), 190.0, 578.0)
	_glide(Vector2(x, AIR_Y), 85.0)
	_look_at_player()


## Tired: he races over the floor once more, then he stands there and has to breathe.
func _come_down() -> Array:
	return _race([0.9]) + [[func() -> void:
		_pose("hurt")
		_look_at_player()
		_target = Vector2.INF, 3.0],
	[func() -> void:
		_pose("cast")
		_glide(Vector2(MIDDLE, AIR_Y), 260.0)
		Sound.play("dash"), 0.7]]


func _pillar(x: float, warning: float) -> void:
	var pillar: Area2D = PillarScript.new()
	pillar.warn = warning
	pillar.red = _phase == 3
	pillar.position = Vector2(clampf(x, 30.0, 738.0), FLOOR_Y)
	get_parent().add_child(pillar)


# ------------------------------------------------------------------ The wheel (phases 2 and 3)

## From wall to wall, once for each warning time.
func _race(warnings: Array) -> Array:
	var steps := []
	for i in warnings.size():
		steps.append([func() -> void:
			if i == 0:
				_face = 1.0 if _player.global_position.x > MIDDLE else -1.0  # he starts at the far wall
			else:
				_face = 1.0 if position.x < MIDDLE else -1.0
			_strike_left = 0.0
			_set_body(true)
			_pose("run")
			Sound.play("vanish")
			_glide(Vector2(LEFT if _face > 0.0 else RIGHT, GROUND_Y), 1100.0), _warn(warnings[i])])
		steps.append([func() -> void:
			Sound.play("dash")
			_glide(Vector2(RIGHT if _face > 0.0 else LEFT, GROUND_Y), wheel_speed * (1.0 if _phase == 2 else 1.12)),
				(RIGHT - LEFT) / (wheel_speed * (1.0 if _phase == 2 else 1.12))])
	steps.append([func() -> void:
		_set_body(false)
		_pose("idle")
		_look_at_player()
		get_tree().call_group("world", "shake", 4.0, 0.25), 0.1])
	return steps


# ------------------------------------------------------------------ Phase 3: the broken god

## Crystals break out under the player again and again: keep running.
func _chase() -> Array:
	var steps := [[func() -> void:
		_pose("cast")
		_glide(Vector2(position.x, AIR_Y + 10.0), 260.0), 0.35]]
	for i in 6:
		steps.append([func() -> void:
			if i == 0:
				_glide(Vector2(MIDDLE + _side() * -60.0, AIR_Y + 10.0), 90.0)
			_look_at_player()
			Sound.play("cast")
			_pillar(_player.global_position.x + _player.velocity.x * 0.12, _warn(0.62)), 0.4])
	return steps + [[_land, 0.5]]


func _land() -> void:
	_pose("idle")
	_look_at_player()
	_glide(Vector2(position.x, GROUND_Y), 330.0)


## Two rings of light with gaps. The second one is turned a little.
func _ring() -> Array:
	var steps := [[func() -> void:
		_pose("cast")
		_glide(Vector2(clampf(position.x, 160.0, 608.0), GROUND_Y - 62.0), 190.0)
		Sound.play("cast"), _warn(0.7)]]
	for wave in 2:
		steps.append([func() -> void:
			Sound.play("cast")
			for i in 12:
				if i % 4 == 3:
					continue
				var orb: Area2D = load("res://scripts/enemies/projectile.gd").new()
				orb.position = position + Vector2(0, -30)
				orb.velocity = Vector2.from_angle(i * TAU / 12.0 + wave * TAU / 24.0) * 150.0
				orb.tint = eye_color
				get_parent().add_child(orb), 0.75])
	return steps + [[_land, 0.35]]


## The light of the great lamp (cage.gd).
func _in_the_light() -> bool:
	var lamp := get_tree().get_first_node_in_group("cage")
	return lamp != null and lamp.lights(global_position.x)


# ------------------------------------------------------------------ Being hit

func take_hit(damage: int, dir: Vector2) -> void:
	if _state in [S.SLEEP, S.SCENE, S.DYING] or _wheel:
		return
	if _state == S.STAGGER:
		damage += 1
	var mark := ceili(max_hp * (3 - _phase) / 3.0)  # the bar stops at every third: no phase can be skipped
	damage = mini(damage, maxi(hp - mark, 0) if _phase < 3 else damage)
	super(maxi(damage, 0), dir)
	get_tree().call_group("hud", "update_boss", hp, max_hp)
	if hp > 0 and _phase < 3 and hp <= mark:
		_start_scene(_scene_storm() if _phase == 1 else _scene_broken())
	elif hp > 0 and _state == S.FIGHT and _phase != 2 and _strike_left <= 0.0:
		_patience += 1
		if _patience >= 7:  # nobody beats a king without an answer: he vanishes and strikes from the other side
			_patience = 0
			_steps = _appear_behind() + _stroke(windup_time * 0.9, 70.0) + _rest(rest_time * 0.8)
			_timer = 0.0


# ------------------------------------------------------------------ Scenes

func _world(method: String, args := []) -> void:
	get_tree().get_first_node_in_group("world").callv(method, args)


func _start_scene(steps: Array) -> void:
	_state = S.SCENE
	contact_damage = 1
	_strike_left = 0.0
	_hand_glow = 0.0
	_figure.modulate.a = 1.0
	collision_layer = LAYER_ENEMY
	_set_body(false)
	_steps = steps
	_timer = 0.0
	get_tree().call_group("projectile", "pop")
	get_tree().call_group("king_hazard", "queue_free")
	_world("scene_begin")


func _card() -> void:
	get_tree().call_group("hud", "show_boss", "Morvath", hp, max_hp, TITLES[_phase], [0.667, 0.333])


func _say(text: String, seconds := 2.0) -> void:
	get_tree().call_group("hud", "scene_line", text, VOICE_RED if _phase == 3 else VOICE, seconds)


func _face_point() -> Vector2:
	return position + Vector2(0, -50)


func _finish_scene() -> Array:
	return [[func() -> void: _world("scene_end", [0.5]), 0.55]]


## He sleeps on his throne. His eyes open.
func _wake_up() -> void:
	_look_at_player()
	get_tree().call_group("room", "lock_doors")
	var first := not Game.flags.has("morvath_woke")
	Game.flags["morvath_woke"] = true
	var steps := [[func() -> void: _world("scene_look", [_face_point() + Vector2(0, -26), 1.9, 0.8]), 1.0 if first else 0.5],
	[func() -> void:
		_pose("idle")
		Sound.play("roar")
		_world("shake", [6.0, 0.9])
		create_tween().tween_property(_figure, "position:y", FEET, 0.5).set_trans(Tween.TRANS_QUAD), 1.0 if first else 0.6]]
	if first:
		steps.append([func() -> void: _world("scene_look", [Vector2(MIDDLE, 200), 1.0, 0.4]), 0.45])
		steps.append([func() -> void: _world("say", [FIRST_WORDS]), 0.1])
	steps.append([func() -> void:
		Sound.music("final")
		_card(), 0.7])
	_start_scene(steps + _finish_scene())


const FIRST_WORDS := [
	["Morvath", "A hunter. In my own hall. The Warden is getting old."],
	["Aren", "The Warden is dead. So is your Raven."],
	["Morvath", "Take the others home, hunter. All of them. I need only her. Her crystal never goes dark."],
	["Morvath", "With her I will live for ever. Your town will never see my wagons again."],
	["Runa", "Aren! The great lamp! When it burned, the crystal let go of me. That is how I got away. He is afraid of it!"],
	["Morvath", "Fifteen years I looked for you, child. This time nobody will light anything."],
	["Aren", "We have a wedding today. Look at me, not at her."],
]


## 1 -> 2: he is not used to bleeding. He leaves the floor.
func _scene_storm() -> Array:
	return [[func() -> void:
		_target = Vector2(position.x, GROUND_Y)
		_speed = 300.0
		_pose("hurt")
		_world("scene_look", [_face_point(), 1.9, 0.5])
		_world("shake", [4.0, 0.3]), 1.1],
	[func() -> void:
		_pose("idle")
		_say("Blood? It is a hundred and forty years since I saw mine.", 2.0), 2.1],
	[func() -> void:
		_phase = 2
		_pose("cast")
		Sound.play("roar")
		_world("scene_look", [Vector2(MIDDLE, 190), 1.0, 0.7])
		_glide(Vector2(MIDDLE, AIR_Y), 190.0)
		_world("shake", [7.0, 1.4])
		_heart.energy = 1.6
		for i in 9:
			_pillar(56.0 + i * 82.0, 0.35 + absf(i - 4) * 0.1), 1.5],
	[func() -> void:
		_card()
		_gift(), 1.0]] + _finish_scene()


## 2 -> 3: his face breaks, and Runa lights the lamp that has been dark since she got away as a child.
func _scene_broken() -> Array:
	return [[func() -> void:
		_pose("hurt")
		_glide(Vector2(clampf(position.x, 240.0, 500.0), GROUND_Y), 420.0)
		_world("scene_look", [Vector2(clampf(position.x, 240.0, 500.0), GROUND_Y - 40.0), 1.9, 0.6]), 1.0],
	[func() -> void:
		_phase = 3
		_pose("hurt")
		_flash = 0.3
		eye_color = Color(1.0, 0.35, 0.3)
		_heart.color = eye_color
		Sound.play("parry")
		_world("shake", [6.0, 0.6])
		_say("My face. My FACE!", 1.6), 1.8],
	[func() -> void:
		var lamp: Node2D = get_tree().get_first_node_in_group("cage")
		_world("scene_look", [lamp.global_position + Vector2(10, -34), 1.9, 0.6])
		get_tree().create_timer(0.7, false).timeout.connect(func() -> void: lamp.shine(global_position)), 2.4],
	[func() -> void:
		_pose("cast")
		_world("scene_look", [_face_point(), 1.5, 0.5])
		_say("ENOUGH! Kneel, like all of them!", 1.6)
		Sound.play("roar")
		_world("shake", [9.0, 1.2])
		get_parent().add_child(_death_burst()), 1.7],
	[func() -> void:
		_card()
		_gift()
		get_tree().call_group("cage", "start_swinging"), 0.9]] + _finish_scene()


## The people in the wall help him: one heart and some arrows for every phase he has survived.
func _gift() -> void:
	Game.hp = mini(Game.hp + 1, Game.max_hp)
	Game.add_arrows(4)
	Sound.play("heal")
	get_tree().call_group("hud", "scene_line", "The wall whispers: 'Stand up, Aren.'", Color(0.7, 0.92, 1.0), 1.8)


func _die() -> void:
	_alive = false
	_state = S.DYING
	collision_layer = 0
	_set_body(false)
	_steps.clear()
	get_tree().call_group("projectile", "pop")
	get_tree().call_group("king_hazard", "queue_free")
	get_tree().call_group("cage", "stop_swinging")
	_world("scene_begin")
	_world("scene_look", [Vector2(position.x, GROUND_Y - 40.0), 1.7, 0.4])
	_world("slow_motion", [0.35, 0.9])
	_world("shake", [7.0, 1.6])
	Sound.music("")
	Sound.play("roar")
	_pose("hurt")
	create_tween().tween_property(self, "position:y", GROUND_Y, 0.4)
	_say("But I am... not finished...", 1.8)
	var t := create_tween()
	t.tween_interval(1.4)
	t.tween_callback(func() -> void:
		_figure.pose = "death"
		Sound.play("slam"))
	for i in 5:
		t.tween_callback(func() -> void: _flash = 0.12)
		t.tween_interval(0.35)
	t.tween_property(_figure, "modulate:a", 0.0, 0.5)
	t.tween_callback(func() -> void:
		get_parent().add_child(_death_burst())
		_world("scene_end", [0.4])
		get_tree().call_group("world", "morvath_defeated")
		queue_free())


# ------------------------------------------------------------------ Signs of what is coming

func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _hand_glow > 0.0 and _state == S.FIGHT:  # the sword is raised
		Art.glow(self, Vector2(_face * -4.0, -66.0), 34.0, Color(eye_color, 0.85))
	if _wheel and _timer > 0.0 and _speed > 1000.0:  # the way of the wheel
		for i in 10:
			draw_rect(Rect2(_face * (50.0 + i * 66.0) - 16.0, FEET - 2.0, 32.0, 3.0), Color(eye_color, 0.8 - i * 0.06))
	if _state == S.STAGGER:
		for i in 6:
			var a := _t * 5.0 + i * TAU / 6.0
			draw_rect(Rect2(Vector2(cos(a) * 20.0, -92.0 + sin(a) * 6.0).round(), Vector2(4, 4)), Color(1, 0.9, 0.5))


## Only while he stands. His rushes and the wheel go through the player.
func is_solid() -> bool:
	return super() and not _wheel and (_state == S.STAGGER or _target == Vector2.INF or position.distance_to(_target) < 2.0)
