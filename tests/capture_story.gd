extends SceneTree
## Screenshots of the memories, mini bosses, raven and Morvath's true face.
## Usage: godot --path <project> -s res://tests/capture_story.gd -- <output folder> <part 1-3>

var world: Node
var game: Node
var out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	game = root.get_node("Game")
	game.start_room = "courtyard"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(20)
	game.flags["seen_raven"] = true
	game.flags["morvath_met"] = true
	match args[1]:
		"1":
			for id: String in load("res://scripts/story/memories.gd").ORDER:
				world.memory.show_memory(id)
				await _wait(75)
				await _shot("mem_" + id)
				world.memory.close()
				await _wait(50)
		"2":
			await _boss("chapel", 38, "bram", [[1, 0.4, 14], [2, 0.3, 5]])
			await _boss("beacon", 15, "beacon", [[1, 0.1, 14], [3, 1.5, 55]])
		"3":
			await _boss("raven_aerie", 30, "raven", [[2, 1.0, 20], [5, 0.5, 14]])
			world.debug_travel("throne")
			await _wait(4)
			var m: Node2D = _enemy()
			world.player.safe = true
			world.player.global_position = Vector2(500, 341)
			await _wait(80)
			await _shot("mor_1")
			m._phase = 2
			m.hp = m.max_hp / 3 + 1
			m._state = 2
			m.take_hit(1, Vector2.RIGHT)
			await _wait(45)
			await _shot("mor_2")
			world.debug_travel("market")
			await _wait(50)
			world.player.global_position = Vector2(-0.0 + 24 * 16, 36 * 16 - 11)
			world.player.camera.reset_smoothing()
			await _wait(130)
			await _shot("lenny")
	quit()


func _boss(room: String, x: int, id: String, moments: Array) -> void:
	world.debug_travel(room)
	await _wait(4)
	var b: Node2D = _enemy()
	world.player.safe = true
	world.player.global_position = Vector2(x * 16 - 110, 22 * 16 - 11)
	world.player.camera.reset_smoothing()
	await _wait(75)
	await _shot(id + "_0")
	await _wait(60)
	for i in moments.size():
		if is_instance_valid(b):
			world.player.global_position = Vector2(clampf(b.global_position.x - 90, 40, 700), 22 * 16 - 11)
			await _wait(3)
			if id == "beacon" and moments[i][0] == 3:
				b._raise_columns(world.player)
			b._go(moments[i][0], moments[i][1])
			await _wait(moments[i][2])
			await _shot("%s_%d" % [id, i + 1])
			await _wait(20)


func _enemy() -> Node2D:
	return get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e.max_hp > 20 and not e.is_queued_for_deletion())[0]


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _shot(file: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, file])
