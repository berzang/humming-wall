extends Area2D
## Anahtar parçası: hepsi toplanınca o bölümün mühürlü kapısı açılır (Game.KEYS). Bir kez alınır.

const LAYER_PLAYER := 2
var chapter := 1
var room_id := ""
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = LAYER_PLAYER
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	cs.shape = shape
	add_child(cs)
	add_child(Art.make_light(Game.KEYS[chapter]["color"], 70.0, 1.1))
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			Sound.play("heal")
			get_tree().call_group("hud", "show_toast", Game.collect_piece(chapter, room_id), 4.5)
			queue_free()
	)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var o := Vector2(0, sin(_t * 2.5) * 2.0)
	var c: Color = Game.KEYS[chapter]["color"]
	Art.glow(self, o, 20.0, Color(c, 0.5))
	draw_arc(o + Vector2(0, -4), 3.5, 0, TAU, 16, c, 1.6)
	draw_line(o + Vector2(0, -0.5), o + Vector2(0, 8), c, 1.6)
	draw_line(o + Vector2(0, 5), o + Vector2(3, 5), c, 1.4)
	draw_line(o + Vector2(0, 7.5), o + Vector2(2.5, 7.5), c, 1.4)
