extends SceneTree
## Plays the last scene in the throne room. Usage: ... -s res://tests/capture_finale.gd -- <output folder> all|some

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game := root.get_node("Game")
	game.start_room = "courtyard"
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(30)
	var world: Node = current_scene
	for id: String in load("res://scripts/story/memories.gd").ORDER:
		if args[1] == "all" or id in ["warden", "raven"]:
			game.flags["memory:" + id] = true
	game.flags["runa_ring"] = true
	game.flags["met_lenny"] = true
	world.debug_travel("throne")
	await _wait(10)
	for e in get_nodes_in_group("enemy"):
		e.queue_free()
	world.morvath_defeated()
	var shot := 0
	for i in 1500:
		await _wait(1)
		if current_scene != world:
			break
		if world.dialog.visible:
			await _wait(100)
			root.get_texture().get_image().save_png("%s/fin_%s_%02d.png" % [args[0], args[1], shot])
			shot += 1
			for down in [true, false]:
				var ev := InputEventAction.new()
				ev.action = "jump"
				ev.pressed = down
				Input.parse_input_event(ev)
				await process_frame
	print("RESULT %d lines, ending opened: %s" % [shot, current_scene != null and current_scene.has_method("stats_text")])
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame
