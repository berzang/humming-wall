extends SceneTree
## Screenshots of the last fight: the scenes between the phases and every attack.
## Usage: godot --path <project> -s res://tests/capture_king.gd -- <output folder> <phase 1, 2 or 3>

const ATTACKS := {1: {"sweep": [50, 34], "shards": [60, 45], "behind": [40]}, 2: {"columns": [40, 25], "rain": [40, 25], "down": [70, 70]},
	3: {"wheels": [70], "chase": [70, 24], "ring": [60, 40], "triple": [45, 20]}}

var out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var phase := int(OS.get_cmdline_user_args()[1])
	var game := root.get_node("Game")
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(20)
	for who in ["smith", "healer", "fiddler", "archer", "mila"]:
		game.flags["freed:" + who] = true
	for id in ["village_street", "castle_tower"]:
		game.visited[id] = true
	game.flags["met_lenny"] = true
	if phase > 1 or OS.get_environment("SEEN") != "":  # without the first talk
		game.flags["morvath_woke"] = true
	world.debug_travel("crystal_throne")
	await _wait(150)
	var player = world.player
	player.safe = true
	var boss: Node = get_nodes_in_group("boss")[0]
	player.global_position = Vector2(540, 341)
	for i in 5:
		await _wait(24)
		if phase == 1:
			await _shot("k1_wake_%d" % i)
	while world.dialog.visible:
		world.dialog._close()
		await _wait(2)
	await _wait(140)
	for p in range(2, phase + 1):
		boss._stagger(1.0)
		boss.take_hit(500, Vector2.RIGHT)
		for i in 60:
			if not world._in_scene:
				break
			await _wait(26)
			if p == phase:
				await _shot("k%d_scene_%02d" % [p, i])
	for attack: String in ATTACKS[phase]:
		player.global_position = Vector2(470, 341)
		boss._figure.modulate.a = 1.0
		boss.collision_layer = 4
		boss._set_body(false)
		if phase != 2:
			boss.position = Vector2(384, 324)
		boss._last = ""
		boss._steps = {"sweep": boss._stroke.bind(0.6, 60.0), "shards": boss._throw_shards.bind(3), "behind": boss._appear_behind, "columns": boss._columns, "rain": boss._rain,
				"down": boss._come_down, "wheels": boss._race.bind([0.85, 0.5]), "chase": boss._chase, "ring": boss._ring, "triple": boss._stroke.bind(0.5, 70.0)}[attack].call()
		boss._timer = 0.0
		var times: Array = ATTACKS[phase][attack]
		for i in times.size():
			await _wait(times[i])
			await _shot("k%d_%s_%d" % [phase, attack, i])
	if phase == 3:
		var lamp: Node = get_nodes_in_group("cage")[0]
		lamp._swing = 3.0
		boss._steps = [[boss._nothing, 5.0]]
		boss.position = Vector2(lamp._light_x, 324)
		await _wait(30)
		await _shot("k3_light")
		boss.hp = 1
		boss.take_hit(5, Vector2.RIGHT)
		for i in 5:
			await _wait(40)
			await _shot("k4_death_%d" % i)
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _shot(file: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, file])
