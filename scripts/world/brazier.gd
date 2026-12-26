extends Interactable
## A bowl of fire. The player can take a flame from it and carry it to Runa's lamps (lamp.gd).

func _ready() -> void:
	prompt_text = "Take the flame"
	super()
	add_to_group("arrow_target")
	var light := Art.make_light(Color(1.0, 0.65, 0.3), 110.0, 1.2)
	light.position = Vector2(0, -22)
	add_child(light)


func _interact(player: Player) -> void:
	player.carry_flame()
	Sound.play("cast")
	var lamps := get_tree().get_nodes_in_group("lamp").any(func(n: Node) -> bool: return n.get_parent() == get_parent())
	get_tree().call_group("hud", "show_toast", "Light all five lamps before the flame goes out. Your arrows burn now, too." if lamps \
			else "Your arrows burn while you carry the flame. A hit puts it out.", 3.5)


## Is this worth an arrow now? (the bow aims by itself, player.gd)
func wants_arrow() -> bool:
	return false


func arrow_area() -> Rect2:
	return Rect2(global_position + Vector2(-9, -34), Vector2(18, 26))


## Arrows that fly through the fire burn.
func arrow_hit(arrow: Node2D) -> bool:
	arrow.ignite()
	return false


func _draw() -> void:
	draw_rect(Rect2(-2, -12, 4, 12), Color(0.3, 0.27, 0.32))
	draw_rect(Rect2(-9, -17, 18, 5), Color(0.4, 0.36, 0.42))
	draw_flame(self, Vector2(0, -17), 1.0, _t)


## Blocky flame, also used by the lamps and by the player who carries it.
static func draw_flame(ci: CanvasItem, at: Vector2, size: float, t: float) -> void:
	Art.glow(ci, at + Vector2(0, -6) * size, 22.0 * size, Color(1.0, 0.65, 0.25, 0.55))
	for i in 4:
		var h := roundf((7.0 + 5.0 * absf(sin(t * 9.0 + i * 1.7))) * size)
		var w := roundf(3.0 * size)
		ci.draw_rect(Rect2(at.x + (i - 2) * w, at.y - h, w, h), Color(1.0, 0.5, 0.15))
		if i == 1 or i == 2:
			ci.draw_rect(Rect2(at.x + (i - 2) * w, at.y - roundf(h * 0.6), w, roundf(h * 0.6)), Color(1.0, 0.92, 0.55))
