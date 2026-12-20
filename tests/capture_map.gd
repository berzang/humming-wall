extends SceneTree
## Bütün odalar gezilmiş gibi haritanın ekran görüntüsünü alır (görsel kontrol için).
## Çalıştırma: Godot.exe --path <proje> -s res://tests/capture_map.gd -- <çıktı_klasörü>


func _initialize() -> void:
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run(world)


func _run(world: Node) -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for i in 30:
		await physics_frame
	var game := root.get_node("Game")
	for id: String in RoomDB.ROOMS:
		if not RoomDB.ROOMS[id].get("hidden", false) and id != "dungeon":
			game.visited[id] = true
	world.map_overlay.open()
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(out + "/harita_tam.png")
	quit()
