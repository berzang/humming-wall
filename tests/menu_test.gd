extends SceneTree
## Esc menüsü, tuş atama ve kılıç savuruşu testi.
## Oyuncunun kendi tuş ayarlarını (user://controls.cfg) yedekler ve sonunda geri yükler.

const SAVE_PATH := "user://controls.cfg"

var _failed := false
var world: Node
var inputs: Node
var _backup := ""
var _had_backup := false
var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	inputs = root.get_node("InputSetup")
	_had_backup = FileAccess.file_exists(SAVE_PATH)
	if _had_backup:
		_backup = FileAccess.get_file_as_string(SAVE_PATH)
	inputs.reset_defaults()
	root.get_node("InputSetup").layout = "keys"
	root.get_node("InputSetup")._apply_defaults()
	root.get_node("Game").start_room = "courtyard"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await _wait(30)
	var player: CharacterBody2D = world.player

	# --- 0) Hasar sonrası dokunulmazlık (2,5 saniye) ---
	var game := root.get_node("Game")
	var hp0: int = game.hp
	player.take_damage(1, player.global_position + Vector2(10, 0))
	_check(game.hp == hp0 - 1, "hasar alındı (%d -> %d)" % [hp0, game.hp])
	for i in 60:
		await physics_frame
	player.take_damage(1, player.global_position + Vector2(10, 0))
	_check(game.hp == hp0 - 1, "1 saniye sonra hâlâ dokunulmaz")
	for i in 75:
		await physics_frame
	player.take_damage(1, player.global_position + Vector2(10, 0))
	_check(game.hp == hp0 - 1, "2,25 saniyede hâlâ dokunulmaz")
	for i in 25:
		await physics_frame
	player.take_damage(1, player.global_position + Vector2(10, 0))
	_check(game.hp == hp0 - 2, "2,5 saniye dolunca tekrar hasar alınabiliyor")
	for i in 160:
		await physics_frame

	# --- 0b) Vuruş hızı: tuşa sürekli basınca saniyede kaç vuruş? ---
	var count := [0]
	var counter := func(_d: Vector2) -> void: count[0] += 1
	player.attacked.connect(counter)
	for i in 60:
		if i % 4 == 0:
			Input.action_press("attack")
		elif i % 4 == 2:
			Input.action_release("attack")
		await physics_frame
	Input.action_release("attack")
	player.attacked.disconnect(counter)
	_check(count[0] >= 4 and count[0] <= 5, "saniyede %d vuruş (4-5 olmalı)" % count[0])
	for i in 30:
		await physics_frame

	# --- 1) Kılıç savuruşu ---
	var fig: Node2D = player.get_node("Visual/Body/Figure")
	var sprite: AnimatedSprite2D = fig.get("_sprite")
	Input.action_press("attack")
	for i in 3:
		await physics_frame
	Input.action_release("attack")
	await process_frame
	_check(sprite.animation.begins_with("attack"), "saldırınca kılıç animasyonu oynuyor (%s)" % sprite.animation)
	await _shot("m1_savurus")
	for i in 30:
		await physics_frame
	_check(sprite.animation == "idle", "savuruştan sonra duruş animasyonuna döndü (%s)" % sprite.animation)

	# --- 2) Esc menüsü ---
	await _press_action("quit")
	_check(world.pause_menu.visible and paused, "Esc ile duraklatma menüsü açıldı, oyun durdu")
	world._on_pause_chosen(1)
	for i in 3:
		await process_frame
	_check(world.map_overlay.visible and paused, "Esc menüsünden harita açıldı")
	await _press_action("quit")
	_check(world.pause_menu.visible and not world.map_overlay.visible, "harita kapanınca menüye dönüldü")
	world._on_pause_chosen(2)
	await _wait(2)
	_check(world.keys_menu.visible and not world.pause_menu.visible, "Tuşları Ayarla ekranı açıldı")

	# --- 3) Zıpla tuşunu U yap ---
	var jump_index := _index_of("jump")
	world._on_keys_chosen(jump_index)
	await _press_key(KEY_U)
	_check(inputs.key_name("jump") == "U", "zıplama tuşu U oldu (%s)" % inputs.keys_text("jump"))
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_U
	_check(InputMap.event_is_action(ev, "jump"), "U tuşu artık zıplama eylemini tetikliyor")
	_check(FileAccess.file_exists(SAVE_PATH), "tuş ayarı kaydedildi")
	await _shot("m2_tuslar")

	# --- 4) Çakışma: saldırıyı da U yap -> zıplama U'yu kaybeder ---
	world._on_keys_chosen(_index_of("attack"))
	await _press_key(KEY_U)
	_check(inputs.key_name("attack") == "U" and inputs.keys_text("jump") == "(none)", "aynı tuş başka eylemden alındı")

	# --- 5) Esc ile iptal ---
	world._on_keys_chosen(_index_of("map"))
	await _press_key(KEY_ESCAPE)
	_check(inputs.key_name("map") == "Tab", "Esc ile tuş atama iptal edildi (harita hâlâ Tab)")
	_check(world.keys_menu.visible, "iptal tuş ekranını kapatmadı")

	# --- 6) Varsayılanlar ---
	world._on_keys_chosen(inputs.REBINDABLE.size() + 1)
	await _wait(2)
	_check(inputs.key_name("jump") == "Z" and inputs.key_name("attack") == "X" and inputs.key_name("dash") == "Shift", "varsayılan tuşlar geri geldi (Z / X / Shift)")

	# --- 7) Geri -> duraklatma menüsü -> Esc -> oyun devam ---
	await _press_action("quit")
	_check(world.pause_menu.visible and not world.keys_menu.visible, "Esc ile duraklatma menüsüne dönüldü")
	await _press_action("quit")
	_check(not world.pause_menu.visible and not paused, "Esc ile oyuna dönüldü")

	_restore()
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _restore() -> void:
	if _had_backup:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		f.store_string(_backup)
		f.close()
	elif FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _shot(shot_name: String) -> void:
	if _out == "":
		return
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])


func _index_of(action: String) -> int:
	for i in inputs.REBINDABLE.size():
		if inputs.REBINDABLE[i][0] == action:
			return i
	return -1


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _press_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(2)


func _press_key(key: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(2)
	var up := InputEventKey.new()
	up.physical_keycode = key
	up.keycode = key
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(2)


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
