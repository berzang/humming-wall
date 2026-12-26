extends SceneTree
## Boss testi: mühür, anahtar, Gölge Muhafızı dövüşü, ödüller, Gölge Atılımı.
## Çalıştırma: Godot_console.exe --headless --path <proje> -s res://tests/boss_test.gd
## Ekran görüntüsüyle: Godot.exe --path <proje> -s res://tests/boss_test.gd -- <çıktı_klasörü>

var _out := ""
var _failed := false
var _god_mode := false
var world: Node
var game: Node
var player: CharacterBody2D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	game = root.get_node("Game")
	game.start_room = "courtyard"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	physics_frame.connect(func() -> void:
		if _god_mode and player:
			player.set("_invuln", 0.2)  # test sırasında ölmesin
	)
	_run()


func _run() -> void:
	await _wait(30)
	player = world.player

	# --- 1) Anahtar olmadan mühür açılmaz ---
	world.debug_travel("cave")
	await _wait(10)
	_check(world.room.get("_seal_body") != null, "mağarada mühürlü kapı var")
	player.global_position = Vector2(35 * 16, 19 * 16 - 11)
	await _wait(20)
	_check(world.room.get("_seal_body") != null, "anahtar olmadan mühür kapalı kaldı")

	# --- 2) Zindan'dan anahtarı al ---
	world.debug_travel("dungeon")
	await _wait(10)
	_god_mode = true
	game.collect_piece(1, "library")
	game.collect_piece(1, "east_station")
	_check(not game.flags.has("shadow_key"), "iki parça yetmiyor")
	player.global_position = Vector2(25 * 16 + 8, 15 * 16 - 11)
	await _wait(20)
	_check(game.flags.has("shadow_key"), "Gölge Anahtarı alındı")

	# --- 3) Mührü kır ---
	world.debug_travel("cave")
	await _wait(10)
	player.global_position = Vector2(35 * 16, 19 * 16 - 11)
	await _wait(20)
	_check(world.room.get("_seal_body") == null and game.flags.has("seal_open"), "anahtarla mühür kırıldı")
	await _wait(80)  # kilit açılma animasyonu
	await _shot("b1_muhur_acildi")

	# --- 4) Muhafız Salonu'na geç ---
	Input.action_press("move_right")
	await _wait(60)
	Input.action_release("move_right")
	_check(world.room.id == "warden_hall", "mührün arkasından Muhafız Salonu'na girildi")
	var boss := _boss()
	_check(boss != null, "Gölge Muhafızı salonda bekliyor")
	await _shot("b2_salon")

	# --- 5) Dövüş başlar, kapılar kilitlenir ---
	Input.action_press("move_right")
	await _wait(45)
	Input.action_release("move_right")
	await _wait(10)
	_check(boss.get("_state") != 0, "oyuncu yaklaşınca dövüş başladı")
	_check(world.room.get("_barriers").size() > 0, "giriş kapısı kilitlendi")

	# --- 6) Saldırıları izle ---
	var seen := {}
	var waves := 0
	for i in 60 * 60:  # saldırılar rastgele: hepsi görülünce biter
		if i > 200 and waves > 0 and seen.has(5) and seen.has(8) and seen.has(13):
			break
		await physics_frame
		seen[boss.get("_state")] = true
		for n in world.room.get_children():
			if n.get_script() and n.get_script().resource_path.ends_with("shockwave.gd"):
				waves = maxi(waves, 1)
		if i % 40 == 0:  # oyuncu ara sıra zıplasın / yer değiştirsin
			Input.action_press("jump")
		if i % 40 == 10:
			Input.action_release("jump")
		if i == 200:
			await _shot("b3_dovus")
	var states: Array = seen.keys()
	_check(seen.has(4) or seen.has(5), "sıçrayış saldırısı yapıldı (durumlar: %s)" % str(states))
	_check(seen.has(7) or seen.has(8), "hücum saldırısı yapıldı")
	_check(seen.has(13), "tırpan saldırısı yapıldı")
	_check(waves > 0, "yere vurunca şok dalgası çıktı")

	# --- 7) 2. evre: gölge topları ---
	while boss.hp > boss.max_hp / 2:
		boss.take_hit(1, Vector2.RIGHT)
		await _wait(2)
	_check(boss.get("_phase") == 2, "canı yarıya inince 2. evreye geçti")
	var orbs := 0
	for i in 60 * 12:
		await physics_frame
		orbs = maxi(orbs, get_nodes_in_group("projectile").size())
		if i == 300:
			await _shot("b4_evre2")
	_check(orbs > 0, "2. evrede gölge topu yağdırdı")

	# --- 8) Boss'u yen ---
	while is_instance_valid(boss) and boss.hp > 0:
		boss.take_hit(1, Vector2.RIGHT)
		await _wait(2)
	await _wait(330)  # ağır çekim ve ölüm sahnesi
	_check(not is_instance_valid(boss), "Gölge Muhafızı yenildi")
	_check(game.bosses.has("warden") and game.has_ability("dash"), "Gölge Atılımı yeteneği kazanıldı")
	_check(world.room.get("_barriers").is_empty(), "kapı kilidi açıldı")
	_check(get_nodes_in_group("coin").size() + game.gold >= 50, "bol altın düştü (%d)" % get_nodes_in_group("coin").size())
	await _shot("b5_zafer")

	# --- 9) Gölge Atılımı ---
	_god_mode = false
	await _wait(20)
	player.global_position = Vector2(20 * 16, 22 * 16 - 11)
	player.velocity = Vector2.ZERO
	player.facing = 1
	await _wait(10)
	var x0: float = player.global_position.x
	await _tap("dash")
	await _wait(10)
	var moved: float = player.global_position.x - x0
	_check(moved > 40.0, "atılım oyuncuyu hızla taşıdı (%.0f px)" % moved)

	# --- 10) Yeniden girince boss yok ---
	world.debug_travel("cave")
	await _wait(10)
	world.debug_travel("warden_hall")
	await _wait(10)
	_check(_boss() == null, "yenilen boss bir daha doğmadı")
	_check(world.room.get("_seal_body") == null, "")

	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _boss() -> Node:
	for e in get_nodes_in_group("enemy"):
		if e.get_script().resource_path.ends_with("warden.gd"):
			return e
	return null


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)


func _shot(shot_name: String) -> void:
	if _out == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])


func _check(ok: bool, msg: String) -> void:
	if msg == "":
		return
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
