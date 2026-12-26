extends Area2D
## A blade from the halo of the god-king: a thin line shows where, then it falls and breaks on the floor.

const PICTURE := preload("res://assets/bosses/king_blade.png")
const SPEED := 780.0
const TOP := -330.0

var warn := 0.9
var _age := 0.0
var _y := TOP
var _hit := false


func _ready() -> void:
	add_to_group("king_hazard")
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(18, 40)
	cs.shape = box
	cs.position = Vector2(0, TOP)
	cs.name = "Shape"
	add_child(cs)


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age < warn:
		return
	_y += SPEED * delta
	$Shape.position.y = minf(_y - 22.0, -22.0)
	if not _hit:
		for body in get_overlapping_bodies():
			if body is Player:
				_hit = true
				body.take_damage(1, global_position, false)
	if _y >= 0.0:
		if not has_meta("landed"):
			set_meta("landed", true)
			Sound.play("block")
		if _y > 90.0:
			queue_free()


func time_left() -> float:
	return warn - _age + 0.3


func _draw() -> void:
	if _age < warn:
		var k := _age / warn
		draw_rect(Rect2(-1, TOP, 2, -TOP), Color(0.6, 0.88, 1.0, 0.12 + 0.4 * k))
		draw_rect(Rect2(-9, -2, 18, 3), Color(0.6, 0.9, 1.0, 0.3 + 0.6 * k))
		draw_texture(PICTURE, Vector2(-9, TOP - 40.0 + 34.0 * k), Color(1, 1, 1, k))
		return
	if _y < 0.0:
		draw_texture(PICTURE, Vector2(-9, _y - 48.0))
	else:
		for i in 6:  # splinters
			var a := -PI * (i + 0.5) / 6.0
			draw_rect(Rect2(Vector2(cos(a), sin(a)) * _y * 0.45 - Vector2(2, 2), Vector2(4, 4)), Color(0.7, 0.93, 1.0, 1.0 - _y / 90.0))
