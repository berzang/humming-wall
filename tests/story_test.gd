extends SceneTree
## Tests the story systems: memories, echoes, shortcuts, cracked walls, shards, mini bosses, wall grip, both endings.
## Usage: godot --headless --fixed-fps 60 --path <project> -s res://tests/story_test.gd

var _failed := false
var world: Node
var game: Node
var memories: GDScript   ## Loaded late: it needs the autoloads
var player: CharacterBody2D


func _initialize() -> void:
	game = root.get_node("Game")
	memories = load("res://scripts/story/memories.gd")
	game.start_room = "courtyard"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await _wait(20)
	player = world.player
	game.flags["tutorial_done"] = true

	# 1) Every memory can be shown from start to end
	for id: String in memories.ORDER:
		world.memory.show_memory(id)
		await _wait(3)
		_check(paused and world.memory.visible, "memory '%s' opens" % id)
		for i in 12:
			await _key("jump")
		await _wait(50)
		_check(not paused and not world.memory.visible, "memory '%s' closes after its last line" % id)
	_check(memories.count() == 0, "looking at a scene does not collect it")

	# 2) Shortcut: closed first, the lever opens it, stays open
	for id: String in ["tower", "east_station"]:
		world.debug_travel(id)
		await _wait(3)
		_check(_has_cell("Z"), "%s: gate is closed" % id)
		var lever := _node("lever.gd")
		player.global_position = lever.global_position + Vector2(0, -11)
		await _wait(8)
		await _tap("interact")
		await _wait(60)
		_check(not _has_cell("Z") and game.flags.has("gate:" + id), "%s: lever opens the gate" % id)
		world.debug_travel(id)
		await _wait(3)
		_check(not _has_cell("Z"), "%s: gate stays open" % id)

	# 3) Cracked walls and heart shards
	var hp0: int = game.max_hp
	for id: String in ["crypt", "dungeon", "echo_shaft"]:
		world.debug_travel(id)
		await _wait(3)
		var wall := _node("cracked_wall.gd")
		for i in 3:
			wall.take_hit(1, Vector2.RIGHT)
		await _wait(5)
		_check(not _has_cell("W") and game.flags.has("wall:" + id), "%s: wall breaks after 3 hits" % id)
		player.global_position = _node("heart_shard.gd").global_position
		await _wait(5)
	_check(game.max_hp == hp0 + 1, "three shards make one heart")

	# 4) Echo
	world.debug_travel("crypt")
	await _wait(3)
	player.global_position = _node("echo.gd").global_position + Vector2(0, -11)
	await _wait(8)
	await _tap("interact")
	await _wait(3)
	_check(world.dialog.visible, "echo speaks")
	await _key("quit")
	await _wait(3)

	# 5) The throne is shut until Lenny tells the truth
	world.debug_travel("market")
	await _wait(3)
	_check(world.room._shut_doors.size() == 1, "throne door is shut")
	game.flags["lenny_told"] = true
	world.room.refresh_doors()
	_check(world.room._shut_doors.is_empty(), "throne door opens after Lenny's words")

	# 6) Mini bosses: wake up, second phase, reward, memory
	for boss: Array in [["chapel", "bram"], ["beacon", "beacon"]]:
		world.debug_travel(boss[0])
		await _wait(3)
		player.safe = true
		var b: Node2D = get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return "boss_id" in e and not e.is_queued_for_deletion())[0]
		player.global_position = b.global_position + Vector2(-120, -3)
		await _wait(15)
		_check(b.awake and world.room._barriers.size() == 2, "%s wakes up, doors are locked" % boss[1])
		var states := {}
		for i in 60 * 40:
			await physics_frame
			states[b._state] = true
			if i % 50 == 0:
				player.global_position.x = b.global_position.x + (70.0 if (i / 50) % 3 == 0 else 160.0) * (1 if b.global_position.x < 24 * 16 else -1)
			if i == 60 * 15:
				b.hp = b.max_hp / 2 + 1
				b.take_hit(1, Vector2(b.face, 0))
		_check(b.phase == 2, "%s has a second phase" % boss[1])
		_check(states.size() >= 5, "%s uses its attacks (%d states)" % [boss[1], states.size()])
		b.hp = 1
		b.take_hit(1, Vector2(b.face, 0))
		await _wait(120)
		_check(game.bosses.has(boss[1]) and world.room._barriers.is_empty(), "%s falls and the doors open" % boss[1])
	# 6b) Lamps: with all five lit, the Beacon Keeper does not fight
	game.bosses.erase("beacon")
	game.flags.erase("memory:beacon")
	world.debug_travel("beacon")
	await _wait(3)
	player.safe = false
	for e in get_nodes_in_group("enemy"):
		if not "boss_id" in e:
			e.queue_free()
	player.global_position = _node("brazier.gd").global_position + Vector2(0, -11)
	await _wait(8)
	await _tap("interact")
	await _wait(3)
	_check(player.has_flame(), "takes the flame from the bowl")
	await _wait(60 * 10)
	_check(not player.has_flame(), "the flame goes out after a while")
	player.carry_flame()
	player.take_damage(1, player.global_position + Vector2(5, 0))
	_check(not player.has_flame(), "a hit puts the flame out")
	await _wait(5)
	player.carry_flame()
	var lamps := get_nodes_in_group("lamp").filter(func(n: Node) -> bool: return n.get_parent() == world.room)
	for lamp: Node2D in lamps:
		player.global_position = lamp.global_position + Vector2(0, -11)
		await _wait(6)
	_check(lamps.size() == 5 and game.flags.has("lamps:beacon"), "five lamps are lit")
	var keeper: Node2D = get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return "boss_id" in e and not e.is_queued_for_deletion())[0]
	player.global_position = keeper.global_position + Vector2(-120, -3)
	await _wait(15)
	_check(world.dialog.visible and world.room._barriers.is_empty(), "the Keeper talks instead of fighting")
	await _key("quit")
	await _wait(130)
	_check(game.has_ability("oathfire") and game.bosses.has("beacon"), "peace also gives the reward")

	# 6c) Side quests: ask, find, return
	for q: Array in [["courtyard", "ramparts", "horn"], ["east_station", "dungeon", "toy"], ["frost_garden", "crystal_mine", "flower"]]:
		for step in 3:
			world.debug_travel(q[1] if step == 1 else q[0])
			await _wait(3)
			for e in get_nodes_in_group("enemy"):
				e.queue_free()
			if step == 1:
				player.global_position = _node("lost_thing.gd").global_position
				await _wait(5)
				_check(game.flags.has("thing:" + q[2]), "%s is found" % q[2])
				continue
			player.global_position = _node("lost_person.gd").global_position + Vector2(0, -11)
			player.velocity = Vector2.ZERO
			await _wait(8)
			await _tap("interact")
			await _wait(3)
			_check(world.dialog.visible, "%s: person talks (step %d)" % [q[2], step])
			await _key("quit")
			await _wait(5)
		_check(game.flags.has("returned:" + q[2]) and _node("heart_shard.gd") != null, "%s is returned and rewarded" % q[2])

	# 6c2) The town: dark and dangerous first, bright and alive after its lamps burn
	world.debug_travel("town_street")
	await _wait(3)
	_check(get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return not e.is_queued_for_deletion()).size() >= 6 and _node("townsperson.gd") == null, "the dark street belongs to monsters")
	player.safe = true
	player.carry_flame()
	for lamp: Node2D in get_nodes_in_group("lamp").filter(func(n: Node) -> bool: return n.get_parent() == world.room):
		player.global_position = lamp.global_position + Vector2(0, -11)
		player.carry_flame()
		await _wait(6)
	_check(game.flags.has("lamps:town_street") and game.max_potions() == 3, "street lamps burn, a bigger bag is the reward")
	await _wait(260)
	_check(world.dialog.visible, "a townsperson says thank you")
	await _key("quit")
	await _wait(5)
	_check(_node("townsperson.gd") != null and get_nodes_in_group("enemy").all(func(e: Node) -> bool: return e.is_queued_for_deletion() or not e.get_script().resource_path.ends_with("ghoul.gd")), "people are back, monsters are gone")
	player.safe = false
	world.debug_travel("runa_house")
	await _wait(3)
	game.set_hp(1)
	player.global_position = Vector2(5 * 16 + 8, 22 * 16 - 11)
	await _wait(8)
	await _tap("interact")
	await _wait(3)
	_check(game.hp == game.max_hp and world.dialog.visible, "her bed heals")
	await _key("quit")
	await _wait(5)

	# 6d) Platforms
	world.debug_travel("dungeon")
	await _wait(3)
	var lift := _node("moving_platform.gd")
	player.global_position = lift.global_position + Vector2(0, -12)
	player.velocity = Vector2.ZERO
	await _wait(100)
	_check(player.is_on_floor() and player.global_position.y < 19 * 16 - 60, "lift carries the player up")
	world.debug_travel("ramparts")
	await _wait(3)
	for e in get_nodes_in_group("enemy"):
		e.queue_free()
	var weak := _node("crumbling_platform.gd")
	player.global_position = weak.global_position + Vector2(0, -12)
	player.velocity = Vector2.ZERO
	await _wait(12)
	_check(player.is_on_floor(), "crumbling platform holds for a moment")
	await _wait(40)
	_check(not player.is_on_floor() or player.global_position.y > weak.global_position.y, "then it breaks")

	# 6e) The end of the ride (ride_test.gd plays the ride itself)
	world.start_ride()
	await _wait(60)
	_check(world.room.id == "ride" and player.riding, "the ride begins")
	player.safe = true
	player.global_position = Vector2((world.room.w - 13) * 16, 18 * 16)
	await _wait(120)
	_check(world.room.id == "sunken_road" and not player.riding and memories.has("ember"), "the ride ends and gives its memory")
	_check(game.has_ability("wall_grip") and game.has_ability("oathfire"), "both new abilities are earned")

	# 7) Wall grip
	world.debug_travel("playground")
	await _wait(5)
	player.global_position = Vector2(16 + 6, 12 * 16)
	player.velocity = Vector2.ZERO
	Input.action_press("move_left")
	await _wait(25)
	_check(player.velocity.y <= player.wall_slide_speed + 1.0 and player._wall_side == -1.0, "slides slowly on the wall (%.0f)" % player.velocity.y)
	await _tap("jump")
	await _wait(3)
	_check(player.velocity.y < 0.0 and player.velocity.x > 0.0, "jumps off the wall")
	Input.action_release("move_left")

	# 8) Oathfire only at full health
	await _wait(60)
	game.heal_full()
	await _tap("attack")
	_check(_node("oathfire.gd") != null or world.get_children().any(_is_wave), "wave of light at full health")
	await _wait(60)
	game.set_hp(1)
	await _tap("attack")
	_check(not world.get_children().any(_is_wave), "no wave when hurt")
	game.heal_full()

	# 9) Endings
	_check(not memories.complete() and world._stranger().size() == 5, "memories missing: first ending")
	for id: String in ["warden", "raven"]:
		game.flags["memory:" + id] = true
	_check(memories.complete(), "three memories: true ending")
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _is_wave(n: Node) -> bool:
	return n.get_script() != null and n.get_script().resource_path.ends_with("oathfire.gd")


func _node(file: String) -> Node2D:
	for n in world.room.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with(file) and not n.is_queued_for_deletion():
			return n
	return null


func _has_cell(c: String) -> bool:
	return world.room.grid.any(func(row: String) -> bool: return row.contains(c))


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)


func _key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
