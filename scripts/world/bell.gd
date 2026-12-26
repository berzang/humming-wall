extends Node2D
## An old bell out of reach of the sword. An arrow makes it ring, and the gate of the room opens.

var _swing := 0.0
var _t := 0.0


func _ready() -> void:
	add_to_group("arrow_target")
	add_child(Art.make_light(Color(1.0, 0.8, 0.45), 70.0, 0.8))


## Is this worth an arrow now? (the bow aims by itself, player.gd)
func wants_arrow() -> bool:
	return not Game.flags.has("gate:" + (get_parent() as Room).id)


func arrow_area() -> Rect2:
	return Rect2(global_position - Vector2(10, 10), Vector2(20, 20))


func arrow_hit(_arrow: Node2D) -> bool:
	_t = 0.0
	_swing = 0.6
	Sound.play("bell")
	var room := get_parent() as Room
	if not Game.flags.has("gate:" + room.id):
		room.open_gate("The bell rings. Somewhere a gate goes up.")
	return true


func _process(delta: float) -> void:
	_t += delta
	_swing = move_toward(_swing, 0.0, delta * 0.35)
	queue_redraw()


func _draw() -> void:
	var room := get_parent() as Room
	var top := -8.0
	while room and not Room.is_solid(room.cell(int(position.x / 16.0), int((position.y + top) / 16.0))) and position.y + top > 0.0 and top > -90.0:
		top -= 16.0
	draw_rect(Rect2(-1, top, 2, -8 - top), Color(0.32, 0.28, 0.3))
	draw_set_transform(Vector2(0, -8), sin(_t * 11.0) * _swing)
	var bronze := Color(0.78, 0.55, 0.26)
	for i in 7:  # blocky bell
		var half: int = [3, 4, 5, 5, 6, 7, 9][i]
		draw_rect(Rect2(-half, i * 2, half * 2, 2), bronze.darkened(0.12 * absf(i - 2) * 0.5))
		draw_rect(Rect2(-half + 1, i * 2, 2, 2), bronze.lightened(0.35))
	draw_rect(Rect2(-2, 14, 4, 3), Color(0.35, 0.24, 0.18))
	draw_set_transform(Vector2.ZERO)
	if not Game.flags.has("gate:" + (room.id if room else "")):
		Art.glow(self, Vector2.ZERO, 20.0 + 3.0 * sin(_t * 3.0), Color(1.0, 0.8, 0.4, 0.25))
