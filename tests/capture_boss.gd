extends SceneTree
## Screenshots of the Shadow Warden fight: entrance, every attack, each phase and the death.
## Usage: godot --path <project> -s res://tests/capture_boss.gd -- <output folder>

var world: Node
var out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(20)
	world.debug_travel("warden_hall")
	await _wait(5)
	var boss: Node = get_nodes_in_group("enemy")[0]
	var player: Node2D = world.player
	player.safe = true
	player.global_position = Vector2(22 * 16, 22 * 16 - 11)
	await _wait(60)
	await _shot("w0_forming")
	await _wait(75)
	await _shot("w1_title")
	await _wait(110)
	await _attack(boss, "slash", 12, 4, "w2_slash")
	await _attack(boss, "burst", 14, 8, "w3_burst")
	boss.hp = 26
	boss.take_hit(1, Vector2.RIGHT)
	await _wait(70)
	boss._rain_orbs(player)
	boss._summon()
	boss._go(boss.S.SUMMON, 1.5)
	await _wait(36)
	await _shot("w4_phase2")
	await _wait(60)
	boss.hp = 12
	boss.take_hit(1, Vector2.RIGHT)
	await _wait(70)
	boss._face_player(player)
	boss._go(boss.S.CHARGE_WINDUP, 0.1)
	await _wait(18)
	await _shot("w5_charge")
	await _wait(40)
	boss._go(boss.S.STUNNED, 1.0)
	await _wait(10)
	await _shot("w6_stunned")
	boss.hp = 1
	boss.take_hit(1, Vector2.RIGHT)
	await _wait(75)
	await _shot("w7_death")
	quit()


func _attack(boss: Node, anim: String, state: int, frames: int, file: String) -> void:
	world.player.global_position = boss.global_position + Vector2(-64, 9)
	boss._face_player(world.player)
	boss._sprite.play("windup")
	boss._go(state, 0.3)
	await _wait(18 + frames)
	await _shot(file)
	await _wait(60)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _shot(file: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, file])
