extends Area2D
## A column of fire. First the ground glows as a warning, then the fire rises.

const WARNING := 0.8
const BURN := 0.55

var delay := 0.0
var _age := 0.0
var _sprite: AnimatedSprite2D
var _light: PointLight2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(38, 150)
	cs.shape = shape
	cs.position = Vector2(0, -75)
	add_child(cs)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://resources/anim/fire_column.tres")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.offset = Vector2(-37, -160)
	_sprite.visible = false
	add_child(_sprite)
	_light = Art.make_light(Color(1.0, 0.5, 0.2), 120.0, 0.0)
	_light.position = Vector2(0, -50)
	add_child(_light)


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	var start := delay + WARNING
	if _age < start:
		return
	if not _sprite.visible:
		_sprite.visible = true
		_sprite.play("burn")
		_light.energy = 1.4
		Sound.play("thunder")
	if _age > start + BURN:
		queue_free()
		return
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_damage(1, global_position, false)


func _draw() -> void:
	var k := clampf((_age - delay) / WARNING, 0.0, 1.0)
	if k > 0.0 and not _sprite.visible:
		draw_rect(Rect2(-19, -150, 38, 150), Color(1.0, 0.4, 0.15, 0.05 + 0.1 * k))
		draw_rect(Rect2(-19, -3, 38, 3), Color(1.0, 0.55, 0.2, 0.4 + 0.6 * k))
