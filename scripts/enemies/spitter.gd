extends Enemy
## Gölge Tükürücüsü: yerinde durur, oyuncu menzile girince ona doğru yavaş bir gölge topu fırlatır.
## Toplar kılıçla vurularak yok edilebilir.

const ProjectileScript := preload("res://scripts/enemies/projectile.gd")
const GRAVITY := 900.0
const RANGE := 230.0
const FIRE_INTERVAL := 2.2
const SHOT_SPEED := 115.0

var _face := -1.0
var _cooldown := 1.0
var _charge := 0.0  ## Atıştan hemen önce şişme animasyonu


func _init() -> void:
	max_hp = 3
	gold_drop = 4
	contact_damage = 1
	knockback_strength = 60.0
	body_color = Color(0.2, 0.1, 0.18)
	eye_color = Color(0.7, 1.0, 0.4)


func _ready() -> void:
	super()
	_cooldown = randf_range(0.6, 1.6)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 16)
	cs.shape = shape
	add_child(cs)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	_knock = _knock.move_toward(Vector2.ZERO, 600.0 * delta)
	velocity.x = _knock.x
	move_and_slide()

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to_player := player.global_position - global_position
	if absf(to_player.x) > 2.0:
		_face = signf(to_player.x)
	_cooldown -= delta
	_charge = maxf(_charge - delta, 0.0)
	if to_player.length() < RANGE and _can_see(player):
		if _cooldown <= 0.35 and _charge <= 0.0 and _cooldown > 0.0:
			_charge = 0.35
		if _cooldown <= 0.0:
			_cooldown = FIRE_INTERVAL
			_fire(to_player)


func _can_see(player: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4),
			player.global_position, LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _fire(to_player: Vector2) -> void:
	var p: Area2D = ProjectileScript.new()
	p.position = position + Vector2(_face * 8.0, -6)
	p.velocity = (to_player + Vector2(0, -6)).normalized() * SHOT_SPEED
	get_parent().add_child(p)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_face, 1))
	var swell := 1.0 + (0.35 - _charge) * 0.6 if _charge > 0.0 else 1.0 + sin(_t * 2.5) * 0.03
	var body := _color(body_color)
	var dark := _color(body_color.darkened(0.45))
	# Kökler / dokunaçlar
	for i in 4:
		var bx := -6.0 + i * 4.0
		draw_line(Vector2(bx, 6), Vector2(bx + sin(_t * 3.0 + i) * 1.5 - 1.0, 9), dark, 1.4)
	# Şişkin gövde (katmanlı)
	draw_colored_polygon(Art.ellipse(Vector2(0, 0), Vector2(9.5, 9.0) * swell, 24), dark)
	draw_colored_polygon(Art.ellipse(Vector2(-0.6, -0.6), Vector2(8.5, 8.0) * swell, 24), body)
	draw_colored_polygon(Art.ellipse(Vector2(-3.0, -3.5), Vector2(3.5, 2.8) * swell, 14), _color(body_color.lightened(0.2)))
	# Sırt dikenleri
	for i in 4:
		var a := PI * 1.15 + i * 0.28
		var root := Vector2.from_angle(a) * 7.5 * swell
		var tip := Vector2.from_angle(a) * 12.5 * swell
		var side := Vector2.from_angle(a + PI * 0.5) * 1.6
		draw_colored_polygon(PackedVector2Array([root - side, tip, root + side]), _color(body_color.lightened(0.1)))
	# Parlayan ağız ve göz
	var mouth := Vector2(6.0, 1.5) * swell
	draw_circle(mouth, 5.0, Color(eye_color, 0.15 + (0.25 if _charge > 0.0 else 0.0)))
	draw_colored_polygon(Art.ellipse(mouth, Vector2(2.6, 3.0) * swell, 14), _color(Color(0.05, 0.02, 0.06)))
	draw_circle(mouth, 1.4, _color(Color(eye_color, 0.8)))
	draw_circle(Vector2(1.5, -4.5), 3.2, Color(eye_color, 0.2))
	draw_circle(Vector2(1.5, -4.5), 1.4, _color(eye_color))