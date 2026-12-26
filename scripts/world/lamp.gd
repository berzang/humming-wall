extends Area2D
## One of Runa's lamps. Touch it while carrying the flame to light it; that also makes the flame strong again.
## When every lamp of the room is lit, the room remembers it (Game.flags "lamps:<room>").

const STREET := preload("res://assets/props/street_lamp.png")
const STREET_DARK := preload("res://assets/props/street_lamp_dark.png")
const Brazier := preload("res://scripts/world/brazier.gd")

var lit := false
var street := false        ## Tall lamp of the town
var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	add_to_group("lamp")
	add_to_group("arrow_target")
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 40)
	cs.shape = shape
	cs.position = Vector2(0, -20)
	add_child(cs)
	_light = Art.make_light(Color(1.0, 0.72, 0.38), 130.0, 0.0)
	_light.position = Vector2(0, -90 if street else -30)
	add_child(_light)
	if Game.flags.has("lamps:" + (get_parent() as Room).id):
		_set_lit()


func _physics_process(_delta: float) -> void:
	if lit:
		return
	for body in get_overlapping_bodies():
		if body is Player and body.has_flame():
			_set_lit()
			body.carry_flame()
			Sound.play("heal")
			_count()


## Is this worth an arrow now? (the bow aims by itself, player.gd)
func wants_arrow() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Player
	return not lit and player != null and player.has_flame()


func arrow_area() -> Rect2:
	return Rect2(global_position + Vector2(-9, -106 if street else -42), Vector2(18, 26 if street else 42))


## A burning arrow lights the lamp from far away; a lit lamp sets an arrow on fire.
func arrow_hit(arrow: Node2D) -> bool:
	if lit:
		arrow.ignite()
	elif arrow.burning:
		_set_lit()
		Sound.play("heal")
		_count()
		return true
	return false


func _set_lit() -> void:
	lit = true
	create_tween().tween_property(_light, "energy", 1.2, 0.4)


func _count() -> void:
	var lamps := get_tree().get_nodes_in_group("lamp").filter(func(n: Node) -> bool: return n.get_parent() == get_parent())
	var done := lamps.filter(func(n: Node) -> bool: return n.lit).size()
	if done < lamps.size():
		get_tree().call_group("hud", "show_toast", "%d of %d lamps" % [done, lamps.size()], 1.6)
		return
	Game.flags["lamps:" + (get_parent() as Room).id] = true
	get_tree().call_group("player", "drop_flame")
	if street:
		Game.flags["big_bag"] = true
		get_tree().call_group("world", "town_wakes")
		return
	get_tree().call_group("hud", "show_toast", "Every lamp is burning. Something above has gone quiet.", 4.0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if not lit and player and player.has_flame():  # shows the way while the flame burns
		Art.glow(self, Vector2(0, -92 if street else -32), 26.0 + 5.0 * sin(_t * 6.0), Color(1.0, 0.75, 0.4, 0.5))
	if street:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture(STREET if lit else STREET_DARK, Vector2(-17, -107))
		if lit:
			Art.glow(self, Vector2(0, -94), 46.0, Color(1.0, 0.7, 0.35, 0.4 + 0.06 * sin(_t * 7.0)))
		return
	var iron := Color(0.3, 0.28, 0.34)
	draw_rect(Rect2(-1, -26, 3, 26), iron)
	draw_rect(Rect2(-5, -3, 11, 3), iron)
	draw_rect(Rect2(-5, -38, 11, 12), iron.darkened(0.3))
	draw_rect(Rect2(-3, -36, 7, 8), Color(1.0, 0.86, 0.5) if lit else Color(0.1, 0.1, 0.14))
	draw_rect(Rect2(-4, -40, 9, 2), iron.lightened(0.2))
	if lit:
		Brazier.draw_flame(self, Vector2(1, -29), 0.5, _t)
