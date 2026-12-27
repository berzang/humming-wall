extends Enemy
## Small spirit summoned by the Shadow Warden. Slowly chases the player through walls. One hit destroys it.

const FRAMES := preload("res://resources/anim/spirit.tres")
const SPEED := 82.0
const TURN := 150.0      ## Low turning speed: the player can dodge it
const LIFETIME := 9.0

var _sprite: AnimatedSprite2D
var _age := 0.0


func _init() -> void:
	max_hp = 1
	contact_damage = 1
	gold_drop = 0
	eye_color = Color(1.0, 0.3, 0.4)


func _ready() -> void:
	super()
	add_to_group("spirit")
	collision_mask = 0
	collision_layer = 0  # harmless while it appears
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 8.0
	cs.shape = shape
	add_child(cs)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FRAMES
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(2, 2)
	_sprite.offset = Vector2(1, -5)
	var mat := ShaderMaterial.new()
	mat.shader = BOSS_SHADER
	mat.set_shader_parameter("outline", Color(1.0, 0.3, 0.5))
	_sprite.material = mat
	add_child(_sprite)
	_sprite.play("appear")
	_sprite.animation_finished.connect(func() -> void:
		if _sprite.animation == "appear":
			_sprite.play("idle")
			collision_layer = LAYER_ENEMY
		elif _sprite.animation == "death":
			queue_free())


func _physics_process(delta: float) -> void:
	_tick(delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not _alive or player == null or _sprite.animation != "idle":
		return
	_age += delta
	var goal := (player.global_position - global_position).normalized() * SPEED
	velocity = velocity.move_toward(goal, TURN * delta)
	move_and_slide()
	if _age > LIFETIME:
		vanish()


func _die() -> void:
	vanish()


func vanish() -> void:
	_alive = false
	set_deferred("collision_layer", 0)
	_sprite.play("death")


## It floats through everything.
func is_solid() -> bool:
	return false
