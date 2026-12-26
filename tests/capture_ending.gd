extends SceneTree
## Shows both endings, and that a fallen mini boss really opens its memory.
## Usage: godot --path <project> -s res://tests/capture_ending.gd -- <output folder>

func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var game := root.get_node("Game")
	game.start_room = "chapel"
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(20)
	var boss: Node = get_nodes_in_group("enemy")[0]
	world.player.safe = true
	world.player.global_position = Vector2(31 * 16, 22 * 16 - 11)
	await _wait(20)
	boss.hp = 1
	boss.take_hit(1, Vector2(boss.face, 0))
	await _wait(230)
	print("memory opened: ", world.memory.visible, "  game paused: ", paused)
	await _shot(out, "end_memory")
	world.memory.close()
	await _wait(50)
	print("game goes on: ", not paused)
	world.open_pause()
	await _wait(5)
	await _shot(out, "end_pause")
	world.pause_menu.close()
	world.queue_free()
	await _wait(3)
	for id: String in ["", "all"]:
		if id == "all":
			for m: String in load("res://scripts/story/memories.gd").ORDER:
				game.flags["memory:" + m] = true
		var ending: Node = load("res://scenes/ending.tscn").instantiate()
		root.add_child(ending)
		await _wait(300)
		await _shot(out, "end_true" if id == "all" else "end_first")
		ending.queue_free()
		await _wait(3)
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _shot(out: String, file: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, file])
