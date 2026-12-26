extends Area2D
## Buz sarkıtı: oyuncu altından geçerken titrer, sonra düşer. Odaya her girişte yenilenir.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const GRAVITY := 760.0

enum S { HANG, SHAKE, FALL }

var _state := S.HANG
var _timer := 0.0
var _vy := 0.0
var _shot_down := false   ## Falls because of an arrow: hurts enemies, too


func _ready() -> void:
	add_to_group("arrow_target")
	collision_layer = 0
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(6, 14)
	cs.shape = shape
	cs.position = Vector2(0, 9)
	add_child(cs)
	body_entered.connect(func(body: Node2D) -> void:
		if _state != S.FALL:
			return
		if body is Player:
			body.call("take_damage", 1, global_position, false)
			_break()
		elif body is StaticBody2D or body is TileMapLayer:
			_break()
	)


## Is this worth an arrow now? (the bow aims by itself, player.gd)
func wants_arrow() -> bool:
	return _state == S.HANG


func arrow_area() -> Rect2:
	return Rect2(global_position + Vector2(-6, 0), Vector2(12, 20)) if _state != S.FALL else Rect2()


## An arrow knocks it down at once: a trap for those who stand below.
func arrow_hit(_arrow: Node2D) -> bool:
	_state = S.FALL
	_shot_down = true
	return true


func _physics_process(delta: float) -> void:
	match _state:
		S.HANG:
			var player := get_tree().get_first_node_in_group("player") as Node2D
			if player == null:
				return
			var d := player.global_position - global_position
			if absf(d.x) < 26.0 and d.y > 0.0 and d.y < 170.0:
				_state = S.SHAKE
				_timer = 0.38
		S.SHAKE:
			_timer -= delta
			queue_redraw()
			if _timer <= 0.0:
				_state = S.FALL
		S.FALL:
			_vy = minf(_vy + GRAVITY * delta, 420.0)
			position.y += _vy * delta
			if _shot_down:
				for enemy in get_tree().get_nodes_in_group("enemy"):
					if enemy is Enemy and Rect2(global_position + Vector2(-14, -6), Vector2(28, 34)).has_point(enemy.global_position):
						enemy.take_hit(3, Vector2.DOWN)
						_break()
						return
			if position.y > 2000.0:
				queue_free()


func _break() -> void:
	if is_queued_for_deletion():
		return
	var p := CPUParticles2D.new()
	p.position = position + Vector2(0, 12)
	p.one_shot = true
	p.amount = 12
	p.lifetime = 0.4
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	p.color = Color(0.75, 0.94, 1.0, 0.85)
	p.emitting = true
	p.finished.connect(p.queue_free)
	get_parent().call_deferred("add_child", p)
	queue_free()


func _draw() -> void:
	var o := Vector2(randf_range(-1.2, 1.2), 0) if _state == S.SHAKE else Vector2.ZERO
	draw_colored_polygon(PackedVector2Array([o + Vector2(-5, 0), o + Vector2(5, 0), o + Vector2(1, 18)]), Color(0.45, 0.72, 0.9))
	draw_colored_polygon(PackedVector2Array([o + Vector2(-3.5, 0), o + Vector2(0, 0), o + Vector2(0.5, 14)]), Color(0.8, 0.95, 1.0))
