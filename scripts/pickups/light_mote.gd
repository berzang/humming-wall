extends Area2D
## A small light in the air. Gives one gold; on the ride they show the best way to jump.

var _t := 0.0


func _ready() -> void:
	_t = position.x * 0.01
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	cs.shape = shape
	add_child(cs)
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			Game.add_gold(1)
			Sound.play("coin")
			queue_free())


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var o := Vector2(0, roundf(sin(_t * 4.0) * 2.0))
	Art.glow(self, o, 13.0, Color(1.0, 0.75, 0.35, 0.6))
	draw_rect(Rect2(o - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.95, 0.75))
