extends SceneTree
## Kayıt, Lenny, tabela ve kilitli kapı testi. Oyuncunun gerçek kaydına dokunmaz (ayrı dosya kullanır).
## Ekran görüntüsü: pencereli çalıştır, -- <klasör>

const TEST_SAVE := "user://test_kayit.dat"

var _failed := false
var _out := ""
var game: Node
var world: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	game = root.get_node("Game")
	game.save_path = TEST_SAVE
	DirAccess.remove_absolute(TEST_SAVE)
	create_timer(90.0).timeout.connect(func() -> void:
		print("SONUC: BASARISIZ (takıldı)")
		quit())
	_run()


func _run() -> void:
	# --- Kayıt kapalıyken (testler, F6) dosya yazılmaz ---
	game.save_game()
	_check(not game.has_save(), "kayıt kapalıyken dosya oluşmuyor")

	# --- Başlık: kayıt yokken Yeni Oyun ---
	var intro: Node = await _open_title()
	_check(intro._menu[0][0] == "new", "kayıt yokken menü Yeni Oyun ile başlıyor")
	intro._choose()
	_check(intro._menu[0][0] == "normal" and intro._menu[1][0] == "easy", "Normal or Easy is asked first")
	intro._choose()
	await _enter_world()
	_check(world.room.id == "forest" and game.has_save(), "yeni oyun başladı ve kaydedildi")

	# --- Görev ve Lenny ---
	game.flags["tutorial_done"] = true
	world.debug_travel("market")
	await _wait(60)
	var player: CharacterBody2D = world.player
	player.global_position = Vector2(22 * 16 + 8, 36 * 16 - 11)
	await _wait(60)
	_check(world.hud._quest_alpha > 0.9, "Speak to Lenny görevi görünüyor")
	await _shot("v1_lenny_gorev")
	await _tap("interact")
	_check(world.dialog.visible and paused, "Lenny konuşuyor, oyun durdu")
	await _wait(150)
	await _shot("v2_lenny_konusma")
	for i in 10:
		if world.dialog.visible:
			await _key("jump")
	await _wait(3)
	_check(world._shop_menu.visible and game.flags.has("met_lenny"), "konuşmadan sonra dükkân açıldı, görev bitti")
	await _shot("v3_market")
	await _key("quit")
	await _wait(30)
	await _tap("interact")
	_check(world._shop_menu.visible and not world.dialog.visible, "ikinci sefer doğrudan dükkân açılıyor")
	await _key("quit")

	# --- Durak canı doldurmaz ---
	game.gold = 123
	game.set_hp(2)
	world.player.safe = true  # mağaradaki düşmanlar canı değiştirmesin
	world.debug_travel("cave")
	await _wait(200)
	_check(game.hp == 2, "mağara durağına inince böcek saldırmıyor (can %d)" % game.hp)
	player.global_position = Vector2(3 * 16 + 8, 22 * 16 - 11)
	await _wait(10)
	await _tap("interact")
	_check(paused and game.hp == 2 and game.respawn_room == "cave", "durak canı doldurmadı, kayıt noktası oldu")
	await _key("quit")
	await _wait(5)

	# --- Kilitli kapı ---
	var hud: Node = world.hud
	game.collect_piece(1, "library")
	player.global_position = Vector2(35 * 16, 19 * 16 - 11)
	await _wait(20)
	_check("2 pieces" in hud._toast.text, "eksik anahtar sayısı yazıyor: %s" % hud._toast.text)
	await _wait(30)
	await _shot("v4_kapi")
	player.global_position = Vector2(26 * 16, 19 * 16 - 11)
	await _wait(10)
	game.collect_piece(1, "east_station")
	game.collect_piece(1, "dungeon")
	player.global_position = Vector2(35 * 16, 19 * 16 - 11)
	await _wait(38)
	await _shot("v5_kilit")
	_check(world.room.cell(37, 18) == "X", "animasyon sürerken kapı hâlâ kapalı")
	await _wait(60)
	_check(world.room.cell(37, 18) == "." and player.input_enabled, "kapı açıldı, kontrol geri geldi")
	await _shot("v6_kapi_acik")

	# --- Çık ve devam et ---
	game.potions = 1
	game.bosses["warden"] = true
	game.abilities["dash"] = true
	world._on_pause_chosen(6)
	await _wait(5)
	game.new_game()  # bellekteki durum silinsin: her şey dosyadan gelmeli
	intro = current_scene
	for i in 60:
		if intro and intro.has_method("_choose"):
			break
		await _wait(1)
		intro = current_scene
	_check(intro._menu[0][0] == "continue", "kayıt varken başlıkta Devam Et var")
	await _wait(90)
	await _shot("v7_baslik")
	intro._move_menu(1)
	intro._choose()
	await _wait(3)
	_check(intro._menu[intro._menu_index][0] == "back", "Yeni Oyun önce soruyor, seçili olan Vazgeç")
	await _shot("v8_emin_misin")
	intro._choose()
	intro._choose()
	await _enter_world()
	_check(world.room.id == "cave", "son duraktan devam edildi (%s)" % world.room.id)
	_check(game.gold == 123 and game.hp == 2 and game.potions == 1, "altın, can, iksir geri geldi (%d, %d, %d)" % [game.gold, game.hp, game.potions])
	_check(game.bosses.has("warden") and game.abilities.has("dash") and game.flags.has("seal_open") and game.flags.has("met_lenny"),
			"boss, yetenek, kapı ve görev geri geldi")
	_check(world.room.cell(37, 18) == ".", "açılan kapı açık kaldı")

	# --- Tabelalar ---
	player = world.player
	for s: Array in [["corridor", 24, 22], ["courtyard", 43, 22], ["warden_hall", 38, 12]]:
		world.debug_travel(s[0])
		player.global_position = Vector2(s[1] * 16, s[2] * 16 - 11)
		await _wait(130)
		_check(_sign() != null and _sign().visible, "%s tabelası görünüyor" % s[0])
		await _shot("v9_tabela_" + s[0])
	game.bosses.clear()
	world.debug_travel("warden_hall")
	await _wait(10)
	_check(not _sign().visible, "boss yenilmeden tabela görünmüyor")

	await _new_game_shows_story()

	# --- Bozuk kayıt oyunu çökertmez ---
	game.save_enabled = false
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_var({"version": 1, "gold": "çok"})
	f.close()
	_check(not game.has_save() and not game.load_game(), "bozuk kayıt yok sayılıyor")
	DirAccess.remove_absolute(TEST_SAVE)
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _open_title() -> Node:
	change_scene_to_file("res://scenes/intro.tscn")
	for i in 300:
		await _wait(1)
		if current_scene and current_scene.has_method("_show_title"):
			break
	await _wait(3)
	current_scene._show_title()
	return current_scene


func _enter_world() -> void:
	for i in 200:
		await _wait(1)
		if current_scene and current_scene.get("player") != null:
			break
	world = current_scene
	await _wait(60)


func _sign() -> Node:
	for n in world.room.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with("sign.gd"):
			return n
	return null


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(3)


func _key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame
		await process_frame


## Kayıt varken Yeni Oyun: önce hikâye oynar, geçilince oyun başlar.
func _new_game_shows_story() -> void:
	var intro: Node = await _open_title()
	intro._move_menu(1)
	intro._choose()
	intro._move_menu(1)
	_check(intro._menu[intro._menu_index][0] == "new", "Yeni Oyun seçili")
	intro._choose()
	intro._move_menu(1)
	intro._choose()  # Easy
	await _wait(20)
	_check(intro._state == 0 and intro._timeline.is_running(), "kayıt varken Yeni Oyun hikâyeyi gösteriyor")
	intro._show_title()  # oyuncu sahneyi geçti
	await _enter_world()
	_check(world.room.id == "forest" and game.bosses.is_empty(), "hikâyeden sonra yeni oyun başladı")
	_check(game.easy() and game.max_hp == 5, "Easy: two more hearts")


func _shot(shot_name: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
