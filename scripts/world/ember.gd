extends Interactable
## Ember, the horse that once carried Aren and Runa to the sea. Talk to her to ride (ride room).

var _sprite: AnimatedSprite2D


func _ready() -> void:
	prompt_text = "Ride Ember"
	zone_size = Vector2(80, 40)
	super()
	_prompt.position.y = -104
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://resources/anim/nightmare.tres")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.offset = Vector2(-76, -95)
	add_child(_sprite)
	_sprite.play("idle")
	var light := Art.make_light(Color(0.3, 0.85, 1.0), 110.0, 1.0)
	light.position = Vector2(0, -40)
	add_child(light)


func _interact(_player: Player) -> void:
	get_tree().call_group("world", "start_ride")
