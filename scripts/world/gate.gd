extends StaticBody2D
## Iron gate of a shortcut. It opens from one side only, with the lever behind it, and then stays open.

const TILE := 16

var rect := Rect2()
var _lift := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	cs.shape = shape
	cs.position = rect.get_center()
	add_child(cs)


func open() -> void:
	Sound.play("door")
	collision_layer = 0
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		_lift = v
		queue_redraw(), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


func _draw() -> void:
	var iron := Color(0.34, 0.33, 0.4)
	var h := rect.size.y * (1.0 - _lift)
	for i in 3:
		var x := rect.position.x + 1 + i * 6
		draw_rect(Rect2(x, rect.position.y, 3, h), iron)
		draw_rect(Rect2(x, rect.position.y, 1, h), iron.lightened(0.35))
	for k in int(h / 16.0) + 1:
		draw_rect(Rect2(rect.position.x, rect.position.y + k * 16, 16, 3), iron.darkened(0.25))
