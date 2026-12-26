extends Area2D
## The thing a townsperson has lost (lost_things.gd).

const PICTURES := {
	"horn": ["......gg", ".....ggg", "gg..ggw.", ".gggggw.", "..gggg..", "...gg..."],
	"toy": [".bb.....", "bbbb....", ".bbbbbbb", "..bbbbbb", "..b.b.bb", ".www.www"],
	"flower": ["..rr....", ".ryyr...", "..rr....", "...g.gg.", "...ggg..", "...g...."],
}
const COLORS := {"g": Color(0.78, 0.6, 0.3), "w": Color(0.95, 0.9, 0.75), "b": Color(0.62, 0.4, 0.24), "r": Color(0.9, 0.45, 0.55), "y": Color(1.0, 0.9, 0.5)}

var id := ""
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 12.0
	cs.shape = shape
	add_child(cs)
	add_child(Art.make_light(Color(1.0, 0.85, 0.6), 60.0, 1.0))
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			Game.flags["thing:" + id] = true
			Sound.play("heal")
			get_tree().call_group("hud", "show_toast", "%s. Someone must be missing this." % LostThings.ALL[id]["thing"], 3.5)
			queue_free())


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var o := Vector2(-8, roundf(-6 + sin(_t * 2.5) * 2.0))
	Art.glow(self, Vector2.ZERO, 20.0, Color(1.0, 0.85, 0.5, 0.45))
	var rows: Array = PICTURES[id]
	for y in rows.size():
		for x in rows[y].length():
			if COLORS.has(rows[y][x]):
				draw_rect(Rect2(o + Vector2(x * 2, y * 2), Vector2(2, 2)), COLORS[rows[y][x]])
