extends SceneTree
## The bow and everything that reacts to arrows: quiver, strong shot, bell, thorns, hanging lamp, icicle, archery game.
## Usage: godot --headless --path <project> -s res://tests/bow_test.gd

var _failed := false
var world: Node
var game: Node
var player: Node2D


func _initialize() -> void:
	_run()


func _run() -> void:
	game = root.get_node("Game")
	game.start_room = "corridor"
	root.get_node("InputSetup").layout = "keys"
	root.get_node("InputSetup")._apply_defaults()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(40)
	player = world.player
	var shots := []
	player.shot.connect(func(strong: bool) -> void: shots.append(strong))

	# --- Quick shot at the bell, from the ledge ---
	_clear_enemies()
	await _stand(Vector2(51 * 16, 10 * 16 - 11), -1)
	_check(game.arrows == 6, "starts with six arrows")
	await _shoot(3)
	_check(shots == [false] and game.arrows == 5, "a short press is a quick shot and costs one arrow")
	await _wait(40)
	_check(game.flags.has("gate:corridor"), "the arrow rings the bell and the gate opens")
	_check(not Room_is_solid(53, 8), "the way behind the gate is free")

	# --- A strong shot goes through enemies ---
	await _travel("corridor")
	var enemies := _enemies()
	for i in range(2, enemies.size()):
		enemies[i].queue_free()  # they would hit him while he aims
	await _stand(Vector2(33 * 16, 22 * 16 - 11), 1)
	var hp := []
	for i in 2:
		enemies[i].set_physics_process(false)
		enemies[i].global_position = player.global_position + Vector2(70 + i * 45, -4)
		enemies[i].hp = 9
	await _wait(3)
	await _shoot(40)
	await _wait(30)
	_check(shots[-1] == true, "a long press is a strong shot")
	for i in 2:
		hp.append(enemies[i].hp)
	_check(hp == [7, 7], "it hurts both enemies in the line (%s)" % [hp])

	# --- The sword brings arrows back ---
	var before: int = game.arrows
	enemies[0].global_position = player.global_position + Vector2(26, 0)
	await _wait(2)
	Input.action_press("attack")
	await _wait(3)
	Input.action_release("attack")
	await _wait(12)
	_check(game.arrows == before + 1, "a sword hit gives one arrow back")
	for a in get_nodes_in_group("arrow"):
		a.queue_free()
	await _wait(2)
	game.arrows = 0
	await _shoot(3)
	_check(get_nodes_in_group("arrow").is_empty(), "an empty quiver does not shoot")
	game.arrows = 1

	# --- An arrow in the wall can be picked up ---
	_clear_enemies()
	await _stand(Vector2(56 * 16, 22 * 16 - 11), 1)
	world.room.doors.clear()
	await _shoot(3, "move_up")
	await _wait(60)
	var stuck := get_nodes_in_group("arrow")
	_check(stuck.size() == 1 and game.arrows == 0, "the arrow sticks in the ceiling")
	if stuck.size() == 1:
		stuck[0].global_position = player.global_position
		await _wait(3)
		_check(game.arrows == 1, "and can be picked up")

	# --- The bell of the Crystal Gate is further away: a quick shot must still reach it ---
	await _travel("crystal_gate")
	_clear_enemies()
	game.refill_arrows()
	await _stand(Vector2(27 * 16 + 8, 13 * 16 - 11), -1)
	await _shoot(3)
	await _wait(50)
	_check(game.flags.has("gate:crystal_gate"), "a quick shot reaches the bell of the Crystal Gate")

	# --- Thorns: only fire opens them ---
	await _travel("sewer")
	_clear_enemies()
	game.refill_arrows()
	player.set_physics_process(true)
	await _air_shot(Vector2(33 * 16, 13 * 16))
	await _wait(30)
	_check(not game.flags.has("thorns:sewer"), "a cold arrow does not open the thorns")
	player.carry_flame()
	await _air_shot(Vector2(33 * 16, 13 * 16))
	await _wait(90)
	_check(game.flags.has("thorns:sewer") and not Room_is_solid(38, 12), "a burning arrow does")

	# --- Hanging lamp ---
	await _travel("crypt")
	await _wait(5)
	var victim: Node = _enemies()[0]
	var lamp := _by_script("chandelier.gd")
	victim.set_physics_process(false)
	victim.hp = 9
	victim.global_position = Vector2(lamp.global_position.x, 22 * 16 - 10)
	await _stand(Vector2(24 * 16, 22 * 16 - 11), 1)
	lamp.arrow_hit(null)
	await _wait(50)
	_check(victim.hp == 5, "the falling lamp hurts what is below (%d)" % victim.hp)

	# --- Icicle ---
	await _travel("crystal_mine")
	await _wait(5)
	var ice := _by_script("icicle.gd")
	victim = _enemies()[0]
	victim.set_physics_process(false)
	victim.hp = 9
	victim.global_position = ice.global_position + Vector2(0, 70)
	ice.arrow_hit(null)
	await _wait(50)
	_check(victim.hp == 6, "an icicle that is shot down hurts enemies (%d)" % victim.hp)

	# --- Archery game ---
	game.flags["lamps:town_street"] = true
	await _travel("town_square")
	var stand := _by_script("archery.gd")
	_check(stand != null, "the archery game is in the safe town")
	stand._interact(player)
	await _wait(3)
	var aimed := 0
	for i in 9:
		for target in get_nodes_in_group("arrow_target"):
			if target.has_signal("struck"):
				target.arrow_hit(null)
				aimed += 1
				break
		await _wait(3)
	_check(aimed == 9 and game.has_arrows(), "targets appear one after another")
	stand._left = 0.02
	await _wait(5)
	_check(game.flags.has("big_quiver") and game.max_arrows() == 10 and game.arrows == 10, "eight hits win the bigger quiver")
	_check(not game.endless_arrows, "the endless arrows end with the game")

	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit(1 if _failed else 0)


func Room_is_solid(x: int, y: int) -> bool:
	return world.room.is_solid(world.room.cell(x, y))


func _by_script(file: String) -> Node2D:
	for n in world.room.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with(file):
			return n
	return null


func _enemies() -> Array:
	return get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _clear_enemies() -> void:
	for e in _enemies():
		e.queue_free()


func _travel(room: String) -> void:
	world.debug_travel(room)
	await _wait(60)
	game.heal_full()


func _stand(at: Vector2, side: int) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	player.facing = side
	await _wait(12)


func _shoot(frames: int, also := "") -> void:
	if also != "":
		Input.action_press(also)
	Input.action_press("bow")
	await _wait(frames)
	Input.action_release("bow")
	await _wait(2)
	if also != "":
		Input.action_release(also)


func _air_shot(at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	player.facing = 1
	await _shoot(2)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, msg: String) -> void:
	print("  [%s] %s" % ["OK" if ok else "HATA", msg])
	if not ok:
		_failed = true
