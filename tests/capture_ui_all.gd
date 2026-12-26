extends SceneTree
## Screenshots of every menu and box. Usage: ... -s res://tests/capture_ui_all.gd -- <output folder>

var out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var game := root.get_node("Game")
	change_scene_to_file("res://scenes/intro.tscn")
	await _wait(10)
	current_scene._show_title()
	await _wait(130)
	await _shot("ui_title")
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(100)
	await _shot("ui_tutorial")
	var world: Node = current_scene
	game.flags["tutorial_done"] = true
	game.flags["met_lenny"] = true
	game.flags["memory:warden"] = true
	game.gold = 150
	world.debug_travel("corridor")
	world.player.safe = true
	world.player.global_position = Vector2(24 * 16, 22 * 16 - 11)
	await _wait(120)
	await _shot("ui_sign")
	world.open_pause()
	await _wait(6)
	await _shot("ui_pause")
	world.pause_menu.close()
	await _wait(3)
	world.open_shop()
	await _wait(6)
	await _shot("ui_shop")
	world._shop_menu.close()
	await _wait(3)
	world.dialog.open("Lenny", ["Morvath took her memories of you and hid them in three places. Bring them back, and she will know you."])
	await _wait(110)
	await _shot("ui_dialog")
	world.dialog._close()
	world.map_overlay.open()
	await _wait(6)
	await _shot("ui_map")
	world.map_overlay.close()
	world.open_keys()
	await _wait(6)
	await _shot("ui_keys")
	world._leaving = true
	world.keys_menu.close()
	world._leaving = false
	await _wait(3)
	world.game_over_menu.open("The Dark Takes You", "Get up, Aren. She is still waiting.", [{"text": "Get Up Again", "enabled": true, "note": "You wake at the last wagon station, with everything you carried."}, {"text": "Rest for Today", "enabled": true}], "Up/Down: select    {ok}: confirm")
	await _wait(6)
	await _shot("ui_over")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _shot(file: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, file])
