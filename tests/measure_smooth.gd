extends SceneTree
## Measures how evenly the hero moves on a 75 Hz screen. Even steps = smooth.
## Usage: godot --fixed-fps 75 --path <project> -s res://tests/measure_smooth.gd -- on|off

func _initialize() -> void:
	physics_interpolation = OS.get_cmdline_user_args()[0] == "on"
	_run()


func _run() -> void:
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	for i in 60:
		await physics_frame
	world.debug_travel("corridor")
	for i in 40:
		await physics_frame
	for e in get_nodes_in_group("enemy"):
		e.queue_free()
	# A red mark on the hero and a camera that stands still: the picture itself shows where he is.
	var mark := ColorRect.new()
	mark.color = Color(1, 0, 0)
	mark.size = Vector2(6, 6)
	mark.position = Vector2(-3, -60)
	mark.light_mask = 0
	world.player.add_child(mark)
	world.player.camera.enabled = false
	for c in world.room.get_children():
		if c is CanvasModulate:
			c.queue_free()
	world.player.global_position = Vector2(40, 341)
	world.player.reset_physics_interpolation()
	Input.action_press("move_right")
	for i in 14:
		await physics_frame
	var steps: Array[float] = []
	var last := -1.0
	for i in 40:
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		var x := _find_red(picture)
		if last >= 0.0 and x >= 0.0:
			steps.append(x - last)
		last = x
	var mean := 0.0
	for s in steps:
		mean += s / steps.size()
	var frozen := steps.filter(func(s: float) -> bool: return s < mean * 0.25).size()
	print("RESULT frames without movement: %d of %d, average step %.1f screen px, smallest %.1f, largest %.1f" % [
			frozen, steps.size(), mean, steps.min(), steps.max()])
	quit()


func _find_red(picture: Image) -> float:
	for y in range(picture.get_height() / 2, picture.get_height(), 6):
		for x in range(0, picture.get_width(), 2):
			var c := picture.get_pixel(x, y)
			if c.r > 0.85 and c.g < 0.12 and c.b < 0.12:
				return x
	return -1.0
