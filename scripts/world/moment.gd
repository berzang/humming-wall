extends Node2D
## Something that belongs to a place: a key hint that floats there, or a thought Aren has when he comes by (once).

var width := 100.0       ## Pixels in which it can be seen
var hint := ""           ## Text with {action} for the keys
var thought := ""
var flag := ""           ## Remembers that the thought was shown
var _label: Label


func _ready() -> void:
	z_index = 3
	if hint == "":
		return
	_label = Label.new()
	_label.size = Vector2(460, 20)
	_label.position = Vector2(-230, -76)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", UiStyle.LAMP)
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", UiStyle.INK)
	_label.modulate.a = 0.0
	add_child(_label)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var near := absf(player.global_position.x - global_position.x) < width * 0.5 and absf(player.global_position.y - global_position.y) < 100.0
	if _label:
		var keys := {}
		for action: String in InputSetup.ACTIONS:
			keys[action] = "[%s]" % InputSetup.prompt(action)
		keys["aim"] = Lang.t("the mouse aims" if InputSetup.mouse_aim() else "it finds the target")
		_label.text = Lang.t(hint).format(keys)
		_label.modulate.a = move_toward(_label.modulate.a, 1.0 if near else 0.0, delta * 4.0)
	elif near and not Game.flags.has(flag) and player.input_enabled:
		Game.flags[flag] = true
		get_tree().call_group("hud", "show_toast", thought, 4.0)
		queue_free()
