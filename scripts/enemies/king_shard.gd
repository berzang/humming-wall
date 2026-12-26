extends "res://scripts/enemies/projectile.gd"
## A crystal that hangs over the god-king, turns to the player and shoots off when its time has come.

const PICTURE := preload("res://assets/bosses/king_shard.png")

var king: Node2D
var place := Vector2.ZERO    ## Where it hangs, seen from him
var delay := 1.0
var speed := 200.0
var _angle := PI * 0.5
var _flying := false


func _ready() -> void:
	super()
	tint = Color(0.5, 0.85, 1.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	if _flying:
		super(delta)
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or not is_instance_valid(king):
		pop()
		return
	delay -= delta
	_age += delta
	position = king.position + place + Vector2(0, sin(_age * 5.0 + place.x) * 2.0)
	_angle = rotate_toward(_angle, (player.global_position - global_position).angle(), 7.0 * delta)
	if delay <= 0.0:
		_flying = true
		_age = 0.0
		velocity = Vector2.from_angle((player.global_position - global_position).angle()) * speed
		_angle = velocity.angle()
		Sound.play("bow_shot")
	queue_redraw()


func _draw() -> void:
	var shown := minf(_age * 4.0, 1.0) if not _flying else 1.0
	if not _flying and delay < 0.3:  # it is about to fly
		Art.glow(self, Vector2.ZERO, 20.0, Color(0.8, 0.95, 1.0, 0.8))
	draw_set_transform(Vector2.ZERO, _angle, Vector2(shown, shown))
	draw_texture(PICTURE, Vector2(-14, -6))
