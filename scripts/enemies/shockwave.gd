extends Area2D
## Yerde ilerleyen şok dalgası (Gölge Muhafızı yere vurunca). Üstünden zıplanarak kaçılır.

const LAYER_PLAYER := 2
const LIFETIME := 2.2

var direction := 1.0
var speed := 200.0
var height := 14.0  ## Morvath'ın dalgası 72 piksel: ancak çift zıplamayla aşılır
var _age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = LAYER_PLAYER
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, height)
	cs.shape = shape
	cs.position = Vector2(0, -height * 0.5)
	add_child(cs)
	add_child(Art.make_light(Color(0.75, 0.35, 1.0), 50.0, 1.0))
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			body.call("take_damage", 1, global_position - Vector2(direction * 10.0, 0))
	)


func _physics_process(delta: float) -> void:
	_age += delta
	position.x += direction * speed * delta
	# Oda kenarına ya da süresi dolunca söner
	var room := get_parent() as Node2D
	var room_w: float = room.get("w") * 16.0 if room and room.get("w") != null else 99999.0
	if _age > LIFETIME or position.x < 16.0 or position.x > room_w - 16.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fade := clampf((LIFETIME - _age) / 0.4, 0.0, 1.0)
	var c := Color(0.7, 0.35, 1.0, 0.85 * fade)
	var h := height - 1.0 + sin(_age * 30.0) * 2.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(direction, 1))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(-4, -h * 0.6), Vector2(2, -h),
			Vector2(6, -h * 0.4), Vector2(8, 0)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(0, -h * 0.55), Vector2(4, 0)]),
			Color(1, 0.85, 1, 0.9 * fade))
