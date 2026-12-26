extends SceneTree
## Screenshots of the signs. Usage: ... -s res://tests/capture_signs.gd -- <output folder>

func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var game := root.get_node("Game")
	game.start_room = "courtyard"
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	for id: String in RoomDB.ROOMS:
		for s: Array in RoomDB.ROOMS[id].get("signs", []):
			world.debug_travel(id)
			for i in 20:
				await physics_frame
			for e in get_nodes_in_group("enemy"):
				e.queue_free()
			world.player.safe = true
			world.player.global_position = Vector2(s[0] * 16 - 50, (s[1] + 1) * 16 - 11)
			for i in 150:
				await physics_frame
			root.get_texture().get_image().save_png("%s/s_%s_%d.png" % [out, id, s[1]])
	quit()
