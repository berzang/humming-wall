extends SceneTree
## Screenshots of the things that react to arrows. Usage: ... -s res://tests/capture_new.gd -- <output folder>

func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var game := root.get_node("Game")
	game.start_room = "corridor"
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(30)
	game.flags["lamps:town_street"] = true
	game.flags["met_lenny"] = true
	for spot: Array in [["corridor", 51, 9, -1], ["sewer", 31, 16, 1], ["crypt", 36, 21, -1], ["frost_garden", 24, 13, 1], ["crystal_gate", 27, 12, -1], ["town_square", 44, 21, 1]]:
		world.debug_travel(spot[0])
		await _wait(20)
		for e in get_nodes_in_group("enemy"):
			e.set_physics_process(false)
		var p: Node2D = world.player
		p.global_position = Vector2(spot[1] * 16 + 8, (spot[2] + 1) * 16 - 11)
		p.facing = spot[3]
		await _wait(150)
		if spot[0] in ["sewer", "frost_garden"]:
			p.carry_flame()
		if spot[0] == "town_square":
			for n in world.room.get_children():
				if n.has_method("running"):
					n._interact(p)
			await _wait(100)
		Input.action_press("bow")
		await _wait(20)
		Input.action_release("bow")
		await _wait(7)
		await process_frame
		root.get_texture().get_image().save_png("%s/n_%s.png" % [out, spot[0]])
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame
