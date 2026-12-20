extends Enemy
## Gölge Yarasası. Üç durumu var:
##   PATROL: yuvasının etrafında süzülür.
##   CHASE:  oyuncuyu görünce kovalar. Araya duvar girerse A* ile etrafından dolaşır, bulamazsa yuvasına döner.
##   FLEE:   canı 1'e inince kısa süre kaçar, sonra yeniden saldırır.
## Ayarlar: resources/flyer.tres

const ACCEL := 220.0

enum S { PATROL, CHASE, FLEE }

var stats: EnemyStats = preload("res://resources/flyer.tres")
var _state := S.PATROL
var _timer := 0.0

var _home := Vector2.ZERO
var _face := 1.0


func _init() -> void:
	max_hp = stats.max_hp
	gold_drop = stats.gold_drop
	contact_damage = 1
	knockback_strength = 230.0
	body_color = Color(0.22, 0.12, 0.28)
	eye_color = Color(1.0, 0.25, 0.3)


func _ready() -> void:
	super()
	_home = global_position
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	cs.shape = shape
	add_child(cs)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var sees := player != null and can_see(player, stats.sight_range)
	var target := _home + Vector2(sin(_t * 1.3) * 14.0, sin(_t * 2.1) * 6.0)

	match _state:
		S.PATROL:
			if global_position.distance_to(_home) > 40.0:
				target = _next_step(_home)
			if sees:
				_state = S.CHASE
				_timer = stats.memory_time
		S.CHASE:
			if sees:
				_timer = stats.memory_time  # gördükçe süre yenilenir
				target = player.global_position + Vector2(0, -4)
			elif player == null or _timer <= 0.0:
				_state = S.PATROL  # izini kaybetti
			else:
				target = _next_step(player.global_position)
		S.FLEE:
			if player:
				target = global_position + (global_position - player.global_position)
			if _timer <= 0.0:
				_state = S.CHASE
				_timer = stats.memory_time

	var to_target := target - global_position
	var desired := to_target.normalized() * stats.speed if to_target.length() > 2.0 else Vector2.ZERO

	if _knock != Vector2.ZERO:
		velocity = _knock
		_knock = Vector2.ZERO
	velocity = velocity.move_toward(desired, ACCEL * delta)
	if absf(velocity.x) > 5.0:
		_face = signf(velocity.x)
	move_and_slide()


## Duvarların etrafından dolaşan yoldaki (A*) bir sonraki nokta.
func _next_step(goal: Vector2) -> Vector2:
	var room := get_parent() as Room
	if room == null:
		return goal
	var path := room.find_path(global_position, goal)
	return path[1] if path.size() > 1 else goal


func take_hit(damage: int, dir: Vector2) -> void:
	super(damage, dir)
	if _alive and hp == 1:
		_state = S.FLEE
		_timer = stats.flee_time


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_face, 1))
	var body := _color(body_color)
	var membrane := _color(Color(body_color.darkened(0.2), 0.92))
	var bone := _color(body_color.darkened(0.55))
	var flap := sin(_t * 16.0)
	# Zar kanatlar: kemikler ve kemikler arasında kavisli zar
	for s: float in [-1.0, 1.0]:
		var shoulder := Vector2(2.5 * s, -1.5)
		var elbow := Vector2(8.0 * s, -6.0 - flap * 4.0)
		var tip := Vector2(15.0 * s, -3.0 - flap * 6.5)
		var f1 := Vector2(12.5 * s, 3.0 - flap * 2.5)
		var f2 := Vector2(7.5 * s, 5.0 - flap * 1.0)
		var wing := PackedVector2Array([shoulder, elbow, tip])
		wing.append_array(Art.bezier(tip, (tip + f1) * 0.5 + Vector2(-1.5 * s, -0.5), f1, 4))
		wing.append_array(Art.bezier(f1, (f1 + f2) * 0.5 + Vector2(-1.0 * s, -1.0), f2, 4))
		wing.append_array(Art.bezier(f2, (f2 + shoulder) * 0.5 + Vector2(0, -1.0), shoulder + Vector2(0, 3), 4))
		draw_colored_polygon(wing, membrane)
		draw_polyline(PackedVector2Array([shoulder, elbow, tip]), bone, 1.2)
		draw_line(elbow, f1, bone, 0.8)
		draw_line(elbow, f2, bone, 0.8)
	# Gövde, kulaklar
	draw_colored_polygon(Art.ellipse(Vector2(0, 0.5), Vector2(5.2, 6.2), 18), body)
	draw_colored_polygon(Art.ellipse(Vector2(-1.2, -1.0), Vector2(2.6, 3.2), 12), _color(body_color.lightened(0.12)))
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(1.0 * s, -4.5), Vector2(3.5 * s, -10.0), Vector2(4.2 * s, -3.8)]), body)
	# Gözler ve dişler
	for ex: float in [1.4, 4.0]:
		draw_circle(Vector2(ex, -1.2), 2.4, Color(eye_color, 0.2))
		draw_circle(Vector2(ex, -1.2), 1.0, _color(eye_color))
	draw_colored_polygon(PackedVector2Array([Vector2(2.0, 2.4), Vector2(2.8, 4.0), Vector2(3.4, 2.4)]), Color(0.95, 0.92, 0.9))