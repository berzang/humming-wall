extends SceneTree
## The ride, picture by picture. Usage: ... -- <folder>

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game := root.get_node("Game")
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	for i in 30:
		await physics_frame
	for who in ["smith", "healer", "fiddler", "archer", "mila"]:
		game.flags["freed:" + who] = true
	game.visited["graveyard"] = true
	world.debug_travel("ice_church")
	for i in 40:
		await physics_frame
	world.player.safe = true
	world.start_ride()
	for i in 30:
		await physics_frame
		if world.dialog.visible:
			world.dialog._close()
	for i in 100:
		await physics_frame
	for i in 12:
		if i == 6:
			Input.action_press("jump")
		for k in 5:
			await physics_frame
		if i in [3, 9]:
			Input.action_press("attack" if i == 3 else "bow")
			await physics_frame
			Input.action_release("attack")
			Input.action_release("bow")
			await physics_frame
			await physics_frame
		await process_frame
		var im := root.get_texture().get_image()
		im.save_png("%s/z_%02d.png" % [args[0], i])
	Input.action_release("jump")
	quit()
