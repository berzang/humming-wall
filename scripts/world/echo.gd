extends Interactable
## An echo of someone who was in the castle that night. Listening tells a small part of the story.

var lines: Array = []
var _sprite: AnimatedSprite2D


func _ready() -> void:
	prompt_text = "Listen"
	super()
	z_index = -1
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://resources/anim/echo.tres")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, -26)
	_sprite.modulate = Color(1, 1, 1, 0.6)
	add_child(_sprite)
	_sprite.play("idle")
	var light := Art.make_light(Color(0.6, 0.85, 1.0), 60.0, 0.7)
	light.position = Vector2(0, -26)
	add_child(light)


func _process(delta: float) -> void:
	super(delta)
	_sprite.position.y = roundf(sin(_t * 1.8) * 2.0)
	_sprite.modulate.a = 0.5 + 0.15 * sin(_t * 1.1)


func _interact(_player: Player) -> void:
	get_tree().call_group("world", "listen", "Echo", lines)
