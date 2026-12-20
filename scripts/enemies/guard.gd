extends Enemy
## Kristal Nöbetçi: kalkanı önden gelen vuruşları keser.
## Arkasından, üstünden ya da hamlesinden sonra kalkanı inmişken vurulur.

const GRAVITY := 900.0
const LUNGE_RANGE := 62.0
const LUNGE_SPEED := 190.0
const TURN_DELAY := 0.45  ## Oyuncu arkasına geçince dönmesi bu kadar sürer (vurma fırsatı)

enum S { PATROL, WINDUP, LUNGE, OPEN }

var stats: EnemyStats = preload("res://resources/guard.tres")  ## Ayarlar Inspector'dan değişir
var _state := S.PATROL
var _timer := 0.0
var _dir := -1.0
var _turn := 0.0
var _cooldown := 0.6
var _block := 0.0


func _init() -> void:
	max_hp = stats.max_hp
	gold_drop = stats.gold_drop
	contact_damage = 1
	knockback_strength = 110.0
	body_color = Color(0.2, 0.26, 0.42)
	eye_color = Color(0.5, 0.9, 1.0)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 24)
	cs.shape = shape
	cs.position = Vector2(0, -4)
	add_child(cs)


func shield_up() -> bool:
	return _state == S.PATROL or _state == S.WINDUP


func take_hit(damage: int, dir: Vector2) -> void:
	if shield_up() and dir.x != 0.0 and signf(dir.x) != _dir:
		_block = 0.18
		_knock = Vector2(signf(dir.x) * 60.0, 0)
		_spark()
		return
	super(damage, dir)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	_cooldown -= delta
	_block = maxf(_block - delta, 0.0)
	velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)
	_knock = _knock.move_toward(Vector2.ZERO, 600.0 * delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var to := player.global_position - global_position if player else Vector2(9999, 0)
	var sees := player != null and absf(to.y) < 44.0 and can_see(player, stats.sight_range)
	var vx := 0.0

	match _state:
		S.PATROL:
			if sees:
				if signf(to.x) != _dir and absf(to.x) > 4.0:
					_turn += delta
					if _turn >= TURN_DELAY:
						_turn = 0.0
						_dir = signf(to.x)
				else:
					_turn = 0.0
					if absf(to.x) < LUNGE_RANGE and _cooldown <= 0.0:
						_state = S.WINDUP
						_timer = 0.45
			elif is_on_wall() and get_wall_normal().x * _dir < 0.0:
				_dir *= -1.0
			if _state == S.PATROL:
				if _ground_ahead():
					vx = _dir * stats.speed if _turn <= 0.0 else 0.0
				elif not sees:
					_dir *= -1.0
		S.WINDUP:
			if _timer <= 0.0:
				_state = S.LUNGE
				_timer = 0.28
		S.LUNGE:
			vx = _dir * LUNGE_SPEED if _ground_ahead() else 0.0
			if _timer <= 0.0:
				_state = S.OPEN
				_timer = 1.0
		S.OPEN:
			if _timer <= 0.0:
				_state = S.PATROL
				_cooldown = 0.8
	velocity.x = vx + _knock.x
	move_and_slide()


func _ground_ahead() -> bool:
	var from := global_position + Vector2(_dir * 12.0, 0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 18), LAYER_WORLD)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _spark() -> void:
	var p := _death_burst()
	p.position = position + Vector2(_dir * 12.0, -6)
	p.amount = 7
	p.lifetime = 0.25
	p.color = Color(0.8, 0.97, 1.0)
	get_parent().call_deferred("add_child", p)


func _draw() -> void:
	draw_set_transform(Vector2(0, 8), 0.0, Vector2(_dir, 1))
	var armor := _color(body_color)
	var light := _color(body_color.lightened(0.3))
	var dark := _color(body_color.darkened(0.5))
	var ice := _color(Color(0.55, 0.88, 1.0))
	var lean := 0.0
	match _state:
		S.WINDUP: lean = -3.0
		S.LUNGE: lean = 5.0
	var step := sin(_t * 9.0) * 2.0 if absf(velocity.x) > 5.0 else 0.0
	draw_rect(Rect2(-5 + step, -8, 4, 8), dark)
	draw_rect(Rect2(1 - step, -8, 4, 8), dark)
	var c := Vector2(lean * 0.5, -14)
	draw_colored_polygon(Art.ellipse(c, Vector2(7.5, 8.5), 18), armor)
	draw_colored_polygon(Art.ellipse(c + Vector2(-2, -2), Vector2(4, 5), 14), light)
	# Sırtından çıkan buz kristalleri (zayıf yanı belli olsun)
	for i in 3:
		var b := c + Vector2(-6, -4 + i * 4.0)
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, -2), b + Vector2(-7 - i % 2 * 2, -3), b + Vector2(0, 2)]), ice)
	# Baş ve göz yarığı
	var head := c + Vector2(1.5 + lean * 0.4, -11)
	draw_colored_polygon(Art.ellipse(head, Vector2(4.8, 5.2), 16), armor)
	draw_colored_polygon(PackedVector2Array([head + Vector2(-3, -4), head + Vector2(0, -11), head + Vector2(3, -4)]), ice)
	draw_line(head + Vector2(0.5, 0), head + Vector2(4.6, 0), _color(eye_color), 1.6)
	if _state == S.WINDUP:
		Art.glow(self, head + Vector2(3, 0), 13.0, Color(eye_color, 0.8))
	# Kalkan: önde; hamleden sonra aşağı iner
	var sh := c + (Vector2(10 + lean, -1) if shield_up() else Vector2(11 + lean, 7))
	var h := 11.0 if shield_up() else 6.0
	var face := Color.WHITE if _block > 0.0 else ice.darkened(0.25)
	draw_colored_polygon(PackedVector2Array([sh + Vector2(-2, -h), sh + Vector2(3, -h * 0.7), sh + Vector2(4, h * 0.4),
			sh + Vector2(-1, h)]), face)
	draw_line(sh + Vector2(1, -h * 0.75), sh + Vector2(1.5, h * 0.5), Color(1, 1, 1, 0.7), 1.0)
