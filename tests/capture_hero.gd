extends SceneTree
## Screenshots of Aren's moves. Usage: ... -s res://tests/capture_hero.gd -- <output folder>

func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var game := root.get_node("Game")
	game.start_room = "town_square"
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(40)
	game.flags["lamps:town_street"] = true
	game.abilities["wall_grip"] = true
	world.debug_travel("town_square")
	var p: Node2D = world.player
	p.global_position = Vector2(20 * 16, 22 * 16 - 11)
	await _wait(150)
	await _shot(out, "h_idle")
	Input.action_press("move_right")
	await _wait(14)
	await _shot(out, "h_run")
	Input.action_press("attack")
	var pictures: Array[Image] = []  # saved afterwards, because saving is slow and would skip frames
	for i in 10:
		await physics_frame
		await process_frame
		pictures.append(root.get_texture().get_image())
	Input.action_release("attack")
	for i in pictures.size():
		pictures[i].save_png("%s/h_attack_%d.png" % [out, i])
	await _wait(14)
	Input.action_press("jump")
	await _wait(12)
	await _shot(out, "h_jump")
	Input.action_release("jump")
	Input.action_release("move_right")
	await _wait(50)
	Input.action_press("bow")
	await _wait(34)
	await _shot(out, "h_bow")
	Input.action_release("bow")
	await _wait(7)
	await _shot(out, "h_arrow")
	await _wait(30)
	Input.action_press("move_up")
	Input.action_press("bow")
	await _wait(12)
	await _shot(out, "h_bow_up")
	Input.action_release("bow")
	await _wait(30)
	await _tap("attack")
	await _shot(out, "h_up")
	Input.action_release("move_up")
	p.global_position = Vector2(59 * 16 - 6, 12 * 16)
	p.velocity = Vector2.ZERO
	Input.action_press("move_right")
	await _wait(26)
	await _shot(out, "h_wall")
	Input.action_release("move_right")
	await _wait(80)
	game.set_hp(1)
	p.take_damage(1, p.global_position + Vector2(9, 0))
	await _wait(46)
	await _shot(out, "h_death")
	quit()


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _shot(out: String, file: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, file])
