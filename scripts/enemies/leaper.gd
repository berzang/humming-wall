extends Enemy
## Kırağı Sıçrayanı: bekler, oyuncu yaklaşınca çömelip üstüne atlar.

const GRAVITY := 900.0
const SIGHT := 165.0
const LEAP_UP := 320.0

enum S { WAIT, CROUCH, LEAP, REST }

var _state := S.WAIT
var _timer := 0.5
var _face := -1.0


func _init() -> void:
	max_hp = 4
	gold_drop = 5
	contact_damage = 1
	knockback_strength = 150.0
	body_color = Color(0.2, 0.36, 0.46)
	eye_color = Color(1.0, 0.75, 0.35)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 13)
	cs.shape = shape
	add_child(cs)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	velocity.y = minf(velocity.y + GRAVITY * delta, 420.0)
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	match _state:
		S.WAIT:
			velocity.x = _knock.x
			if absf(to.x) > 3.0:
				_face = signf(to.x)
			if _timer <= 0.0 and is_on_floor() and absf(to.x) < SIGHT and absf(to.y) < 70.0:
				_state = S.CROUCH
				_timer = 0.42
		S.CROUCH:
			velocity.x = _knock.x
			if _timer <= 0.0:
				_state = S.LEAP
				_timer = 0.12
				velocity = Vector2(clampf(to.x / (2.0 * LEAP_UP / GRAVITY), -190.0, 190.0), -LEAP_UP)
		S.LEAP:
			if _timer <= 0.0 and is_on_floor():
				_state = S.REST
				_timer = 0.7
		S.REST:
			velocity.x = move_toward(velocity.x, _knock.x, 900.0 * delta)
			if _timer <= 0.0:
				_state = S.WAIT
				_timer = randf_range(0.1, 0.5)
	move_and_slide()


func _draw() -> void:
	draw_set_transform(Vector2(0, 7), 0.0, Vector2(_face, 1))
	var body := _color(body_color)
	var dark := _color(body_color.darkened(0.45))
	var ice := _color(Color(0.65, 0.92, 1.0))
	var squash := 1.0
	match _state:
		S.CROUCH: squash = 0.68 + sin(_t * 50.0) * 0.03
		S.LEAP: squash = 1.18
		_: squash = 1.0 + sin(_t * 3.0) * 0.04
	var h := 12.0 * squash
	# Arka bacak: havadayken gerilir
	if _state == S.LEAP:
		draw_line(Vector2(-5, -5), Vector2(-12, 2), dark, 3.0)
		draw_line(Vector2(5, -4), Vector2(10, -1), dark, 2.2)
	else:
		draw_colored_polygon(Art.ellipse(Vector2(-5.5, -4), Vector2(4.5, 4), 14), dark)
		draw_line(Vector2(-8, 0), Vector2(0, 0), dark, 2.0)
		draw_line(Vector2(5, -4), Vector2(7, 0), dark, 2.2)
	draw_colored_polygon(Art.ellipse(Vector2(0, -h * 0.5), Vector2(9.0 / sqrt(squash), h * 0.55), 22), body)
	draw_colored_polygon(Art.ellipse(Vector2(2, -h * 0.32), Vector2(5.5, h * 0.28), 16), _color(body_color.lightened(0.22)))
	# Sırtındaki kırağı dikenleri
	for i in 4:
		var x := -6.0 + i * 3.0
		var top := -h * (0.82 + 0.16 * sin(i * 1.3))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 1.6, top + 2), Vector2(x - 1.2, top - 5), Vector2(x + 1.6, top + 2)]), ice)
	var eye := Vector2(5.5, -h * 0.78)
	draw_circle(eye, 3.8, Color(eye_color, 0.2))
	draw_circle(eye, 1.9, _color(eye_color))
	draw_circle(eye + Vector2(0.5, 0), 0.8, Color(0.05, 0.05, 0.08))
