extends SceneTree
## The dungeon: two people are freed, the Warden falls, and the way to the mine ends the part.
## Usage: godot --headless --fixed-fps 60 --path <project> -s res://tests/second_part_test.gd [-- <output folder>]

var _failed := false
var world: Node
var game: Node
var player: Node2D
var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	_run()


func _run() -> void:
	game = root.get_node("Game")
	game.start_room = "cells"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(40)
	player = world.player
	player.safe = true
	for flag in ["met_lenny", "wall:graveyard"]:
		game.flags[flag] = true
	for id in ["forest", "village_street", "village_square", "graveyard", "cells"]:
		game.visited[id] = true

	# --- Wenna behind the gate ---
	_check(world.room.is_solid(world.room.cell(14, 24)), "the cell is closed")
	player.global_position = Vector2(22.5 * 16, 19 * 16 - 11)
	await _wait(20)
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(60)
	_check(not world.room.is_solid(world.room.cell(14, 24)), "the lever opens it")
	await _free("healer", Vector2(9 * 16, 26 * 16 - 11))
	_check(game.max_potions() == 3, "Wenna makes room for one more tonic")

	# --- Mila on the ledge ---
	await _through("b")
	_check(world.room.id == "sorting_hall" and game.respawn_room == "sorting_hall", "the wagons of the Sorting Hall are a resting place")
	await _free("mila", Vector2(52 * 16, 9 * 16 - 11))
	_check(game.current_quest() == "Bring them home: 2/5", "two of five are free")

	# --- They are home ---
	world.debug_travel("village_square")
	await _wait(50)
	var talkers: Array = world.room.get_children().filter(func(n: Node) -> bool: return n.get_script() and n.get_script().resource_path.ends_with("talker.gd"))
	_check(talkers.size() == 3, "Marta, Wenna and Mila are in the square (%d)" % talkers.size())
	await _shot("d3_home")
	world.debug_travel("village_street")
	await _wait(50)
	var burning: Array = world.room.get_children().filter(func(n: Node) -> bool: return n.has_method("burning") and n.burning())
	_check(burning.size() == 2, "two lamps burn in the street")
	await _shot("d4_lamps")

	# --- The Warden ---
	world.debug_travel("warden_hall")
	await _wait(40)
	var boss: Node = get_nodes_in_group("boss")[0]
	player.global_position = Vector2(20 * 16, 22 * 16 - 11)
	await _wait(260)
	boss.hp = 1
	for i in 200:
		if not is_instance_valid(boss) or not boss.is_alive():
			break
		boss.take_hit(5, Vector2.RIGHT)
		await _wait(2)
	await _wait(320)
	_check(game.bosses.has("warden") and game.has_ability("dash"), "the Warden falls, his cloak gives the dash")
	_check(not world.memory.visible and not game.flags.has("memory:warden"), "no memory scene of the old story")
	await _through("b")
	_check(world.room.id == "mine_shaft", "the way goes on into the mine")
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit(1 if _failed else 0)


func _free(who: String, at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	await _wait(20)
	var captive: Node = null
	for n in world.room.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with("captive.gd"):
			captive = n
	await _shot("d1_" + who)
	for i in 3:
		player.facing = 1 if captive.global_position.x > player.global_position.x else -1
		Input.action_press("attack")
		await _wait(3)
		Input.action_release("attack")
		await _wait(20)
	_check(game.flags.has("freed:" + who), "three strokes free " + who)
	await _wait(60)
	_check(world.dialog.visible, who + " says what happened")
	await _shot("d2_" + who)
	await _finish_talk()
	await _wait(130)


func _shot(file: String) -> void:
	if _out != "":
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [_out, file])


func _through(letter: String) -> void:
	var r: Rect2 = world.room.doors[letter]["rect"]
	player.global_position = r.get_center()
	await _wait(60)


func _finish_talk() -> void:
	for i in 40:
		if not world.dialog.visible:
			return
		var ev := InputEventAction.new()
		ev.action = "jump"
		ev.pressed = true
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
		ev = InputEventAction.new()
		ev.action = "jump"
		Input.parse_input_event(ev)
		await process_frame


func _find(file: String) -> Node:
	for n in world.room.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with(file):
			return n
	return null


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, msg: String) -> void:
	print("  [%s] %s" % ["OK" if ok else "HATA", msg])
	if not ok:
		_failed = true
