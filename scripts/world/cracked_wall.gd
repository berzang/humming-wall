extends StaticBody2D
## A cracked wall that hides a secret. Three sword hits break it for good.

const TILE := 16
const HITS_NEEDED := 3
const CRYSTAL := [preload("res://assets/props/crystal_wall_0.png"), preload("res://assets/props/crystal_wall_1.png"), preload("res://assets/props/crystal_wall_2.png")]

var cells: Array[Vector2i] = []
var boards := false        ## Thick boards over a grave: only a falling weight breaks them (chandelier.gd)
var texture: Texture2D
var crystal := false       ## Crystal: only with the pick of the smith
var _hits := 0
var _shake := 0.0


func _ready() -> void:
	collision_layer = 1 | 4  # world: blocks the way, enemy: the sword can hit it
	collision_mask = 0
	for c in cells:
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(TILE, TILE)
		cs.shape = shape
		cs.position = Vector2(c * TILE) + Vector2(8, 8)
		add_child(cs)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func take_hit(_damage: int, _dir: Vector2) -> void:
	if crystal and not Game.flags.has("pick"):
		_shake = 0.1
		Sound.play("block")
		get_tree().call_group("hud", "show_toast", "Hard as glass. The sword only slides off.", 2.0)
		return
	if boards:
		_shake = 0.1
		Sound.play("hit")
		get_tree().call_group("hud", "show_toast", "Too thick for a blade. Something heavy could break them.", 2.5)
		return
	_hits += 1
	_shake = 0.15
	Sound.play("hit")
	if _hits < HITS_NEEDED:
		return
	smash()


func smash() -> void:
	Sound.play("slam")
	get_tree().call_group("world", "shake", 4.0, 0.3)
	for c in cells:
		get_parent().add_child(_rubble(Vector2(c * TILE) + Vector2(8, 8)))
	(get_parent() as Room).break_wall()
	queue_free()


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake -= delta
		position.x = roundf(randf_range(-1.5, 1.5)) if _shake > 0.0 else 0.0
	queue_redraw()


func _rubble(at: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.amount = 9
	p.lifetime = 0.8
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = Color(0.45, 0.31, 0.2) if boards else Color(0.55, 0.85, 1.0) if crystal else Color(0.36, 0.4, 0.38)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


func _draw() -> void:
	if boards:
		_draw_boards()
		return
	if crystal:
		_draw_crystal()
		return
	var crack := Color(0.02, 0.03, 0.04)
	for c in cells:
		var o := Vector2(c * TILE)
		var tile := Vector2(1 + (c.x + c.y) % 3, 3) * TILE
		draw_texture_rect_region(texture, Rect2(o, Vector2(TILE, TILE)), Rect2(tile, Vector2(TILE, TILE)), Color(1.35, 1.35, 1.35))
		var k := (c.x * 5 + c.y * 3) % 4
		for i in 7 + _hits * 2:  # blocky crack
			var y := i * 2 % 16
			draw_rect(Rect2(o + Vector2(4 + (i * (k + 2) + k) % 8, y), Vector2(2, 2)), crack)


func _draw_boards() -> void:
	var wood := Color(0.42, 0.29, 0.19)
	for i in cells.size():
		var o := Vector2(cells[i] * TILE)
		draw_rect(Rect2(o + Vector2(0, 4), Vector2(16, 12)), Color(0.05, 0.03, 0.04))
		for k in 2:
			var plank := wood.lightened(0.08 * ((i + k) % 3))
			draw_rect(Rect2(o + Vector2(k * 8, -2 + (i * 3 + k) % 3), Vector2(7, 14)), plank)
			draw_rect(Rect2(o + Vector2(k * 8, -2 + (i * 3 + k) % 3), Vector2(7, 1)), plank.lightened(0.25))
			draw_rect(Rect2(o + Vector2(k * 8 + 3, 1 + (i * 3 + k) % 3), Vector2(2, 2)), Color(0.72, 0.72, 0.78))
	var first := Vector2(cells[0] * TILE)
	draw_rect(Rect2(first + Vector2(0, 6), Vector2(cells.size() * TILE, 3)), wood.darkened(0.3))


## Blue crystal that has grown across the way. Somebody is in it.
func _draw_crystal() -> void:
	var area := Rect2(Vector2(cells[0] * TILE), Vector2(TILE, TILE))
	for c in cells:
		area = area.merge(Rect2(Vector2(c * TILE), Vector2(TILE, TILE)))
	draw_texture(CRYSTAL[mini(_hits, 2)], Vector2(area.get_center().x - 20.0 + (roundf(randf_range(-1.0, 1.0)) if _shake > 0.0 else 0.0), area.end.y - 55.0))
	Art.glow(self, area.get_center(), 60.0, Color(0.4, 0.75, 1.0, 0.25))
