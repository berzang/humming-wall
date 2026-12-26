extends Interactable
## Opens the gate of this room.

const UP := preload("res://assets/props/lever_up.png")
const DOWN := preload("res://assets/props/lever_down.png")

var _angle := -0.7


func _ready() -> void:
	prompt_text = "Pull the lever"
	super()
	if Game.flags.has("gate:" + (get_parent() as Room).id):
		_angle = 0.7


func _process(delta: float) -> void:
	super(delta)
	if _angle > 0.0:
		_prompt.modulate.a = 0.0


func _interact(_player: Player) -> void:
	if _angle > 0.0:
		return
	create_tween().tween_property(self, "_angle", 0.7, 0.25)
	(get_parent() as Room).open_gate()


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture(DOWN if _angle > 0.0 else UP, Vector2(-18, -29))
