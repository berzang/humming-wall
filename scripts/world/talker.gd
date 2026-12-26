extends Interactable
## Somebody of the town who can be talked to. What they say: scripts/story/people.gd.

var who := ""
var _sprite: AnimatedSprite2D


func _ready() -> void:
	prompt_text = Lang.t("Talk to %s") % People.speaker(who)
	super()
	z_index = -1
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://resources/anim/%s.tres" % People.picture(who))
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, -_sprite.sprite_frames.get_frame_texture("idle", 0).get_height() * 0.5)
	add_child(_sprite)
	_sprite.play("idle")


func _process(delta: float) -> void:
	super(delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		_sprite.flip_h = player.global_position.x < global_position.x


func _interact(_player: Player) -> void:
	if who == "smith":
		get_tree().call_group("world", "open_forge", People.lines(who))
		return
	get_tree().call_group("world", "listen", People.speaker(who), People.lines(who))
