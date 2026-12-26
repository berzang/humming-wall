class_name Interactable
extends Node2D
## Oyuncu yanına gelince "[tuş]" ipucu gösteren ve tuşa basınca _interact() çağıran temel sınıf.
## Vagon durağı ve tüccar bundan türer.

const LAYER_PLAYER := 2

var prompt_text := "Interact"
var zone_size := Vector2(40, 32)

var _zone: Area2D
var _prompt: Label
var _player_near := false
var _t := 0.0


func _ready() -> void:
	_zone = Area2D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = LAYER_PLAYER
	_zone.monitorable = false
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = zone_size
	cs.shape = shape
	cs.position = Vector2(0, -zone_size.y * 0.5)
	_zone.add_child(cs)
	add_child(_zone)

	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(160, 14)
	_prompt.position = Vector2(-80, -58)
	_prompt.add_theme_font_size_override("font_size", 13)
	_prompt.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	_prompt.add_theme_constant_override("outline_size", 4)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.modulate.a = 0.0
	add_child(_prompt)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	_prompt.text = "[%s] %s" % [InputSetup.prompt("interact"), Lang.t(prompt_text)]
	var target := 1.0 if _player_near else 0.0
	_prompt.modulate.a = move_toward(_prompt.modulate.a, target, delta * 6.0)


func _physics_process(_delta: float) -> void:
	var player: Player = null
	for body in _zone.get_overlapping_bodies():
		if body is Player:
			player = body as Player
	_player_near = player != null
	if player and player.is_on_floor() and player.input_enabled and not player.aiming and Input.is_action_just_pressed("interact"):
		_interact(player)


func _interact(_player: Player) -> void:
	pass
