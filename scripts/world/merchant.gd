extends Interactable
## Lenny, the old trader. The soldiers left him behind. The first talk tells what happened, later he opens the shop.
## His stall has two pictures: what is behind him, and the counter and the awning in front of him.

const BACK := preload("res://assets/props/stall_back.png")
const FRONT := preload("res://assets/props/stall_front.png")


func _ready() -> void:
	prompt_text = "Talk to Lenny"
	zone_size = Vector2(110, 32)
	super()
	z_index = -1
	_prompt.position.y = -104
	var lamp := Art.make_light(Color(1.0, 0.74, 0.42), 130.0, 0.4)
	lamp.position = Vector2(38, -50)
	add_child(lamp)
	_add_picture(BACK)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://resources/anim/oldman.tres")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(2, -37)
	add_child(sprite)
	sprite.play("idle")
	_add_picture(FRONT)
	var sign_text := UiStyle.rich_title(17, 0)
	sign_text.add_theme_color_override("default_color", Color(0.95, 0.82, 0.55))
	sign_text.text = "[center]Lenny[/center]"
	sign_text.size = Vector2(60, 18)
	sign_text.position = Vector2(-30, -17)
	add_child(sign_text)


func _add_picture(texture: Texture2D) -> void:
	var picture := Sprite2D.new()
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.centered = false
	picture.position = Vector2(-60, -84)
	add_child(picture)


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _draw() -> void:
	Art.glow(self, Vector2(38, -50), 30.0 + 2.0 * sin(_t * 6.0), Color(1.0, 0.72, 0.36, 0.4))


func _interact(_player: Player) -> void:
	get_tree().call_group("world", "talk_to_merchant")
