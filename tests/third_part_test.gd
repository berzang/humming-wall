extends "res://tests/second_part_test.gd"
## The mine, the escape, the castle and the end, played with key presses where it matters.
## Usage: godot --headless --fixed-fps 60 --path <project> -s res://tests/third_part_test.gd [-- <output folder>]


func _run() -> void:
	game = root.get_node("Game")
	game.start_room = "warden_hall"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(40)
	player = world.player
	player.safe = true
	for flag in ["met_lenny", "wall:graveyard", "freed:healer", "freed:mila"]:
		game.flags[flag] = true
	for id in ["forest", "village_street", "village_square", "graveyard", "cells", "sorting_hall", "warden_hall"]:
		game.visited[id] = true
	game.bosses["warden"] = true
	game.abilities["dash"] = true
	var args := OS.get_cmdline_user_args()
	var from := int(args[1]) if args.size() > 1 else 0  # starts later: for screenshots in parts
	var to := int(args[2]) if args.size() > 2 else 9
	if from <= 0:
		await _part_0()
	if from <= 1 and to >= 1:
		await _part_1()
	if from <= 2 and to >= 2:
		await _part_2()
	if from <= 3 and to >= 3:
		await _part_3()
	if from <= 4 and to >= 4:
		await _part_4()
	if to >= 5:
		await _part_5()
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit(1 if _failed else 0)


func _part_0() -> void:
	# --- Hob: his pick breaks crystal ---
	world.debug_travel("mine_shaft")
	await _wait(40)
	var wall := _script("cracked_wall.gd")
	for i in 4:
		wall.take_hit(5, Vector2.RIGHT)
		await _wait(2)
	_check(world.room.is_solid(world.room.cell(48, 28)), "a sword does not break crystal")
	await _free("smith", Vector2(9 * 16, 30 * 16 - 11))
	_check(game.has_ability("wall_grip") and game.flags.has("pick"), "Hob gives his pick")
	for i in 4:
		if is_instance_valid(wall):
			wall.take_hit(1, Vector2.RIGHT)
		await _wait(2)
	_check(not world.room.is_solid(world.room.cell(48, 28)), "the pick breaks it")


func _part_1() -> void:
	game.flags["freed:smith"] = true
	game.flags["pick"] = true
	game.abilities["wall_grip"] = true
	if world.room.id != "mine_shaft":
		world.debug_travel("mine_shaft")
	game.flags["wall:mine_shaft"] = true
	# --- The gallery: up between the walls with real keys ---
	await _through("b")
	_check(world.room.id == "mine_gallery", "the gallery")
	player.global_position = Vector2(27.5 * 16, 29 * 16 - 11)
	await _wait(20)
	var side := "move_left"
	for i in 900:
		if player.global_position.y < 15 * 16 and player.global_position.x > 30 * 16 and player.is_on_floor():
			break
		if player.is_on_floor():
			await _tap("jump", side)
		elif player._wall_side != 0.0:
			Input.action_release(side)
			side = "move_right" if player._wall_side < 0.0 else "move_left"
			Input.action_press("jump")
			await _wait(1)
			Input.action_press(side)
			await _wait(14)
			Input.action_release("jump")
		Input.action_press(side)
		if i == 120:
			await _shot("t0_climb")
		await _wait(1)
	Input.action_release(side)
	Input.action_release("jump")
	_check(player.global_position.y < 15 * 16 and player.global_position.x > 30 * 16, "wall jumps lead up to the ledge (%d, %d)" % [player.global_position.x / 16, player.global_position.y / 16])
	world.debug_travel("mine_gallery")
	await _wait(40)
	await _free("fiddler", Vector2(42 * 16, 15 * 16 - 11))


func _part_2() -> void:
	game.flags["freed:smith"] = true
	game.flags["freed:fiddler"] = true
	game.flags["pick"] = true
	game.abilities["wall_grip"] = true
	if world.room.id != "mine_gallery":
		world.debug_travel("mine_gallery")
		await _wait(40)
	# --- The wall: Tobin and Bram ---
	await _through("b")
	_check(world.room.id == "mine_wall" and game.respawn_room == "mine_wall", "the last wagon before the church")
	player.global_position = Vector2(19 * 16, 22 * 16 - 11)
	await _wait(30)
	await _shot("t1_tobin")
	await _interact()
	_check(world.dialog.visible, "Tobin speaks")
	await _finish_talk()
	await _wait(20)
	_check(game.flags.has("tobin_crystal"), "Tobin gives a piece of his crystal")
	player.global_position = Vector2(55 * 16, 22 * 16 - 11)
	await _wait(30)
	await _shot("t2_bram")
	await _interact()
	_check(world.dialog.visible, "Bram talks")
	await _finish_talk()

	# --- The forge ---
	world.debug_travel("village_square")
	await _wait(40)
	await _shot("t3_town")
	game.gold = 400
	player.global_position = Vector2(13.5 * 16, 22 * 16 - 11)
	await _wait(30)
	await _interact()
	await _finish_talk()
	await _wait(30)
	_check(world._shop_menu.visible and world._wares().size() == 2, "Hob opens his forge")
	await _shot("t4_forge")
	for i in 2:
		world._on_shop_chosen(i)
	_check(game.sword_damage() == 3 and game.gold == 160, "both blades: damage %d" % game.sword_damage())
	world._shop_menu.close()
	await _wait(10)


func _part_3() -> void:
	game.flags["freed:smith"] = true
	game.flags["freed:fiddler"] = true
	# --- The Raven and the escape ---
	world.debug_travel("ice_church")
	await _wait(40)
	_check(_script("ember.gd") == null, "Ember is not there yet")
	var boss: Node = get_nodes_in_group("boss")[0]
	player.global_position = Vector2(20 * 16, 22 * 16 - 11)
	await _wait(200)
	await _shot("t5_raven")
	await _kill(boss)
	await _wait(200)
	_check(game.bosses.has("raven") and not game.has_ability("double_jump"), "the Raven falls")
	var ember := _script("ember.gd")
	_check(ember != null, "Ember waits behind the altar")
	player.global_position = Vector2(41 * 16, 22 * 16 - 11)
	await _wait(200)
	await _shot("t6_ember")
	await _interact()
	_check(world.dialog.visible, "Bram holds the gate")
	await _finish_talk()
	await _wait(50)
	_check(world.room.id == "escape" and player.riding, "the ride begins")
	player.safe = false
	game.max_hp = 6
	game.heal_full()
	var hold := 0
	for i in 60 * 60:
		await physics_frame
		if world.room.id != "escape" or player.is_dead():
			break
		if i in [200, 700]:
			await _shot("t7_ride_%d" % i)
		if player.is_on_floor() and _danger():
			hold = 30
		hold -= 1
		if hold > 0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
	Input.action_release("jump")
	_check(world.room.id == "castle_tower" and not player.riding, "out of the mine with %d of 6 hearts" % game.hp)
	player.safe = true
	await _wait(60)
	await _shot("t8_tower")


func _part_4() -> void:
	if world.room.id != "castle_tower":
		game.bosses["raven"] = true
		world.debug_travel("castle_tower")
		await _wait(40)
	# --- The tower and the way home ---
	await _free("archer", Vector2(28 * 16, 17 * 16 - 11))
	_check(game.max_arrows() == 10 and player._full_draw() < 0.35, "Edda: more arrows, a faster bow")
	_check(game.current_quest() == "Find Runa", "the goal is Runa")
	await _through("a")
	_check(world.room.id == "graveyard", "the front gate leads to the graveyard")
	player.global_position = Vector2(79.5 * 16, 22 * 16 - 11)
	await _wait(20)
	await _interact()
	await _wait(60)
	_check(not world.room.is_solid(world.room.cell(74, 20)), "the gate opens from the inside")
	world.debug_travel("warden_hall")
	await _wait(40)
	await _through("b")
	_check(world.room.id == "warden_hall", "the mine is closed for good")


func _part_5() -> void:
	for who in ["smith", "fiddler", "archer"]:
		game.flags["freed:" + who] = true
	game.flags["tobin_crystal"] = true
	# --- Morvath and the end ---
	world.debug_travel("crystal_throne")
	await _wait(40)
	var boss: Node = get_nodes_in_group("boss")[0]
	_check(boss.max_hp == 180, "everybody who is free makes him weaker (%d)" % boss.max_hp)
	await _shot("t9_throne")
	player.global_position = Vector2(34 * 16, 22 * 16 - 11)
	for i in 400:  # he wakes up first
		await _wait(1)
		if world.dialog.visible:
			break
	_check(world.dialog.visible, "Morvath wakes up and speaks")
	await _finish_talk()
	await _wait(150)
	_check(player.input_enabled and boss._state == 1, "then the fight begins")
	await _shot("t10_morvath")
	for phase in [2, 3]:
		var before := int(boss.hp)
		boss._stagger(1.0)
		boss.take_hit(500, Vector2.RIGHT)
		_check(boss.hp == ceili(boss.max_hp * (4 - phase) / 3.0) and boss.hp < before, "no phase can be skipped (%d)" % boss.hp)
		_check(world._in_scene, "a scene shows the change")
		await _wait(150)
		await _shot("t11_scene_%d" % phase)
		for i in 900:
			await _wait(1)
			if not world._in_scene:
				break
		_check(boss._phase == phase and player.input_enabled, "phase %d" % phase)
		await _wait(200)
		await _shot("t11_phase%d" % phase)
	boss._stagger(1.0)
	await _kill(boss)
	for i in 900:
		await _wait(1)
		if world.dialog.visible:
			break
	await _wait(60)
	await _shot("t12_free")
	await _finish_talk()
	for i in 900:
		await _wait(1)
		if world.room.id == "village_street" and world.dialog.visible:
			break
	_check(world.room.id == "village_street" and game.flags.has("home"), "they are home")
	await _wait(60)
	await _shot("t13_home")
	await _finish_talk()
	await _wait(280)
	await _shot("t14_lights")
	for i in 300:
		await _wait(1)
		if world.dialog.visible:
			break
	await _finish_talk()
	for i in 300:
		await _wait(1)
		if world.dialog.visible:
			break
	_check(world.dialog.visible, "the vows under the arch")
	await _wait(40)
	await _shot("t15_vows")
	await _finish_talk()
	await _wait(110)
	await _shot("t16_dance")
	_changed = false
	for i in 700:
		await process_frame
		if current_scene and current_scene.scene_file_path.ends_with("ending.tscn"):
			_changed = true
			break
	_check(_changed, "the last screen")
	world.queue_free()  # here the test holds the world, in the game it is gone
	await _wait(300)
	await _shot("t15_end")


var _changed := false


func _script(file: String) -> Node:
	for n in world.room.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with("/" + file) and not n.is_queued_for_deletion():
			return n
	return null


func _kill(boss: Node) -> void:
	boss.hp = 1
	for i in 400:
		if not is_instance_valid(boss) or not boss.is_alive():
			break
		boss.take_hit(5, Vector2.RIGHT)
		await _wait(2)


func _interact() -> void:
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(12)


func _tap(action: String, with: String) -> void:
	Input.action_press(with)
	Input.action_press(action)
	await _wait(16)
	Input.action_release(action)


## The road ahead: pit, spikes, step or flying enemy (as in ride_test.gd)
func _danger() -> bool:
	var room: Node = world.room
	var at := Vector2i((player.global_position + Vector2(0, 8)) / 16.0)
	for i in [1, 2]:
		if room.cell(at.x + i, at.y) in ["#", "^"] or not room.cell(at.x + i, at.y + 1) == "#":
			if room.cell(at.x + i, at.y + 1) == "#" or room.cell(at.x + i, at.y + 2) != "#" and room.cell(at.x + i, at.y + 3) != "#":
				return true
	for e in get_nodes_in_group("enemy"):
		var to: Vector2 = e.global_position - player.global_position
		if to.x > 0.0 and to.x < 56.0 and absf(to.y) < 40.0:
			return true
	return false
