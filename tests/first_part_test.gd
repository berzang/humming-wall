extends SceneTree
## The first part of the story from the start to the tunnel: goals, talks, the grave and the end of the part.
## Usage: godot --headless --fixed-fps 60 --path <project> -s res://tests/first_part_test.gd

var _failed := false
var world: Node
var game: Node
var player: Node2D


func _initialize() -> void:
	_run()


func _run() -> void:
	game = root.get_node("Game")
	root.get_node("InputSetup").layout = "keys"
	root.get_node("InputSetup")._apply_defaults()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(40)
	player = world.player
	_check(world.room.id == "forest" and game.current_quest() == "Go home", "the game starts in the wood: go home")
	_check(game.has_arrows() and not game.has_ability("dash"), "he has his bow, but no other skill yet")

	# --- Home ---
	await _through("a")
	_check(world.room.id == "village_street", "the wood leads into the street")
	_check(game.current_quest() == "Find out what happened", "new goal in the street")
	_check(not get_nodes_in_group("enemy").is_empty(), "looters are in the street")
	await _through("b")
	_check(world.room.id == "village_square" and get_nodes_in_group("enemy").is_empty(), "the square is safe")
	world.talk_to_merchant()
	await _wait(3)
	_check(world.dialog.visible, "Lenny tells what happened")
	await _finish_talk()
	_check(world._shop_menu.visible, "then he opens the shop")
	world._shop_menu.close()
	await _wait(3)
	_check(game.current_quest() == "Follow the wagon tracks", "the wagons went to the graveyard")
	var marta := _find("talker.gd")
	marta._interact(player)
	await _wait(3)
	var first: String = world.dialog._text.text
	await _finish_talk()
	marta._interact(player)
	await _wait(3)
	_check(first != "" and world.dialog._text.text != first, "Marta does not repeat herself")
	await _finish_talk()

	# --- The graveyard ---
	await _through("b")
	_check(world.room.id == "graveyard" and game.current_quest() == "Find a way into the castle", "the graveyard: a way in is needed")
	_check(world.room.is_solid(world.room.cell(74, 20)), "the gate of the castle is closed")
	for e in get_nodes_in_group("enemy"):
		e.queue_free()
	player.safe = true
	var boards := _find("cracked_wall.gd")
	for i in 5:
		boards.take_hit(2, Vector2.DOWN)
	await _wait(3)
	_check(not game.flags.has("wall:graveyard"), "the sword does not break the boards")
	player.global_position = Vector2(46 * 16, 22 * 16 - 11)
	player.facing = 1
	await _wait(15)
	Input.action_press("move_right")
	Input.action_press("move_up")
	Input.action_press("bow")
	await _wait(8)
	Input.action_release("bow")
	await _wait(2)
	Input.action_release("move_up")
	Input.action_release("move_right")
	await _wait(110)
	_check(game.flags.has("wall:graveyard"), "an arrow cuts the rope, the iron lamp breaks the boards")
	_check(game.current_quest().begins_with("Bring them home: 0/5"), "the real goal: bring them home")
	player.global_position = Vector2(51 * 16, 24 * 16)
	await _wait(60)
	_check(player.is_on_floor() and player.global_position.y > 24 * 16, "he falls into the grave (row %d)" % int(player.global_position.y / 16))

	# --- The end of the part ---
	player.global_position = Vector2(65.5 * 16, 32 * 16)
	await _wait(80)
	_check(world.room.id == "cells", "the tunnel leads into the dungeon")

	# --- The way back: the looters are gone, the lamps count the people ---
	world.debug_travel("village_street")
	await _wait(50)
	_check(get_nodes_in_group("enemy").is_empty(), "the looters have left the street")
	var lamps: Array = world.room.get_children().filter(func(n: Node) -> bool: return n.has_method("burning"))
	_check(lamps.size() == 5 and not lamps[0].burning(), "five dark lamps")
	game.flags["freed:mila"] = true
	_check(lamps[0].burning() and not lamps[1].burning(), "one lamp burns for each one who comes home")

	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit(1 if _failed else 0)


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
