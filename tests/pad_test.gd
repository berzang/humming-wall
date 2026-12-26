extends SceneTree
## Oyun kolu testi: sahte kol olaylarıyla oynama, menüler, düğme atama ve ekrandaki adlar.
## Oyuncunun tuş ayarlarını yedekler ve geri yükler. Pencereli çalıştırıp -- <klasör> verilirse görüntü alır.

const SAVE_PATH := "user://controls.cfg"

var _failed := false
var world: Node
var inputs: Node
var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	_run()


func _run() -> void:
	inputs = root.get_node("InputSetup")
	var had := FileAccess.file_exists(SAVE_PATH)
	var backup := FileAccess.get_file_as_string(SAVE_PATH) if had else ""
	inputs.reset_defaults()
	root.get_node("InputSetup").layout = "keys"
	root.get_node("InputSetup")._apply_defaults()
	root.get_node("Game").start_room = "courtyard"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await _wait(60)
	var player: CharacterBody2D = world.player

	# --- Oynama (kol numarası 2: ilk sırada olmayan kol da çalışmalı) ---
	var x0 := player.global_position.x
	_axis(JOY_AXIS_LEFT_X, 0.6)
	for i in 40:
		await physics_frame
	_check(absf(player.velocity.x - player.run_speed) < 1.0, "çubuk yarım itilince de tam hız")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_check(player.global_position.x > x0 + 20.0, "sol çubukla sağa yürüdü")
	_check(inputs.using_pad and inputs.prompt("jump") == "A", "ipuçları kol düğmelerine geçti")
	for i in 20:
		await physics_frame
	var jumps := [0]
	player.jumped.connect(func() -> void: jumps[0] += 1)
	await _button(JOY_BUTTON_A)
	_check(jumps[0] == 1, "A ile zıpladı")
	for i in 60:
		await physics_frame
	var hits := [0]
	player.attacked.connect(func(_d: Vector2) -> void: hits[0] += 1)
	await _button(JOY_BUTTON_X)
	_check(hits[0] == 1, "X ile saldırdı")
	await _shot("p1_hud")

	# --- Harita ---
	await _button(JOY_BUTTON_LEFT_SHOULDER)
	_check(world.map_overlay.visible, "LB haritayı açtı")
	await _button(JOY_BUTTON_B)
	_check(not world.map_overlay.visible and not paused, "B haritayı kapattı")

	# --- Menü ---
	await _button(JOY_BUTTON_START)
	_check(world.pause_menu.visible, "Start duraklattı")
	for v in [0.4, 0.6, 0.7, 0.8, 0.95, 0.9]:
		_axis(JOY_AXIS_LEFT_Y, v)
	await _wait(2)
	_check(world.pause_menu._index == 1, "çubuğun tek itişi menüde tek satır kaydırdı (%d)" % world.pause_menu._index)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _button(JOY_BUTTON_DPAD_DOWN)
	_check(world.pause_menu._index == 2, "D-pad tek satır kaydırdı")
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	var moved := [world.pause_menu._index]
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 900:
		await process_frame
		if world.pause_menu._index != moved[-1]:
			moved.append(world.pause_menu._index)
	_check(moved.size() >= 4, "çubuk basılı tutulunca liste kaymaya devam etti (%s)" % [moved])
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _wait(2)
	world.pause_menu._index = 2
	await _button(JOY_BUTTON_A)
	_check(world.keys_menu.visible, "A ile Kontroller açıldı")
	await _shot("p2_kontroller")

	# --- Atama: zıpla <- B (boş düğme) ---
	await _select("jump")
	await _shot("p3_bekliyor")
	await _button(JOY_BUTTON_B)
	_check(inputs.pad_code("jump") == JOY_BUTTON_B, "zıplama B oldu")
	_check(inputs.key_name("jump") == "Z", "klavye tuşu değişmedi")
	# --- Dolu düğme: saldır <- RT (atılımdaydı) -> yer değiştirir ---
	await _select("attack")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.7)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _wait(2)
	_check(inputs.pad_pretty(inputs.pad_code("attack")) == "RT" and inputs.pad_code("dash") == JOY_BUTTON_X,
			"saldırı RT, atılım X oldu (yer değişti)")
	await _shot("p4_degisti")
	# --- Etkileşim <- Y: iksir D-pad'e düşmez, boş düğme alır ---
	await _select("interact")
	await _button(JOY_BUTTON_Y)
	_check(inputs.pad_code("interact") == JOY_BUTTON_Y and not inputs.PAD_DPAD.has(inputs.pad_code("potion")) \
			and inputs.pad_code("potion") >= 0, "etkileşim Y, iksir %s oldu" % inputs.pad_pretty(inputs.pad_code("potion")))
	await _select("map")
	await _button(JOY_BUTTON_DPAD_LEFT)
	_check(inputs.pad_code("map") == JOY_BUTTON_LEFT_SHOULDER, "D-pad'e atama reddedildi")
	await _select("map")
	await _button(JOY_BUTTON_START)
	_check(inputs.pad_code("map") == JOY_BUTTON_LEFT_SHOULDER and world.keys_menu.visible, "Start ile iptal")
	await _select("move_left")
	await _button(JOY_BUTTON_Y)
	_check(inputs.pad_code("move_left") == JOY_BUTTON_DPAD_LEFT, "kolda hareket sabit")

	# --- Kayıt dosyasından geri yükleme ---
	inputs._apply_defaults()
	inputs._load_saved()
	_check(inputs.pad_code("jump") == JOY_BUTTON_B and inputs.pad_pretty(inputs.pad_code("attack")) == "RT", "kol ayarı kaydedilip yüklendi")

	# --- Menü düğmeleri atamadan etkilenmez ---
	await _button(JOY_BUTTON_B)
	_check(world.pause_menu.visible, "zıplama B olsa da menüde B geri gider")
	await _button(JOY_BUTTON_B)
	_check(not paused, "B ile oyuna dönüldü")
	inputs.reset_defaults()
	_check(inputs.pad_code("jump") == JOY_BUTTON_A and inputs.pad_code("interact") == JOY_BUTTON_DPAD_UP, "varsayılan düğmeler geri geldi")

	# --- Kol koparsa oyun durur ---
	inputs._on_joy_connection(2, false)
	await _wait(2)
	_check(world.pause_menu.visible and paused, "kolun bağlantısı kopunca oyun durdu")
	_check(inputs.prompt("jump") == "Z", "ipuçları klavyeye döndü")
	world.pause_menu.close()

	# --- Düğme adları ---
	_check(inputs.pad_style("Xbox Wireless Controller") == 0 and inputs.pad_style("PS5 Controller") == 1 \
			and inputs.pad_style("DualSense Wireless Controller") == 1 and inputs.pad_style("Nintendo Switch Pro Controller") == 2,
			"Xbox / PlayStation / Nintendo kolları tanınıyor")

	# --- Başlık ekranı: Start oyunu kapatmaz ---
	world.queue_free()
	var intro: Node = load("res://scenes/intro.tscn").instantiate()
	root.add_child(intro)
	await _wait(5)
	intro._show_title()
	intro._set_menu([["", "Emin misin?"], ["back", "Vazgeç"], ["new", "Evet"]])
	await _button(JOY_BUTTON_DPAD_DOWN)
	_check(intro._menu_index == 1, "başlık menüsünde D-pad çalışıyor")
	await _button(JOY_BUTTON_START)
	_check(intro._menu[0][0] != "", "başlıkta Start oyunu kapatmadı, seçimi onayladı")
	await _wait(80 if _out != "" else 1)
	await _shot("p5_baslik")

	inputs.reset_defaults()
	if had:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _select(action: String) -> void:
	for i in inputs.REBINDABLE.size():
		if inputs.REBINDABLE[i][0] == action:
			world.keys_menu._index = i
			world.keys_menu._refresh()
	await _button(JOY_BUTTON_A)


func _axis(axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = 2
	ev.axis = axis
	ev.axis_value = value
	Input.parse_input_event(ev)


func _button(button: JoyButton) -> void:
	for down in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = 2
		ev.button_index = button
		ev.pressed = down
		Input.parse_input_event(ev)
		await physics_frame
		await physics_frame
		await process_frame


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(shot_name: String) -> void:
	if _out == "":
		return
	await _wait(5)
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
