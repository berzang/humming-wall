extends Area2D
## Crystal that breaks out of the floor (god_king.gd). First the floor glows, then the crystal stands there for a moment.

const PICTURE := preload("res://assets/bosses/king_pillar.png")   ## Three pictures for blue, three for red
const SIZE := Vector2(44, 84)
const STAY := 0.42

var warn := 0.8
var red := false
var _age := 0.0
var _up := false


func _ready() -> void:
	add_to_group("king_hazard")
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(26, 58)
	cs.shape = box
	cs.position = Vector2(0, -29)
	add_child(cs)


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age < warn:
		return
	if not _up:
		_up = true
		Sound.play("slam")
	if _age < warn + STAY * 0.75:
		for body in get_overlapping_bodies():
			if body is Player:
				body.take_damage(1, global_position, false)
	if _age > warn + STAY:
		queue_free()


## Seconds until it is dangerous here (used by the test player).
func time_left() -> float:
	return warn - _age


func _draw() -> void:
	var tone := Color(1.0, 0.35, 0.32) if red else Color(0.45, 0.82, 1.0)
	if _age < warn:
		var k := _age / warn
		draw_rect(Rect2(-18, -3, 36, 4), Color(tone, 0.35 + 0.6 * k))
		for i in 4:  # dust and splinters jump up
			var hop := fmod(_age * 3.0 + i * 0.27, 1.0)
			draw_rect(Rect2(-15 + i * 9, -4.0 - hop * 16.0 * k, 3, 3), Color(tone, 0.9 - hop * 0.7))
		return
	var part := clampf((_age - warn) / STAY, 0.0, 0.99)
	var frame := (0 if part < 0.12 else (1 if part < 0.25 else 2)) + (3 if red else 0)
	var sink := maxf(part - 0.75, 0.0) * 4.0
	draw_texture_rect_region(PICTURE, Rect2(-22, -82 + sink * 60.0, SIZE.x, SIZE.y - sink * 60.0), Rect2(frame * SIZE.x, 0, SIZE.x, SIZE.y - sink * 60.0))
