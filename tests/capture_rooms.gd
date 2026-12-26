extends SceneTree
## Takes a screenshot of the given rooms.
## Usage: godot --path <project> -s res://tests/capture_rooms.gd -- <output folder> <room[:x,y]> ...

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	for i in 60:
		await physics_frame
	for spec in args.slice(1):
		var parts := spec.split(":")
		world.debug_travel(parts[0])
		if parts.size() > 1:
			var at := parts[1].split(",")
			world.player.global_position = Vector2(float(at[0]) * 16.0 + 8.0, float(at[1]) * 16.0 - 11.0)
			world.player.camera.reset_smoothing()
		for i in 40:
			await physics_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], spec.replace(":", "_")])
	quit()
