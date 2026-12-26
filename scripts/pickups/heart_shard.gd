extends Area2D
## Heart shard: hidden in secret places. One more heart (in the old rooms: three shards for one heart).

const LAYER_PLAYER := 2
const NEEDED := 3

var key := ""
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = LAYER_PLAYER
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10.0
	cs.shape = shape
	add_child(cs)
	add_child(Art.make_light(Color(1.0, 0.45, 0.55), 60.0, 1.0))
	body_entered.connect(_take)


func _take(body: Node2D) -> void:
	if not body is Player:
		return
	Game.flags[key] = true
	var total := 0
	for flag: String in Game.flags:
		if flag.begins_with("shard:"):
			total += 1
	Sound.play("heal")
	var text := "Heart shard found (%d/%d)" % [(total - 1) % NEEDED + 1, NEEDED]
	if RoomDB.WORLD.has(key.get_slice(":", 1)) or total % NEEDED == 0:
		Game.max_hp += 1
		Game.heal_full()
		text = "One more heart"
	get_tree().call_group("hud", "show_toast", text, 3.5)
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var o := Vector2(0, roundf(sin(_t * 2.5) * 2.0))
	Art.glow(self, o, 20.0, Color(1.0, 0.4, 0.5, 0.5))
	var rows := ["..rr..", ".rwrr.", "rwrrrr", "rrrrr.", ".rrr..", "..r..."]
	for y in rows.size():
		for x in rows[y].length():
			var c: String = rows[y][x]
			if c != ".":
				draw_rect(Rect2(o + Vector2(x * 2 - 6, y * 2 - 6), Vector2(2, 2)), Color(1, 0.8, 0.85) if c == "w" else Color(0.92, 0.2, 0.34))
