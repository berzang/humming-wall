extends SceneTree
## Nobody walks through anybody, and the Warden's court works as planned:
## the charge passes under the boards, walls and lamps stun him.
## Run: godot --headless --fixed-fps 60 --path <project> -s res://tests/solid_test.gd

var world: Node
var game: Node
var player: CharacterBody2D
const BODY := Vector2(10, 22)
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
	world.debug_travel("warden_hall")  # a long flat floor; the boss is taken away first
	await _wait(10)
	var flat := Vector2(20 * 16, 22 * 16)
	for file in ["crawler", "guard", "ghoul", "cultist", "spitter"]:
		await _meet(file, flat)

	# The dash still goes through
	var enemy: Node = await _enemy("guard", flat)
	enemy.set_physics_process(false)
	player.global_position = flat + Vector2(-24, -11)
	player.facing = 1
	game.abilities["dash"] = true
	await _wait(8)
	Input.action_press("dash")
	await _wait(2)
	Input.action_release("dash")
	for i in 20:
		player._invuln = 1.0
		await _wait(1)
	_check(player.global_position.x > enemy.global_position.x, "the dash goes through a guard")
	enemy.queue_free()

	await _dash_from_everywhere(flat)
	await _court()
	print("SONUC: ", "BASARISIZ" if failed else "TUM TESTLER GECTI")
	quit()


## Walk into the enemy for two seconds without taking damage: he must not come out on the other side.
func _meet(file: String, flat: Vector2) -> void:
	var enemy: Node = await _enemy(file, flat)
	player.global_position = flat + Vector2(-50, -11)
	player.velocity = Vector2.ZERO
	var deepest := 0.0
	var frames_in := 0
	for i in 120:
		player._invuln = 1.0
		if is_instance_valid(enemy) and enemy.is_solid():
			Input.action_press("move_right" if enemy.global_position.x > player.global_position.x else "move_left")
			var me := Rect2(player.global_position - BODY * 0.5, BODY)
			var deep: Rect2 = me.intersection(enemy.body_box())
			if deep.size.y > 4.0:
				deepest = maxf(deepest, deep.size.x)
				frames_in += 1 if deep.size.x > 7.0 else 0
		await _wait(1)
		Input.action_release("move_right")
		Input.action_release("move_left")
	_check(frames_in <= 6, "%s: the player does not stand inside it (deepest %.0f px, %d frames)" % [file, deepest, frames_in])
	# and touching it still hurts
	enemy.queue_free()
	enemy = await _enemy(file, flat)
	enemy.set_physics_process(false)
	player.global_position = flat + Vector2(-40, -11)
	game.heal_full()
	player._invuln = 0.0
	var before: int = game.hp
	Input.action_press("move_right")
	for i in 40:
		await _wait(1)
		if game.hp < before:
			break
	Input.action_release("move_right")
	_check(game.hp < before, "%s: running into it hurts" % file)
	enemy.queue_free()
	await _wait(20)


func _enemy(file: String, flat: Vector2) -> Node:
	for old in get_nodes_in_group("enemy"):
		old.queue_free()
	player.global_position = flat + Vector2(-190, -11)  # far away: a cultist vanishes when he comes close
	await _wait(2)
	var enemy: Node = load("res://scripts/enemies/%s.gd" % file).new()
	enemy.position = flat + Vector2(0, -20)
	world.room.add_child(enemy)
	await _wait(12)
	return enemy


## From every distance the dash must come out behind the enemy, or stop in front of it, and never hurt.
func _dash_from_everywhere(flat: Vector2) -> void:
	for file in ["guard", "warden"]:
		var hurt := 0
		var thrown_back := 0
		for gap in range(18, 74, 4):
			var enemy: Node = await _enemy(file, flat)
			if file == "warden":
				enemy._go(enemy.S.IDLE, 99.0)
			enemy.set_physics_process(false)
			player.global_position = flat + Vector2(-gap - enemy.body_box().size.x * 0.5, -11)
			player.velocity = Vector2.ZERO
			player.facing = 1
			game.heal_full()
			player._invuln = 0.0
			player._dash_cd = 0.0
			await _wait(4)
			if game.hp < game.max_hp:
				continue
			Input.action_press("dash")
			await _wait(2)
			Input.action_release("dash")
			var inside := false
			for i in 24:
				await _wait(1)
				var me := Rect2(player.global_position - BODY * 0.5, BODY)
				inside = inside or me.intersection(enemy.body_box()).size.x > 6.0
			if game.hp < game.max_hp and inside:
				hurt += 1
			if inside and player.global_position.x < enemy.global_position.x:
				thrown_back += 1
			enemy.queue_free()
		_check(hurt == 0 and thrown_back == 0, "%s: dashing into it is safe from every distance (hurt %d, thrown back %d)" % [file, hurt, thrown_back])


func _court() -> void:
	world.debug_travel("sorting_hall")
	await _wait(10)
	world.debug_travel("warden_hall")
	await _wait(10)
	var boss: Node = get_nodes_in_group("boss")[0]
	player.global_position = Vector2(20 * 16, 22 * 16 - 11)
	for i in 400:
		player._invuln = 1.0
		await _wait(1)
		if boss._state == boss.S.CHARGE_WINDUP:
			break
	_check(boss._state == boss.S.CHARGE_WINDUP, "his first attack is the charge")
	for col: int in [16, 38, 25]:  # every board
		var row := 15 if col == 25 else 18
		boss._go(boss.S.CHARGE_WINDUP, 0.2)
		boss.position = Vector2(11 * 16, boss.position.y) if col > 20 else Vector2(24 * 16, boss.position.y)
		boss._face = 1.0 if col > 20 else -1.0
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(col * 16 + 8, row * 16 - 11)
		player._invuln = 0.0
		game.heal_full()
		var before: int = game.hp
		for i in 200:
			await _wait(1)
			if boss._state == boss.S.STUNNED:
				break
		_check(game.hp == before, "on the boards at %d the charge does not touch him" % col)
		_check(boss._state == boss.S.STUNNED, "the wall stuns the Warden")
	var lamps := 0
	for lamp in get_nodes_in_group("arrow_target"):
		player.global_position = Vector2(20 * 16, 22 * 16 - 11)
		player._invuln = 9.0
		boss.hp = boss.max_hp
		boss._go(boss.S.IDLE, 9.0)
		boss.velocity = Vector2.ZERO
		boss.position.x = clampf(lamp.position.x, 130.0, 734.0)
		lamp.arrow_hit(null)
		await _wait(70)
		if boss.hp < boss.max_hp and boss._state == boss.S.STUNNED:
			lamps += 1
	_check(lamps == 3, "three lamps hurt and stun him (%d)" % lamps)
	# A leap on the boards: he falls through
	boss.position = Vector2(16 * 16 + 8, 18 * 16 - 60)
	boss.velocity = Vector2.ZERO
	boss._go(boss.S.LEAP, 3.0)
	await _wait(60)
	_check(boss.position.y > 20 * 16, "the boards do not carry the Warden")


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, text: String) -> void:
	print("  [%s] %s" % ["OK" if ok else "HATA", text])
	failed = failed or not ok
