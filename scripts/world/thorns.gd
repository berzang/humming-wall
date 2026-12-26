extends StaticBody2D
## Dry thorns (or old ice in the frozen halls) that close a way. Only fire opens it: a burning arrow or the carried flame.

const Brazier := preload("res://scripts/world/brazier.gd")

var rect := Rect2()
var ice := false
var _t := 0.0
var _burn := -1.0   ## Seconds since it caught fire


func _ready() -> void:
	add_to_group("arrow_target")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	cs.shape = shape
	cs.position = rect.get_center()
	add_child(cs)


## Is this worth an arrow now? (the bow aims by itself, player.gd)
func wants_arrow() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Player
	return player != null and player.has_flame()


func arrow_area() -> Rect2:
	return rect


func arrow_hit(arrow: Node2D) -> bool:
	if arrow.burning:
		burn()
	elif _burn < 0.0:
		get_tree().call_group("hud", "show_toast", "The ice does not even crack. It needs fire." if ice else "Too thick to cut. It needs fire.", 2.0)
	return true


func burn() -> void:
	if _burn >= 0.0:
		return
	_burn = 0.0
	Sound.play("cast")
	add_child(Art.make_light(Color(1.0, 0.7, 0.4), 140.0, 1.4))
	get_child(-1).position = rect.get_center()
	await get_tree().create_timer(0.9, false).timeout
	(get_parent() as Room).clear_thorns()
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	if _burn >= 0.0:
		_burn += delta
	else:
		var player := get_tree().get_first_node_in_group("player") as Player
		if player and player.has_flame() and rect.grow(14.0).has_point(player.global_position):
			burn()
	queue_redraw()


func _draw() -> void:
	var left := clampf(1.0 - _burn / 0.9, 0.0, 1.0) if _burn >= 0.0 else 1.0
	if ice:
		draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * (1.0 - left)), Vector2(rect.size.x, rect.size.y * left)), Color(0.55, 0.82, 0.95, 0.75))
		for i in int(rect.size.y * left / 8.0):
			var y := rect.end.y - 8.0 - i * 8.0
			draw_rect(Rect2(rect.position.x + 2 + (i * 5) % 9, y, 3, 7), Color(0.9, 1.0, 1.0, 0.8))
			draw_rect(Rect2(rect.position.x + 10 - (i * 3) % 7, y + 3, 2, 4), Color(0.35, 0.6, 0.8, 0.8))
	else:
		var dark := Color(0.24, 0.17, 0.15, left)
		for i in int(rect.size.y / 3.0):
			var y := rect.position.y + i * 3.0
			for k in 3:
				var x := rect.position.x + 7.0 + roundf(sin(i * 0.55 + k * 2.1) * 7.0)
				draw_rect(Rect2(x, y, 3, 4), dark.lightened(0.09 * k))
				if (i + k) % 3 == 0:
					draw_rect(Rect2(x + (3 if k % 2 == 0 else -3), y + 1, 3, 1), Color(0.55, 0.42, 0.32, left))
	if _burn >= 0.0:
		for i in int(rect.size.y / 14.0):
			Brazier.draw_flame(self, rect.position + Vector2(8 + sin(i * 3.0) * 4.0, 14.0 + i * 14.0), 0.7 * left + 0.2, _t + i)
