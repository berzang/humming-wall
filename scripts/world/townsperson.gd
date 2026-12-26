extends AnimatedSprite2D
## Someone who walks through the town once its lamps are burning again. Stops now and then. Harmless.

const SPEED := 26.0
const RANGE := 110.0

var who := "hatman"
var _home := 0.0
var _dir := 1.0
var _timer := 0.0
var _walking := false


func _ready() -> void:
	sprite_frames = load("res://resources/anim/%s.tres" % who)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	_home = position.x
	offset = Vector2(0, -sprite_frames.get_frame_texture("idle", 0).get_height() * 0.5)
	play("idle")
	_timer = randf_range(0.5, 2.5)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_walking = not _walking
		_timer = randf_range(1.5, 3.5)
		_dir = -signf(position.x - _home) if absf(position.x - _home) > RANGE * 0.6 else [-1.0, 1.0].pick_random()
		play("walk" if _walking else "idle")
	if _walking:
		position.x = clampf(position.x + _dir * SPEED * delta, _home - RANGE, _home + RANGE)
		flip_h = _dir < 0.0
