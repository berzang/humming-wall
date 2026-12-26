extends SceneTree
## Final testi: 2. boss sonrası görev, Lenny'nin sırrı, taht odası, Morvath'ın evreleri, ölüm ve son ekran.
## Ekran görüntüsüyle: Godot.exe --path <proje> -s res://tests/final_test.gd -- <klasör>

var _failed := false
var _out := ""
var _god := true
var game: Node
var world: Node
var player: CharacterBody2D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	game = root.get_node("Game")
	game.start_room = "market"
	create_timer(400.0).timeout.connect(func() -> void:
		print("SONUC: BASARISIZ (takıldı)")
		quit())
	physics_frame.connect(func() -> void:
		if _god and is_instance_valid(player):
			player.set("_invuln", 0.2)
	)
	change_scene_to_file("res://scenes/main.tscn")
	_run()


func _run() -> void:
	await _wait(60)
	world = current_scene
	player = world.player
	game.flags["tutorial_done"] = true
	game.flags["met_lenny"] = true
	game.abilities["dash"] = true
	game.bosses["warden"] = true
	_check(game.current_quest() == "Her memories: 0/3", "2. boss'tan önce final görevi yok")
	_check(not world.map_overlay._shown(RoomDB.ROOMS["throne"]), "taht odası haritada gizli")

	# --- Kuzgun ölünce görev ---
	world.debug_travel("raven_aerie")
	await _wait(10)
	var raven := _enemy("raven.gd")
	raven._state = 2
	raven.take_hit(999, Vector2.RIGHT)
	await _wait(120)
	_check(game.has_ability("double_jump"), "kuzgun çift zıplama verdi")
	_check(game.current_quest() == "Return to Lenny", "görev: Lenny'ye geri dön")
	await _wait(60)
	await _wait(130)  # biten görev 2 saniye yeşil kalır
	_check(world.hud._quest_text == "Return to Lenny" and world.hud._quest_alpha > 0.9, "görev ekranda yazıyor")
	var seen := false
	for i in 700:
		await _wait(1)
		if "You are ready" in world.hud._toast.text:
			seen = true
			break
	_check(seen, "'Artık hazırsın. Lenny'ye geri dön.' yazısı çıktı")
	await _wait(30)
	await _shot("f1_hazirsin")

	# --- Lenny yeri söyler ---
	world.debug_travel("market")
	await _wait(60)
	world.talk_to_merchant()
	await _wait(3)
	_check(world.dialog.visible and game.flags.has("lenny_told"), "Lenny sırrını anlatıyor")
	await _wait(120)
	await _shot("f2_lenny")
	await _finish_dialog()
	_check(world._shop_menu.visible, "konuşmadan sonra dükkân açıldı")
	world._shop_menu.close()
	_check(game.current_quest() == "Find Morvath", "görev: Morvath'ı bul")
	world.map_overlay.open()
	await _wait(40)
	await _shot("f3_harita")
	world.map_overlay.close()
	player.global_position = Vector2(34 * 16, 12 * 16 - 11)
	await _wait(60)
	await _shot("f4_tirmanis")

	# --- Taht odası ---
	game.respawn_room = "cave"
	player.global_position = Vector2(3 * 16, 10 * 16 - 11)
	await _hold("move_left", 40)
	await _wait(30)
	_check(world.room.id == "throne", "sol üst kapıdan taht odasına girildi")
	_check(game.respawn_room == "courtyard", "ölünce avludaki durağa dönülecek")
	await _shot("f5_taht")
	await _hold("move_left", 70)
	await _wait(10)
	_check(world.dialog.visible, "dövüşten önce konuşma var")
	await _wait(80)
	await _shot("f6_konusma")
	await _finish_dialog()
	await _wait(20)
	var boss := _enemy("morvath.gd")
	_check(world.room._barriers.size() > 0 and boss._state == 2, "kapı kilitlendi, dövüş başladı")

	# --- Ölüm: Oyun Bitti, sonra ikinci denemede konuşma yok ---
	_god = false
	player._invuln = 0.0
	game.set_hp(1)
	player.take_damage(1, player.global_position + Vector2(10, 0))
	await _wait(130)  # ölüm animasyonu
	_check(world.game_over_menu.visible, "Oyun Bitti ekranı açıldı")
	await _shot("f7_oyun_bitti")
	world._on_game_over_chosen(0)
	await _wait(90)
	_check(world.room.id == "courtyard" and game.hp == game.max_hp, "avluda dolu canla canlandı")
	_god = true
	world.debug_travel("throne")
	player.global_position = Vector2(560, 22 * 16 - 11)
	await _wait(20)
	boss = _enemy("morvath.gd")
	_check(not world.dialog.visible and boss._state != 0, "ikinci denemede konuşma atlandı")

	# --- Evreler ve saldırılar ---
	var states := {}
	await _watch(boss, 60 * 14, states, 1)
	_check(states.has(4) and states.has(8), "1. evre: pençe ve gölge topu")
	_check(not states.has(5) and not states.has(7), "1. evrede dalga ve hücum yok")
	while boss._phase == 1:
		boss.take_hit(1, Vector2.RIGHT)
	_check(boss._phase == 2, "2. evre başladı")
	await _watch(boss, 60 * 40, states, 2)
	_check(states.has(5) and states.has(7), "2. evre: yüksek dalga ve hücum")
	while boss._phase == 2:
		boss.take_hit(1, Vector2.RIGHT)
	_check(boss._phase == 3 and boss._state == 10, "3. evre: Runa ışığıyla sersemletti")
	await _wait(12)
	await _shot("f8_runa_isik")
	await _watch(boss, 60 * 40, states, 3)
	_check(states.has("simsek"), "3. evre: şimşek düştü")

	# --- Zafer ---
	game.flags["runa_ring"] = true
	for id: String in load("res://scripts/story/memories.gd").ORDER:  # gerçek son
		game.flags["memory:" + id] = true
	boss.take_hit(999, Vector2.RIGHT)
	_god = false
	for i in 900:
		await _wait(1)
		if world.dialog.visible:
			break
	_check(world.dialog.visible and world.room._backdrops[0].dawn == 1.0, "gün doğdu, Runa konuşuyor")
	await _wait(60)
	await _shot("f9_kurtulus")
	await _finish_dialog()
	for i in 900:
		await _wait(1)
		if current_scene and current_scene.has_method("stats_text"):
			break
		if is_instance_valid(world) and world.dialog.visible:  # gerçek sonun ikinci konuşması
			await _shot("f9b_yeniden")
			await _finish_dialog()
	_check(current_scene.has_method("stats_text") and game.bosses.has("morvath"), "SON ekranı açıldı")
	for i in 400:
		await _wait(1)
		if current_scene._ready_for_input:
			break
	print("  ", current_scene.stats_text())
	await _shot("f10_son")
	current_scene._choose()
	await _wait(90)
	_check(current_scene.get("room") != null and current_scene.room.id == "market" and game.bosses.is_empty(), "Yeni Oyun sıfırdan başladı")
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


## Boss'u izler: hangi durumlara girdiğini not eder, oyuncu ara sıra zıplar.
func _watch(boss: Node, frames: int, states: Dictionary, phase: int) -> void:
	var shots := {}
	for i in frames:
		await _wait(1)
		states[boss._state] = true
		for n in world.room.get_children():
			if n.get_script() and n.get_script().resource_path.ends_with("lightning.gd"):
				states["simsek"] = true
				if n._struck and not shots.has("s"):
					shots["s"] = true
					await _shot("f_simsek")
		if boss._state in [4, 6, 7] and boss._timer < 0.3 and not shots.has(boss._state):
			shots[boss._state] = true
			await _shot("f_evre%d_durum%d" % [phase, boss._state])
		if boss._state == 9 and boss._last_attack == "wave" and not shots.has("w"):
			shots["w"] = true
			await _wait(10)
			await _shot("f_dalga")
		if i % 70 == 0:
			Input.action_press("jump")
		elif i % 70 == 20:
			Input.action_release("jump")
	Input.action_release("jump")


func _finish_dialog() -> void:
	for i in 40:
		if not world.dialog.visible:
			return
		await _key("jump")


func _enemy(file: String) -> Node:
	for e in get_nodes_in_group("enemy"):
		if e.get_script().resource_path.ends_with(file) and not e.is_queued_for_deletion():
			return e
	return null


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await _wait(frames)
	Input.action_release(action)


func _key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame
		await process_frame


func _shot(shot_name: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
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
