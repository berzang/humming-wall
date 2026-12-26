extends "res://scripts/world/echo.gd"
## Someone who has forgotten something (lost_things.gd). Grey until the memory is back.

var id := ""


const LOOKS := {"horn": "oldman", "toy": "woman", "flower": "bearded"}


func _ready() -> void:
	super()
	prompt_text = "Talk"
	_sprite.sprite_frames = load("res://resources/anim/%s.tres" % LOOKS[id])
	_sprite.offset = Vector2(0, -_sprite.sprite_frames.get_frame_texture("idle", 0).get_height() * 0.5)
	_sprite.play("idle")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/forgotten.gdshader")
	_sprite.material = mat
	_warm_up()
	if LostThings.returned(id):
		_give_shard()


func _warm_up() -> void:
	if LostThings.returned(id):
		create_tween().tween_method(func(v: float) -> void: _sprite.material.set_shader_parameter("grey", v), 1.0, 0.0, 1.5)


## The shard waits here until the player takes it.
func _give_shard() -> void:
	var key := "shard:quest:" + id
	if Game.flags.has(key):
		return
	var shard: Area2D = load("res://scripts/pickups/heart_shard.gd").new()
	shard.key = key
	shard.position = position + Vector2(34, -14)
	get_parent().add_child.call_deferred(shard)


func _interact(_player: Player) -> void:
	var quest: Dictionary = LostThings.ALL[id]
	if LostThings.returned(id):
		get_tree().call_group("world", "listen", "Townsperson", [quest["thanks"][1]])
	elif LostThings.found(id):
		Game.flags["returned:" + id] = true
		_warm_up()
		Sound.play("heal")
		get_tree().call_group("world", "listen", "Townsperson", quest["thanks"])
		_give_shard()
	else:
		get_tree().call_group("world", "listen", "Townsperson", quest["ask"])


## Stands on the ground, unlike the floating echoes.
func _process(delta: float) -> void:
	super(delta)
	_sprite.position.y = 0.0
	_sprite.modulate.a = 1.0
