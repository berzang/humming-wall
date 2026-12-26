extends SceneTree
## Plays the ride with real key presses: looks at the road ahead and jumps. Also checks that standing still loses.
## Usage: ... -s res://tests/ride_test.gd [-- <screenshot folder>]

var _failed := false
var world: Node
var game: Node
var player: CharacterBody2D


func _initialize() -> void:
	game = root.get_node("Game")
	game.start_room = "sunken_road"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await _wait(20)
	player = world.player
	game.max_hp = 6
	game.heal_full()
	world.start_ride()
	await _wait(50)
	_check(world.room.id == "ride" and player.riding, "the ride begins")

	# 1) Without jumping: falls into the first pit, loses a heart, starts again from the checkpoint
	await _wait(240)
	_check(game.hp < 6 and player.global_position.x < 60 * 16, "not jumping costs hearts (%d/6)" % game.hp)

	# 2) A careful player reaches the sea
	game.heal_full()
	var out := OS.get_cmdline_user_args()
	var began := Engine.get_physics_frames()
	var hold := 0
	var shots := 0
	for i in 60 * 120:
		await physics_frame
		if world.room.id != "ride" or player.is_dead():
			break
		if out.size() > 0 and i % 260 == 130 and shots < 6:
			root.get_texture().get_image().save_png("%s/ride_%d.png" % [out[0], shots])
			shots += 1
		if player.is_on_floor() and _danger():
			hold = 30
		hold -= 1
		if hold > 0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
	Input.action_release("jump")
	var time := (Engine.get_physics_frames() - began) / 60.0
	_check(world.room.id == "sunken_road", "the bot reaches the sea (%.0f s, %d/6 hearts, x %.0f of %d)" % [time, game.hp, player.global_position.x / 16.0, world.room.w])
	_check(not player.riding and not player.is_dead(), "back on foot")
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


## Pit, spikes, step or flying enemy right in front?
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


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
