extends SceneTree
## Arayüz görüntüleri: pencereli çalıştır, -- <klasör>

func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var game := root.get_node("Game")
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _w(60)
	for id in ["heart_1", "sharp_sword", "long_sword"]:
		game.gold = 500
		game.buy(id)
	game.gold = 77
	game.potions = 2
	game.set_hp(4)
	for id in ["tutorial", "market", "courtyard", "corridor", "library", "tower", "cave", "warden_hall"]:
		game.visited[id] = true
	world.debug_travel("courtyard")
	await _w(60)
	world.map_overlay.open()
	await _snap(out, "u1_harita_bolum1")
	world.map_overlay.close()
	for id in ["crystal_gate", "echo_shaft", "frost_garden"]:
		game.visited[id] = true
	world.debug_travel("frost_garden")
	await _w(200)
	await _snap(out, "u2_hud")
	world.map_overlay.open()
	await _snap(out, "u3_harita_bolum2")
	for i in 4:
		world.map_overlay._zoom(1.0 / 1.45)
	await _snap(out, "u4_harita_tum")
	for i in 6:
		world.map_overlay._zoom(1.45)
	await _snap(out, "u5_harita_yakin")
	world.map_overlay.close()
	world.open_pause()
	await _snap(out, "u6_menu")
	world.pause_menu.close()
	world.open_shop()
	await _snap(out, "u7_market")
	quit()


func _w(n: int) -> void:
	for i in n:
		await process_frame


func _snap(out: String, shot: String) -> void:
	await _w(50)
	root.get_texture().get_image().save_png("%s/%s.png" % [out, shot])
