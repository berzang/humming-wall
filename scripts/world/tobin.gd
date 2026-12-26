extends Interactable
## Tobin, Marta's husband, "died in the mine" seven years ago. The crystal has grown over him, but he is still there.

const ALIVE := preload("res://assets/props/tobin.png")
const EMPTY := preload("res://assets/props/tobin_dark.png")

var _gone := 0.0


func _ready() -> void:
	prompt_text = "Listen"
	zone_size = Vector2(60, 40)
	super()
	z_index = -1
	_prompt.position.y = -88
	var light := Art.make_light(Color(0.45, 0.8, 1.0), 130.0, 0.9)
	light.position = Vector2(0, -36)
	add_child(light)
	if Game.flags.has("tobin_crystal"):
		_gone = 1.0


func _interact(_player: Player) -> void:
	if _gone > 0.0:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world.get("_busy") or get_tree().paused:
		return
	_gone = 0.001
	await world.say([
		["", "The crystal has a face. It moves its lips."],
		["Tobin", "...Aren? Little Aren, who stole my apples?"],
		["Aren", "Tobin. They buried you seven years ago."],
		["Tobin", "They hang us on the wall when we are tired. It grows. It is not cold any more. He breathes, and all of us feel it."],
		["Aren", "Who?"],
		["Tobin", "Morvath. He should be dead since my grandfather's time. We are what he lives on."],
		["Tobin", "But we go dark, one after the other. Then he needs new ones. That is why the wagons come."],
		["Tobin", "The old ones hum about a child whose crystal never went dark. She got away from him. Tonight they hum: she is back."],
		["Aren", "A cold hand. All these years she told me it was a cold hand."],
		["Tobin", "I cannot come home. But the piece over my heart is loose. Take it, and make something of it that he will feel."],
		["Tobin", "And tell Marta: good evening."],
	])
	Game.flags["tobin_crystal"] = true
	Game.save_game()
	Sound.play("parry")
	get_tree().call_group("world", "shake", 3.0, 0.4)
	create_tween().tween_property(self, "_gone", 1.0, 1.2)
	get_tree().call_group("hud", "show_toast", "Tobin's crystal. Hob will know what to do with it.", 4.5)


func _process(delta: float) -> void:
	super(delta)
	if _gone > 0.0:
		_prompt.modulate.a = 0.0


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var at := Vector2(-39, -69)
	draw_texture(EMPTY, at)
	if _gone < 1.0:
		draw_texture(ALIVE, at, Color(1, 1, 1, 1.0 - _gone))
	Art.glow(self, Vector2(0, -26), 46.0 + 5.0 * sin(_t * 1.5), Color(0.4, 0.78, 1.0, 0.3 * (1.0 - _gone * 0.8)))
