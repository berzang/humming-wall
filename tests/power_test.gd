extends SceneTree
## The strong strike (hold the sword key, let go) and the checkpoint in the mine.
## Run: godot --headless --fixed-fps 60 --path <project> -s res://tests/power_test.gd

const FLAT := Vector2(20 * 16, 22 * 16)
var world: Node
var game: Node
var player: CharacterBody2D
var failed := false


func _initialize() -> void:
	game = root.get_node("Game")
	game.start_room = "sorting_hall"
	game.flags["tutorial_done"] = true
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await _wait(30)
	player = world.player
	world.debug_travel("warden_hall")
	await _wait(10)

	var enemy := await _enemy("ghoul")
	enemy.hp = 20
	await _hold(3)
	_check(enemy.hp == 19, "a short press is one normal stroke (%d)" % enemy.hp)
	await _wait(30)
	_check(enemy.hp == 19, "and nothing follows")
	Input.action_press("attack")
	await _wait(28)
	_check(player._figure.power == 1, "holding: he gathers strength")
	await _wait(12)
	_check(player._figure.power == 2, "the blade shines when it is ready")
	enemy.position.x = player.position.x + 30
	Input.action_release("attack")
	await _wait(14)
	_check(enemy.hp == 15, "the strong strike does three times the damage (%d)" % enemy.hp)

	# Too early
	enemy.position.x = player.position.x + 30
	await _wait(30)
	var before: int = enemy.hp
	await _hold(20)
	await _wait(14)
	_check(enemy.hp == before - 1, "letting go too early: only the first stroke")

	# A hit breaks it
	enemy.position.x = player.position.x + 200
	Input.action_press("attack")
	await _wait(45)
	player._invuln = 0.0
	player.take_damage(1, player.global_position + Vector2(20, 0))
	await _wait(40)
	enemy.position.x = player.position.x + 30
	before = enemy.hp
	Input.action_release("attack")
	await _wait(14)
	_check(enemy.hp == before, "being hurt breaks it")

	# He walks slowly meanwhile
	enemy.queue_free()
	player.global_position = FLAT + Vector2(-60, -11)
	Input.action_press("attack")
	await _wait(30)
	Input.action_press("move_right")
	await _wait(20)
	var slow: float = player.velocity.x
	Input.action_release("attack")
	Input.action_release("move_right")
	_check(slow > 20.0 and slow < 90.0, "he walks slowly while gathering (%.0f)" % slow)
	await _wait(30)

	# The shield of the guard
	enemy = await _enemy("guard")
	enemy._dir = -1.0
	before = enemy.hp
	player.facing = 1
	await _hold(3)
	await _wait(14)
	_check(enemy.hp == before, "the shield stops a normal stroke")
	Input.action_press("attack")
	await _wait(42)
	player.global_position = enemy.global_position + Vector2(-30, 9)
	enemy._state = enemy.S.PATROL
	Input.action_release("attack")
	await _wait(14)
	_check(enemy.hp == before - 3 and enemy._state == enemy.S.OPEN, "the strong strike breaks it (%d of %d)" % [enemy.hp, before])

	# The advice about shields floats over the floor of the cells, not under the ceiling
	world.debug_travel("cells")
	await _wait(5)
	for node in world.room.get_children():
		if node.get("hint") and "shields" in node.hint:
			_check(node.position.y > 25 * 16, "the advice about shields is at the floor")

	# The checkpoint between the mine and the wall
	game.respawn_room = "sorting_hall"
	world.debug_travel("mine_gallery")
	await _wait(10)
	_check(game.respawn_room == "mine_gallery", "the gallery is a checkpoint")
	game.respawn_room = "mine_gallery"
	world._respawn()
	await _wait(80)
	_check(world.room.id == "mine_gallery" and player.is_on_floor(), "he comes back there, on the floor")
	game.heal_full()
	player._invuln = 0.0
	before = game.hp
	await _wait(600)
	_check(game.hp == before, "it is quiet beside the wagon (10 seconds)")
	# Dying or riding away while the blade shines: the light goes out
	Input.action_press("attack")
	await _wait(45)
	player._invuln = 0.0
	game.hp = 1
	player.take_damage(1, player.global_position + Vector2(20, 0))
	Input.action_release("attack")
	_check(player._power_light.energy == 0.0, "no light is left when he falls")
	await _wait(150)  # he falls, then the menu opens
	world.game_over_menu.close()
	await _wait(120)
	paused = false

	# Dashing back through the door he has just come from
	world.debug_travel("sorting_hall")
	await _wait(30)
	game.abilities["dash"] = true
	world._load_room("sorting_hall", "a")
	await _wait(3)
	player.facing = -1
	Input.action_press("move_left")
	Input.action_press("dash")
	await _wait(2)
	Input.action_release("dash")
	await _wait(60)
	Input.action_release("move_left")
	_check(world.room.id == "cells", "a dash back through the door leads back (%s)" % world.room.id)
	print("SONUC: ", "BASARISIZ" if failed else "TUM TESTLER GECTI")
	quit()


func _enemy(file: String) -> Node:
	for old in get_nodes_in_group("enemy"):
		old.queue_free()
	player.global_position = FLAT + Vector2(-190, -11)
	await _wait(2)
	var enemy: Node = load("res://scripts/enemies/%s.gd" % file).new()
	enemy.position = FLAT + Vector2(0, -20)
	world.room.add_child(enemy)
	await _wait(12)
	enemy.set_physics_process(false)
	player.global_position = enemy.global_position + Vector2(-30, 9)
	player.global_position.y = FLAT.y - 11
	player.velocity = Vector2.ZERO
	player.facing = 1
	await _wait(6)
	return enemy


func _hold(frames: int) -> void:
	Input.action_press("attack")
	await _wait(frames)
	Input.action_release("attack")
	await _wait(2)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, text: String) -> void:
	print("  [%s] %s" % ["OK" if ok else "HATA", text])
	failed = failed or not ok
