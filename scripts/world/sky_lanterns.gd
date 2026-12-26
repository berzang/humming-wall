class_name SkyLanterns
extends Node2D
## The last scene: one paper lantern for everybody who was in the wall. They rise over the roofs of the town.

const HOW_MANY := 34

var _t := -1.0


func _ready() -> void:
	z_index = 4


func rise() -> void:
	_t = 0.0


func _process(delta: float) -> void:
	if _t >= 0.0:
		_t += delta
		queue_redraw()


func _draw() -> void:
	if _t < 0.0:
		return
	for i in HOW_MANY:
		var age := _t - i * 0.14
		if age <= 0.0:
			continue
		var speed := 22.0 + Art.hash01(i, 1, 7) * 20.0
		var at := Vector2((Art.hash01(i, 2, 7) - 0.5) * 560.0 + sin(age * 0.8 + i) * 8.0, -20.0 - age * speed).round()
		var shown := minf(age, 1.0)
		var flicker := 0.85 + 0.15 * sin(age * 6.0 + i * 2.0)
		Art.glow(self, at, 22.0, Color(1.0, 0.66, 0.3, 0.45 * shown * flicker))
		draw_rect(Rect2(at + Vector2(-4, -6), Vector2(8, 10)), Color(1.0, 0.74, 0.38, shown))
		draw_rect(Rect2(at + Vector2(-2, -2), Vector2(4, 6)), Color(1.0, 0.95, 0.7, shown * flicker))
		draw_rect(Rect2(at + Vector2(-4, -6), Vector2(8, 2)), Color(0.62, 0.3, 0.2, shown))
