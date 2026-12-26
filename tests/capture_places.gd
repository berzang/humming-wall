extends SceneTree
## Screenshots of places. Usage: ... -s res://tests/capture_places.gd -- <output folder> room:x,y ...

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game := root.get_node("Game")
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	for i in 30:
		await physics_frame
	if OS.get_environment("STATE") == "open":  # the grave is open
		game.flags["wall:graveyard"] = true
	if OS.get_environment("STATE") == "everybody":  # as late in the game
		for id in ["smith", "healer", "fiddler", "archer", "mila"]:
			game.flags["freed:" + id] = true
		game.visited["graveyard"] = true
	for spot in args.slice(1):
		var id := spot.get_slice(":", 0)
		var at := spot.get_slice(":", 1).split(",")
		if world.room.id != id:
			world.debug_travel(id)
			for i in 40:
				await physics_frame
		world.player.safe = true
		game.heal_full()
		world.player.global_position = Vector2(int(at[0]) * 16 + 8, (int(at[1]) + 1) * 16 - 11)
		for i in 60:
			await physics_frame
		root.get_texture().get_image().save_png("%s/p_%s_%03d_%s.png" % [args[0], id, int(at[0]), at[1]])
	quit()
