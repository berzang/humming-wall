extends Enemy
## Gölge Böceği: yerde yürür, duvara ya da uçurum kenarına gelince döner.

const SPEED := 38.0
const GRAVITY := 900.0

var _dir := -1.0


func _init() -> void:
	max_hp = 3
	gold_drop = 3
	contact_damage = 1


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 12)
	cs.shape = shape
	add_child(cs)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	if is_on_floor():
		var hit_wall := is_on_wall() and get_wall_normal().x * _dir < 0.0
		if hit_wall or not _ground_ahead():
			_dir *= -1.0
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	velocity.x = _dir * SPEED + _knock.x
	move_and_slide()


func _ground_ahead() -> bool:
	var from := global_position + Vector2(_dir * 10.0, 0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 16), LAYER_WORLD)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_dir, 1))
	var body := _color(body_color)
	var dark := _color(body_color.darkened(0.45))
	# Bacaklar: eklemli, yürürken kıpırdar
	for i in 3:
		var lx := -6.0 + i * 5.5
		var swing := sin(_t * 14.0 + i * 2.1) * 2.0
		var knee := Vector2(lx + swing * 0.5 - 1.5, 4.5)
		draw_line(Vector2(lx, 2.5), knee, dark, 1.4)
		draw_line(knee, Vector2(lx + swing - 0.5, 7.0), dark, 1.2)
	# Kabuk: katmanlı yarım elips
	draw_colored_polygon(Art.ellipse(Vector2(0, 4), Vector2(10.5, 10), 22, PI, TAU), dark)
	draw_colored_polygon(Art.ellipse(Vector2(-0.5, 4), Vector2(9.5, 9), 22, PI, TAU), body)
	draw_colored_polygon(Art.ellipse(Vector2(-2.5, 1), Vector2(5.0, 4.5), 16, PI, TAU), _color(body_color.lightened(0.18)))
	# Kabuk çizgileri ve parıltı
	draw_line(Vector2(-2, -4.5), Vector2(-1, 4), dark, 1.0)
	draw_arc(Vector2(-1, 4), 7.5, PI * 1.15, PI * 1.45, 6, _color(body_color.lightened(0.45)), 1.0)
	# Baş ve boynuz
	draw_colored_polygon(Art.ellipse(Vector2(8, 2), Vector2(3.6, 3.2), 14), dark)
	draw_colored_polygon(Art.tapered(Art.bezier(Vector2(9, 0), Vector2(12, -3), Vector2(14.5, -2), 6), 1.8, 0.3), dark)
	# Parlayan göz
	draw_circle(Vector2(9.2, 1.4), 3.6, Color(eye_color, 0.22))
	draw_circle(Vector2(9.2, 1.4), 1.5, _color(eye_color))