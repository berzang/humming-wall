extends Node2D
## Street lamp of the town. Each person who comes home lights one: the town shows how far Aren has come.

const LIT := preload("res://assets/props/street_lamp.png")
const DARK := preload("res://assets/props/street_lamp_dark.png")

var number := 0     ## It burns when more people than this are home
var _t := 0.0


func _ready() -> void:
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if burning():
		var light := Art.make_light(Color(1.0, 0.72, 0.38), 150.0, 1.2)
		light.position = Vector2(0, -90)
		add_child(light)


func burning() -> bool:
	return People.freed() > number


func _process(delta: float) -> void:
	_t += delta
	if burning():
		queue_redraw()


func _draw() -> void:
	draw_texture(LIT if burning() else DARK, Vector2(-17, -107))
	if burning():
		Art.glow(self, Vector2(0, -94), 46.0, Color(1.0, 0.7, 0.35, 0.4 + 0.06 * sin(_t * 7.0)))
