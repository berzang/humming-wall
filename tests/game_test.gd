extends SceneTree
## Oyun sistemleri testi: savaş, altın, kapılar, düşman sıfırlama, sandık, market, vagon, harita, ölüm, diken.
## Çalıştırma: Godot_console.exe --headless --path <proje> -s res://tests/game_test.gd
## Ekran görüntüsüyle: Godot.exe --path <proje> -s res://tests/game_test.gd -- <çıktı_klasörü>

var _out := ""
var _failed := false
var world: Node
var game: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	game = root.get_node("Game")
	game.start_room = "courtyard"
	root.get_node("InputSetup").layout = "keys"
	root.get_node("InputSetup")._apply_defaults()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await _wait(40)
	var player: CharacterBody2D = world.player

	# --- 1) Başlangıç ---
	_check(world.room.id == "courtyard", "oyun Kale Avlusu'nda başladı")
	_check(game.stations.has("courtyard"), "avludaki vagon durağı kaydedildi")
	_check(game.hp == 3 and game.gold == 0, "can 3, altın 0")
	await _shot("01_avlu")

	# --- 2) Savaş: bir böceği öldür ---
	var crawler := _first_enemy()
	_check(crawler != null, "odada düşman var (%d adet)" % _enemy_count())
	var hits := 0
	while is_instance_valid(crawler) and crawler.is_alive() and hits < 10:
		player.global_position = crawler.global_position + Vector2(-22, -5)
		player.velocity = Vector2.ZERO
		player.facing = 1
		await _wait(2)
		await _tap("attack")
		if hits == 0:
			await _shot("02_kilic")
		hits += 1
		await _wait(22)
	_check(not is_instance_valid(crawler), "böcek %d vuruşta öldü" % hits)
	await _wait(5)
	var coins := get_nodes_in_group("coin")
	_check(coins.size() + game.gold == 4, "4 altın düştü (yerde: %d, toplanan: %d)" % [coins.size(), game.gold])
	await _wait(40)
	await _shot("03_altin")

	# --- 3) Altınları topla ---
	for coin in get_nodes_in_group("coin"):
		if is_instance_valid(coin):
			player.global_position = coin.global_position + Vector2(0, -4)
			await _wait(4)
	await _wait(5)
	_check(game.gold == 4, "altınlar toplandı (altın: %d)" % game.gold)

	# --- 4) Kapıdan koridora geç ---
	var enemies_before := _enemy_count()
	player.global_position = Vector2(49 * 16 - 30, 22 * 16 - 11)
	player.velocity = Vector2.ZERO
	await _wait(3)
	Input.action_press("move_right")
	await _wait(60)
	Input.action_release("move_right")
	_check(world.room.id == "corridor", "sağ kapıdan Yıkık Koridor'a geçildi")
	_check(player.global_position.x < 180, "koridorun sol girişinde (x=%.0f)" % player.global_position.x)
	await _shot("04_koridor")

	# --- 5) Geri dön: düşmanlar sıfırlanmış olmalı ---
	Input.action_press("move_left")
	await _wait(60)
	Input.action_release("move_left")
	_check(world.room.id == "courtyard", "sol kapıdan avluya geri dönüldü")
	_check(_enemy_count() == enemies_before + 1, "düşmanlar yenilendi (%d -> %d)" % [enemies_before, _enemy_count()])
	_check(get_nodes_in_group("coin").is_empty(), "eski odadaki paralar temizlendi")

	# --- 6) Sandık ---
	player.global_position = Vector2(700, 7 * 16 - 11)
	player.velocity = Vector2.ZERO
	player.facing = 1
	await _wait(10)
	for i in 3:
		player.facing = 1
		await _tap("attack")
		await _wait(22)
	await _wait(5)
	_check(game.opened_chests.size() == 1, "sandık açıldı")
	var chest_gold: int = get_nodes_in_group("coin").size() + game.gold - 4
	_check(chest_gold == 15, "sandıktan 15 altın çıktı (%d)" % chest_gold)
	await _wait(30)
	await _shot("05_sandik")

	# --- 7) Market ---
	world.debug_travel("market")
	await _wait(10)
	_check(world.room.id == "market" and world.room.has_merchant, "markette tüccar var")
	game.gold = 230
	await _shot("06_market_oda")
	world.open_shop()
	await _wait(2)
	_check(paused, "market menüsü açıldı, oyun durdu")
	await _shot("07_market_menu")
	world._shop_menu.close()
	await _wait(2)
	world.open_shop("smith")
	world._on_shop_chosen(_item_index("sharp_sword"))
	world._shop_menu.close()
	await _wait(2)
	world.open_shop()
	_check(game.gold == 140 and game.sword_damage() == 2, "Bilenmiş Kılıç alındı (altın 140, hasar 2)")
	world._on_shop_chosen(_item_index("heart_1"))
	_check(game.max_hp == 4 and game.hp == 4, "Cesaret Kalbi alındı (can 4/4)")
	world._on_shop_chosen(_item_index("heart_2"))
	_check(game.max_hp == 4 and game.gold == 70, "parası yetmeyen eşya alınamadı")
	world._on_shop_chosen(_item_index("potion"))
	_check(game.potions == 1 and game.gold == 35, "iksir alındı ve çantada")
	await _shot("08_market_alindi")
	await _press_event("quit")
	await _wait(2)
	_check(not paused, "Esc ile market kapandı, oyun kapanmadı")

	# --- 7b) İksir: tuşla içilir, vurulunca yarım kalır ---
	game.set_hp(2)
	await _tap("potion")
	await _wait(10)
	player.take_damage(1, player.global_position + Vector2(10, 0))
	await _wait(50)
	_check(game.hp == 1 and game.potions == 1, "içerken vurulunca iksir harcanmadı")
	await _tap("potion")
	await _wait(45)
	_check(game.hp == game.max_hp and game.potions == 0, "iksir canı doldurdu (%d/%d)" % [game.hp, game.max_hp])
	await _wait(120)

	# --- 8) Vagon ile hızlı seyahat ---
	game.stations["village_square"] = true
	world.open_travel_menu("courtyard")
	await _wait(2)
	_check(paused, "vagon menüsü açıldı")
	await _shot("09_vagon_menu")
	var ids: Array = world.station_rooms()
	world._on_travel_chosen(ids.find("village_square"))
	await _wait(150)
	_check(world.room.id == "village_square", "the wagon goes to the square")
	_check(player.global_position.distance_to(world.room.station_point) < 24, "mağaradaki durağa inildi")
	await _shot("10_magara")

	# --- 9) Harita ---
	game.visited["tower"] = true
	await _press_event("map")
	await _wait(3)
	_check(world.map_overlay.visible and paused, "M ile harita açıldı")
	await _shot("11_harita")
	await _press_event("map")
	await _wait(3)
	_check(not world.map_overlay.visible and not paused, "M ile harita kapandı")

	# --- 10) Dikenler: ışınlanma yok, içinde kaldıkça dokunulmazlık bitince tekrar hasar ---
	world.debug_travel("corridor")
	await _wait(2)
	for e in get_nodes_in_group("enemy"):  # sadece dikenin hasarı ölçülsün
		e.queue_free()
	await _wait(18)
	var hp_before: int = game.hp
	player.global_position = Vector2(13 * 16 + 8, 18 * 16)
	player.velocity = Vector2.ZERO
	var spike_y := -1.0  # hasarın alındığı yükseklik
	var top := 9999.0
	for i in 40:
		await _wait(1)
		if game.hp < hp_before:
			if spike_y < 0.0:
				spike_y = player.global_position.y
			top = minf(top, player.global_position.y)
	_check(spike_y - top > 8.0 and spike_y - top < 35.0, "diken yukarı savurdu (%.0f piksel)" % (spike_y - top))
	_check(game.hp == hp_before - 1, "diken 1 hasar verdi (%d -> %d)" % [hp_before, game.hp])
	await _wait(60)
	_check(game.hp == hp_before - 1, "dokunulmazken dikende ikinci hasar yok")
	_check(absf(player.global_position.x - (13 * 16 + 8)) < 4.0, "oyuncu olduğu yerde kaldı (ışınlanmadı)")
	await _shot("10b_diken")
	await _wait(80)
	_check(game.hp == hp_before - 2, "dikende kalınca dokunulmazlık bitince tekrar hasar aldı")
	player.global_position = Vector2(8 * 16, 22 * 16 - 11)
	await _wait(170)
	_check(game.hp == hp_before - 2, "dikenden çıkınca hasar kesildi (%d -> %d)" % [hp_before, game.hp])

	# --- 11) Ölüm: son durakta canlanma ---
	game.respawn_room = "courtyard"
	game.set_hp(1)
	player.take_damage(1, player.global_position + Vector2(10, 0))
	await _wait(130)  # ölüm animasyonu
	_check(world.game_over_menu.visible and paused and game.deaths == 1, "Oyun Bitti ekranı açıldı")
	await _shot("12_oyun_bitti")
	world._on_game_over_chosen(0)
	await _wait(100)
	_check(world.room.id == "courtyard", "ölünce avludaki durakta canlanıldı")
	_check(game.hp == game.max_hp, "can doldu (%d/%d)" % [game.hp, game.max_hp])
	_check(game.gold == 35, "altın kaybolmadı")

	# --- 12) Avlunun tavanından kütüphaneye çık, sonra delikten geri düş ---
	player.global_position = Vector2(44 * 16 + 8, 4 * 16 - 11)
	player.velocity = Vector2.ZERO
	await _wait(10)
	Input.action_press("jump")
	await _wait(30)
	Input.action_release("jump")
	_check(world.room.id == "library", "avlu tavanından Unutulmuş Kütüphane'ye çıkıldı")
	await _shot("13_kutuphane")
	await _wait(120)
	_check(world.room.id == "courtyard", "kütüphanedeki delikten avluya geri düşüldü")

	# --- 13) Tükürücü ateş eder, kılıç gölge topunu yok eder ---
	world.debug_travel("dungeon")
	await _wait(5)
	_check(game.stations.has("dungeon"), "zindan durağı keşfedildi")
	player.global_position = Vector2(19 * 16, 22 * 16 - 11)  # yerdeki tükürücünün görüş alanı
	player.velocity = Vector2.ZERO
	var max_shots := 0
	for i in 200:
		await physics_frame
		max_shots = maxi(max_shots, get_nodes_in_group("projectile").size())
		if i == 120:
			await _shot("14_zindan")
	_check(max_shots > 0, "Gölge Tükürücüsü ateş etti")
	for e in get_nodes_in_group("enemy"):  # sadece kılıç ve top ölçülsün
		e.queue_free()
	for p in get_nodes_in_group("projectile"):
		p.queue_free()
	await _wait(70)  # olası hasar dokunulmazlığı bitsin
	var hp_now: int = game.hp
	var ball: Area2D = load("res://scripts/enemies/projectile.gd").new()
	ball.position = player.global_position + Vector2(18 * player.facing, -2)
	ball.velocity = Vector2.ZERO
	world.room.add_child(ball)
	await _wait(2)
	await _tap("attack")
	await _wait(4)
	_check(not is_instance_valid(ball), "kılıç gölge topunu yok etti")
	_check(game.hp == hp_now, "top yok edilince hasar alınmadı")

	# --- 14) Diğer odalar sorunsuz kuruluyor mu? ---
	for id in ["tower", "ramparts", "east_station", "crypt", "sewer", "dungeon", "library"]:
		world.debug_travel(id)
		await _wait(15)
		_check(world.room.id == id and not player.is_dead(), "%s kuruldu" % id)
		if id == "tower" or id == "ramparts":
			await _shot("12_" + id)

	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


# ------------------------------------------------------------------ Yardımcılar

func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(1)


func _press_event(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


func _shot(shot_name: String) -> void:
	if _out == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])


func _first_enemy() -> Node:
	for e in get_nodes_in_group("enemy"):
		if e.get_script().resource_path.ends_with("crawler.gd") and e.is_on_floor():
			return e
	return null


func _enemy_count() -> int:
	return get_nodes_in_group("enemy").size()


func _item_index(id: String) -> int:
	for i in world._wares().size():
		if world._wares()[i]["id"] == id:
			return i
	return -1


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
