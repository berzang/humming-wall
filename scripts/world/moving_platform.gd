extends AnimatableBody2D
## A platform that moves to and fro. travel: how far it goes (pixels), time: seconds for one way.

const WIDTH := 48.0

var travel := Vector2(80, 0)
var time := 2.2
var texture: Texture2D
var _start := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_start = position
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH, 5)
	cs.shape = shape
	cs.position = Vector2(0, 2.5)
	cs.one_way_collision = true
	add_child(cs)


func _physics_process(delta: float) -> void:
	_t += delta
	var k := 0.5 - 0.5 * cos(_t * PI / time)  # soft start and stop
	position = _start + travel * k


func _draw() -> void:
	for i in 3:
		draw_texture_rect_region(texture, Rect2(-WIDTH * 0.5 + i * 16, 0, 16, 16), Rect2(0, 64, 16, 16), Color(1.35, 1.25, 1.1))
