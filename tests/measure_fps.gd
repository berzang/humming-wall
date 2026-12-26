extends SceneTree
## Prints how long one frame takes in a few rooms. Usage: godot --path <project> -s res://tests/measure_fps.gd

func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_run()


func _run() -> void:
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for id in ["courtyard", "library", "dungeon", "crystal_mine", "warden_hall"]:
		world.debug_travel(id)
		for i in 40:
			await physics_frame
		var began := Time.get_ticks_usec()
		var worst := 0
		var last := began
		for i in 300:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
		print("%s: average %.2f ms, worst %.2f ms, cpu %.2f gpu %.2f" % [id, (last - began) / 300000.0, worst / 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),
				RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())])
	quit()
