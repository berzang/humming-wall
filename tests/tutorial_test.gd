extends SceneTree
## Eğitim odası testi: kapı kilitli başlar, görevler yaptıkça işaretlenir, bitince markete geçilir.
## Çalıştırma: Godot_console.exe --headless --path <proje> -s res://tests/tutorial_test.gd

var _out := ""
var _failed := false
var world: Node
var game: Node
var player: CharacterBody2D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	game = root.get_node("Game")
	game.start_room = "tutorial"  # the old tutorial room
	root.get_node("InputSetup").layout = "keys"
	root.get_node("InputSetup")._apply_defaults()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await _wait(100)
	player = world.player
	var tut := _tutorial()
	_check(world.room.id == "tutorial" and tut != null, "oyun eğitim odasında başladı")
	await _shot("t1_baslangic")

	# Kapı kilitliyken geçilemez
	player.global_position = Vector2(60, 12 * 16 - 11)
	await _hold("move_left", 60)
	_check(world.room.id == "tutorial", "görevler bitmeden kapıdan geçilemiyor")
	_check(tut.is_done("walk") or not tut.is_done("jump"), "yapılmayan görev işaretlenmedi")
	player.global_position = Vector2(30 * 16, 16 * 16 - 11)
	await _hold("move_left", 70)
	_check(tut.is_done("walk"), "yürü görevi yeşil")

	# Havada aşağı vuruş (zıplamayı da tamamlar)
	Input.action_press("jump")
	await _wait(12)
	_check(tut.is_done("jump"), "zıpla görevi yeşil")
	Input.action_press("move_down")
	await _hold("attack", 3)
	Input.action_release("move_down")
	Input.action_release("jump")
	_check(tut.is_done("down"), "havada aşağı vur görevi yeşil")
	await _wait(60)
	await _hold("attack", 3)
	_check(tut.is_done("attack") and not tut.is_done("up"), "kılıç görevi yeşil, yukarı vur hâlâ bekliyor")
	await _shot("t2_yarisi")
	await _wait(20)
	Input.action_press("move_up")
	await _wait(2)
	await _hold("attack", 3)
	Input.action_release("move_up")
	_check(tut.is_done("up"), "yukarı vur görevi yeşil")
	await _wait(20)
	await _hold("bow", 3)
	await _wait(4)
	_check(tut.is_done("bow"), "the bow task is green")
	_check(not game.flags.has("tutorial_done"), "son görevden önce kapı hâlâ kapalı")
	world.map_overlay.open()
	await _wait(4)
	world.map_overlay.close()
	await _wait(4)
	_check(game.flags.has("tutorial_done"), "harita görevi bitince eğitim tamamlandı")
	await _shot("t3_bitti")

	player.global_position = Vector2(60, 12 * 16 - 11)
	await _hold("move_left", 70)
	_check(world.room.id == "market", "soldaki kapıdan markete geçildi (2. oda)")
	await _shot("t4_market")
	await _hold("move_right", 90)
	_check(world.room.id == "tutorial" and _tutorial() == null, "geri dönünce görevler tekrar çıkmıyor, kapı açık")

	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _tutorial() -> Node:
	for n in world.room.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with("tutorial.gd"):
			return n
	return null


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await _wait(frames)
	Input.action_release(action)


func _shot(shot_name: String) -> void:
	if _out == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
