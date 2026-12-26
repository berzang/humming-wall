extends SceneTree
## Pictures of the end: the talk in the street, the lights, the vows, the dance and the last screen.
## Usage: ... --fixed-fps 60 -s res://tests/capture_home.gd -- <output folder>

func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var game := root.get_node("Game")
	game.start_room = "crystal_throne"
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await _wait(30)
	for who in ["healer", "mila", "smith", "fiddler", "archer"]:
		game.flags["freed:" + who] = true
	game.visited["graveyard"] = true
	for enemy in get_nodes_in_group("enemy"):
		enemy.queue_free()
	world._homecoming()
	var picture := 0
	for i in 5000:
		await _wait(1)
		if not is_instance_valid(world):
			break
		if world.dialog.visible:
			await _wait(50)
			_shot(out, "home_%02d" % picture)
			picture += 1
			for key in [true, false]:
				var press := InputEventAction.new()
				press.action = "jump"
				press.pressed = key
				Input.parse_input_event(press)
				await _wait(2)
			await _wait(4)
		elif i % 90 == 0:
			_shot(out, "home_%02d" % picture)
			picture += 1
	await _wait(260)
	_shot(out, "home_99")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(out: String, file: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, file])
