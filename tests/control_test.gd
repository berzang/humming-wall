extends SceneTree
## Mouse layout, aiming with the mouse, blocking and clicking in menus.
## Usage: godot --headless --fixed-fps 60 --path <project> -s res://tests/control_test.gd [-- <output folder>]

var _failed := false
var world: Node
var game: Node
var inputs: Node
var player: Node2D
var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	_run()


func _run() -> void:
	game = root.get_node("Game")
	inputs = root.get_node("InputSetup")
	inputs.layout = "mouse"
	inputs._apply_defaults()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(60)
	player = world.player

	# --- Layouts ---
	_check(inputs.key_name("move_left") == "A" and inputs.key_name("attack") == "Left click" and inputs.key_name("bow") == "Right click", "mouse layout: WASD and mouse buttons")
	_check(inputs.keys_text("move_left") == "A / Left", "the arrow keys walk, too")
	inputs.layout = "keys"
	inputs._apply_defaults()
	_check(inputs.key_name("move_left") == "Left" and inputs.key_name("bow") == "A" and inputs.key_name("block") == "C", "keyboard layout: as before, block on C")
	inputs.layout = "mouse"
	inputs._apply_defaults()

	# --- The bow aims at the mouse ---
	_clear_enemies()
	await _place(Vector2(50 * 16, 19 * 16 - 11))
	game.heal_full()
	var flown: Array = []
	for target: Vector2 in [Vector2(120, -60), Vector2(-120, -60), Vector2(100, 40), Vector2(0, -100)]:
		await _mouse(player.global_position + Vector2(0, -14) + target)
		_mouse_button(MOUSE_BUTTON_RIGHT, true)
		await _wait(34)
		if target.x == 120.0:
			await _shot("c1_aim")
		_mouse_button(MOUSE_BUTTON_RIGHT, false)
		await _wait(2)
		for a in get_nodes_in_group("arrow"):
			flown.append(absf(a.velocity.angle_to(target)) < 0.12)
			a.free()
		await _wait(24)
	_check(flown == [true, true, true, true], "arrows fly to the mouse: right, left, down and up (%s)" % [flown])
	_check(game.arrows == 2, "each shot costs one arrow")

	# --- With the keyboard the bow finds its target ---
	inputs.layout = "keys"
	inputs._apply_defaults()
	game.refill_arrows()
	world.debug_travel("village_street")
	await _wait(60)
	var two: Array = get_nodes_in_group("enemy")
	for e in two:
		e.set_physics_process(false)
		e.hp = 9
	await _place(Vector2(40 * 16, 22 * 16 - 11))
	player.safe = true
	two[0].global_position = player.global_position + Vector2(110, -70)
	two[1].global_position = player.global_position + Vector2(-90, 0)
	player.facing = 1
	await _wait(5)
	Input.action_press("bow")
	await _wait(12)
	_check(player._lock == two[0] and player.facing == 1, "it aims at the enemy in front, not at the one behind")
	await _shot("c6_lock")
	Input.action_press("move_left")
	await _wait(3)
	Input.action_release("move_left")
	_check(player._lock == two[1] and player.facing == -1, "the arrow key changes the target")
	Input.action_press("move_right")
	await _wait(3)
	Input.action_release("move_right")
	Input.action_release("bow")
	await _wait(40)
	_check(two[0].hp == 8, "the quick arrow hits the higher enemy (%d)" % two[0].hp)
	for e in two:
		e.queue_free()
	await _wait(5)
	Input.action_press("move_up")
	Input.action_press("bow")
	await _wait(6)
	_check(player._lock == null and player._aim_dir == Vector2.UP, "without a target he aims by hand")
	Input.action_release("bow")
	Input.action_release("move_up")
	await _wait(40)
	inputs.layout = "mouse"
	inputs._apply_defaults()
	player.safe = false
	game.arrows = 2
	world.debug_travel("forest")
	await _wait(60)
	_clear_enemies()
	await _place(Vector2(50 * 16, 19 * 16 - 11))

	# --- Block ---
	player.facing = 1
	player._invuln = 0.0
	var hp: int = game.hp
	var perfect: Array = []
	player.blocked.connect(func(p: bool) -> void: perfect.append(p))
	Input.action_press("block")
	await _wait(30)
	_check(player.blocking, "the key holds the sword up")
	await _shot("c2_block")
	player.take_damage(1, player.global_position + Vector2(20, 0))
	await _wait(2)
	await _shot("c3_hit")
	_check(game.hp == hp and perfect == [false] and player.guard < 2.1, "a hit from the front costs guard, not a heart")
	await _wait(30)
	player.take_damage(1, player.global_position + Vector2(20, 0))
	await _wait(30)
	player.take_damage(1, player.global_position + Vector2(20, 0))
	await _wait(30)
	player.take_damage(1, player.global_position + Vector2(20, 0))
	await _wait(3)
	_check(game.hp == hp and not player.blocking and player._hurt_lock > 0.0, "the fourth hit breaks the guard")
	Input.action_release("block")
	await _wait(260)
	_check(player.guard == 3.0, "the guard comes back")
	player.facing = 1
	Input.action_press("block")
	await _wait(30)
	player.take_damage(1, player.global_position + Vector2(-20, 0))
	_check(game.hp == hp - 1, "a hit from behind is not blocked")
	Input.action_release("block")
	await _wait(200)
	player.facing = 1
	Input.action_press("block")
	await _wait(30)
	player.take_damage(1, player.global_position + Vector2(20, 0), false)
	_check(game.hp == hp - 2, "lightning and falling things cannot be blocked")
	Input.action_release("block")
	await _wait(200)

	# --- Perfect block: the goblin is stunned ---
	world.debug_travel("village_street")
	await _wait(60)
	var goblin: Node = get_nodes_in_group("enemy")[0]
	await _place(goblin.global_position + Vector2(-24, 0))
	goblin.set_physics_process(true)
	player.facing = 1
	player._invuln = 0.0
	player._grace = 0.0
	player.guard = 3.0
	game.arrows = 2
	perfect.clear()
	Input.action_press("block")
	await _wait(3)
	if perfect.is_empty():
		player.take_damage(1, goblin.global_position)
	await _wait(3)
	_check(perfect == [true] and player.guard == 3.0 and game.arrows == 3, "pressed at the last moment: perfect, free, and one arrow back (%s)" % [perfect])
	_check(not goblin.is_physics_processing(), "the goblin is stunned")
	await _shot("c4_perfect")
	var old_hp: int = goblin.hp
	goblin.take_hit(1, Vector2.RIGHT)
	_check(goblin.hp == old_hp - 1, "and can be hit meanwhile")
	Input.action_release("block")
	player.safe = true
	await _wait(70)
	_check(not is_instance_valid(goblin) or goblin.is_physics_processing(), "after a moment it moves again")

	# --- Menus with the mouse ---
	world.open_pause()
	await _wait(3)
	var rows: Array = world.pause_menu._rows
	await _mouse_ui(rows[2].get_global_rect().get_center())
	_check(world.pause_menu._index == 2, "the line under the mouse is chosen")
	await _click_ui(world.pause_menu._rows[2].get_global_rect().get_center())
	_check(world.keys_menu.visible, "a click opens it")
	await _shot("c5_controls")
	await _click_ui(Vector2(5, 5))
	_check(world.keys_menu.visible and world.keys_menu._index != 99, "a click beside the lines does nothing")
	world._leaving = true
	world.keys_menu.close()
	world._leaving = false
	await _wait(3)
	_check(not paused, "the game goes on")
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit(1 if _failed else 0)


func _place(at: Vector2) -> void:
	world.debug_travel("forest") if world.room.id == "tutorial" else null
	player.global_position = at
	player.velocity = Vector2.ZERO
	await _wait(12)


func _clear_enemies() -> void:
	for e in get_nodes_in_group("enemy"):
		e.queue_free()


## Moves the mouse to a place in the world.
func _mouse(at: Vector2) -> void:
	inputs.test_mouse = at
	await physics_frame


func _mouse_ui(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	root.push_input(ev, true)
	await process_frame
	await physics_frame


func _click_ui(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await process_frame
	await physics_frame


func _mouse_button(button: MouseButton, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = down
	Input.parse_input_event(ev)


func _shot(file: String) -> void:
	if _out != "":
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [_out, file])


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, msg: String) -> void:
	print("  [%s] %s" % ["OK" if ok else "HATA", msg])
	if not ok:
		_failed = true
