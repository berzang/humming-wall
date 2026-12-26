extends SceneTree
## Does everything stand where it should? Things have floor under them, enemies stay out of walls and inside the room.
## Usage: godot --headless --fixed-fps 60 --path <project> -s res://tests/fit_test.gd [-- <folder>: close-ups of everything]

const THINGS := ["chest", "captive", "talker", "note", "sign", "station", "lever", "merchant", "tobin", "ember", "home_lamp"]
const WIDE := {"station": 26, "merchant": 40, "captive": 22, "tobin": 30, "ember": 24, "chest": 12}

var _failed := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game := root.get_node("Game")
	var rooms: Dictionary = load("res://scripts/world/rooms.gd").WORLD
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	for i in 20:
		await physics_frame
	world.player.safe = true
	game.bosses["raven"] = true
	for id: String in rooms:
		if id in ["escape", "crystal_throne", "warden_hall"]:
			continue
		world.debug_travel(id)
		for i in 30:
			await physics_frame
		var room: Node = world.room
		var names := []
		for n: Node in room.get_children():
			var kind: String = n.get_script().resource_path.get_file().trim_suffix(".gd") if n.get_script() else ""
			if not kind in THINGS:
				continue
			var half: int = WIDE.get(kind, 6)
			var foot: Vector2 = n.global_position + Vector2(0, 6 if kind == "chest" else 0)
			for dx in [-half, 0, half]:
				var below := Vector2i(floori((foot.x + dx) / 16.0), floori((foot.y + 4) / 16.0))
				var above := Vector2i(floori((foot.x + dx) / 16.0), floori((foot.y - 6) / 16.0))
				var c: String = room.cell(below.x, below.y)
				if not (room.is_solid(c) or c == "-"):
					_bad("%s: %s at %s has no floor at %d" % [id, kind, Vector2i(foot / 16.0), dx])
				if room.is_solid(room.cell(above.x, above.y)):
					_bad("%s: %s at %s stands in a wall at %d" % [id, kind, Vector2i(foot / 16.0), dx])
			names.append([n, kind])
		if args.size() > 0:
			for pair: Array in names:
				world.player.global_position = pair[0].global_position + Vector2(-60, -20)
				for i in 45:
					await physics_frame
				await process_frame
				var at: Vector2 = root.get_final_transform() * pair[0].get_global_transform_with_canvas().origin
				var k: float = root.get_final_transform().get_scale().x
				var im := root.get_texture().get_image()
				var part := Rect2i(Vector2i(at - Vector2(70, 95) * k), Vector2i(Vector2(140, 110) * k)).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
				if part.has_area():
					im.get_region(part).save_png("%s/f_%s_%s_%d.png" % [args[0], id, pair[1], int(pair[0].global_position.x / 16)])
		else:
			for i in 900:  # fifteen seconds of life
				await physics_frame
				if i % 60 != 0:
					continue
				for e: Node2D in get_nodes_in_group("enemy"):
					if e.is_queued_for_deletion() or not e.is_alive():
						continue
					var c := Vector2i(e.global_position / 16.0)
					if not Rect2(Vector2.ZERO, room.size_px()).has_point(e.global_position):
						_bad("%s: %s left the room at %s" % [id, e.get_script().resource_path.get_file(), c])
						e.queue_free()
					elif room.is_solid(room.cell(c.x, c.y)):
						_bad("%s: %s is in a wall at %s" % [id, e.get_script().resource_path.get_file(), c])
						e.queue_free()
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _bad(text: String) -> void:
	_failed = true
	print("  [HATA] ", text)
