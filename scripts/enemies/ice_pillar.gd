extends Area2D
## Yerden fışkıran buz dikiti (Kristal Kuzgun, 2. evre). Önce zeminde parlayan bir iz çıkar, sonra yükselir.

const LAYER_PLAYER := 2
const WARN := 0.8
const UP := 0.55
const HEIGHT := 52.0

var delay := 0.0
var _age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = LAYER_PLAYER
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, HEIGHT - 6.0)
	cs.shape = shape
	cs.position = Vector2(0, -HEIGHT * 0.5)
	add_child(cs)
	add_child(Art.make_light(Color(0.5, 0.9, 1.0), 45.0, 0.8))


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	var t := _age - delay
	if t > WARN + 0.05 and t < WARN + UP - 0.12:
		for body in get_overlapping_bodies():
			if body is Player:
				body.call("take_damage", 1, global_position, false)
	if t > WARN + UP:
		queue_free()


func _draw() -> void:
	var t := _age - delay
	if t < 0.0:
		return
	if t < WARN:
		var k := t / WARN
		draw_rect(Rect2(-9 * k, -2, 18 * k, 2), Color(0.6, 0.95, 1.0, 0.4 + 0.5 * k))
		Art.glow(self, Vector2(0, -2), 16.0 * k + 2.0, Color(0.5, 0.9, 1.0, 0.6))
		return
	var e := t - WARN
	var h := HEIGHT * clampf(e / 0.07, 0.05, 1.0)
	var fade := clampf((UP - e) / 0.15, 0.0, 1.0)
	for s: Array in [[-5.0, 0.6, 5.0], [5.0, 0.7, 5.0], [0.0, 1.0, 7.0]]:
		draw_colored_polygon(PackedVector2Array([Vector2(s[0] - s[2], 0), Vector2(s[0] * 1.5, -h * s[1]), Vector2(s[0] + s[2], 0)]),
				Color(0.5, 0.8, 0.97, 0.9 * fade))
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(0, -h * 0.85), Vector2(1, 0)]), Color(0.92, 0.99, 1.0, fade))
