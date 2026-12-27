extends Node2D
## Oyun dünyası: aktif oda, oyuncu, kamera sınırları, oda geçişleri, ölüm,
## HUD, harita, market ve vagon (hızlı seyahat) menüleri.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const HudScript := preload("res://scripts/ui/hud.gd")
const DialogScript := preload("res://scripts/ui/dialog.gd")
const MapScript := preload("res://scripts/ui/map_overlay.gd")

const ESCAPE_TALK := [
	["Aren", "Ember! They took you too, to pull their wagons."],
	["Bram", "Aren! The whole mountain is coming down. The wagon road behind the altar leads up into the castle."],
	["Bram", "There is a gate on it. Somebody has to hold it open."],
	["Aren", "Bram. Come with me."],
	["Bram", "Tell my boys I died in the mine. Do not tell them why. Now ride!"],
]
const FREE_TALK := [
	["Runa", "It is falling off. I can feel my fingers again."],
	["Aren", "Why did you never tell me?"],
	["Runa", "I was afraid you would look at me the way you look at that wall."],
	["Aren", "I thought you just had cold hands."],
	["Runa", "Listen, Aren. The humming has stopped."],
	["Aren", "The people in the wall?"],
	["Runa", "He did not let them die before they were dark. Now they can sleep."],
	["Runa", "Take me home. We are late for our wedding."],
]

var room: Room
var player: Player
var hud: CanvasLayer
var map_overlay: CanvasLayer

var _holder: Node2D
var _fade: ColorRect
var _fade_caption: Label
var _busy := false
var _door_block := 0.0  ## Odaya girer girmez aynı kapıdan geri dönülmesin (saniye)
var _door_waits := ""       ## A door he ran into while it was still blocked
var _shop_menu: ListMenu
var _travel_menu: ListMenu
var _travel_ids: Array[String] = []
var pause_menu: ListMenu
var keys_menu: ListMenu
var _leaving := false
var dialog: CanvasLayer
var _autosave := 0.0
var game_over_menu: ListMenu
var sound_menu: SoundMenu
var _seller := ""
var _in_scene := false
var _was_safe := false
var _scene_tween: Tween
var _forge_after_talk := false
var _shop_after_talk := false  ## Lenny ile konuşma bitince dükkân açılsın
var memory: MemoryScene
var _map_from_pause := false  ## Harita Esc menüsünden açıldı: kapanınca menüye dön


func _ready() -> void:
	add_to_group("world")
	var continuing := Game.continue_requested and Game.load_game()
	Game.continue_requested = false
	if not continuing and not Game.keep_state:
		Game.new_game()
	_holder = Node2D.new()
	_holder.name = "RoomHolder"
	add_child(_holder)
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.died.connect(_on_player_died)
	_build_ui()
	if continuing or Game.keep_state:
		_load_room(Game.respawn_room, "", true)
	else:
		_load_room(Game.start_room, "")
	Game.keep_state = false
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)


func _build_ui() -> void:
	hud = HudScript.new()
	add_child(hud)
	map_overlay = MapScript.new()
	map_overlay.world = self
	add_child(map_overlay)
	map_overlay.closed.connect(func() -> void:
		if _map_from_pause:
			_map_from_pause = false
			open_pause()
	)

	dialog = DialogScript.new()
	add_child(dialog)
	dialog.finished.connect(func() -> void:
		if _forge_after_talk:
			_forge_after_talk = false
			open_shop("smith")
		if _shop_after_talk:
			_shop_after_talk = false
			open_shop()
	)
	memory = MemoryScene.new()
	add_child(memory)
	memory.finished.connect(play_room_music)
	_shop_menu = ListMenu.new()
	add_child(_shop_menu)
	_shop_menu.chosen.connect(_on_shop_chosen)
	_travel_menu = ListMenu.new()
	add_child(_travel_menu)
	_travel_menu.chosen.connect(_on_travel_chosen)
	pause_menu = ListMenu.new()
	add_child(pause_menu)
	pause_menu.chosen.connect(_on_pause_chosen)
	game_over_menu = ListMenu.new()
	add_child(game_over_menu)
	game_over_menu.chosen.connect(_on_game_over_chosen)
	game_over_menu.closed.connect(func() -> void:
		if not _leaving:
			_respawn()
	)
	sound_menu = SoundMenu.new()
	add_child(sound_menu)
	sound_menu.closed.connect(func() -> void:
		if not _leaving:
			open_pause()
	)
	keys_menu = ListMenu.new()
	add_child(keys_menu)
	keys_menu.chosen.connect(_on_keys_chosen)
	keys_menu.closed.connect(func() -> void:
		if not _leaving:
			open_pause()  # tuş ekranından Esc / Geri -> duraklatma menüsüne dön
	)
	keys_menu.header = ["Keyboard", "Controller"]
	InputSetup.device_changed.connect(func() -> void:
		if keys_menu.visible:  # kol takıldı/çıktı: adlar ve bağlantı yazısı yenilensin
			keys_menu.set_subtitle(_pad_status())
			keys_menu.set_items(_keys_items())
	)
	InputSetup.pad_lost.connect(func() -> void:
		if not get_tree().paused and not _busy:
			open_pause()
			pause_menu.show_message("The controller was disconnected.", Color(1.0, 0.7, 0.5), 4.0)
	)

	# Ekran kenarlarını hafifçe karartan vinyet (HUD'un altında)
	var vignette_layer := CanvasLayer.new()
	vignette_layer.layer = 4
	add_child(vignette_layer)
	var vignette := TextureRect.new()
	vignette.texture = Art.vignette_texture()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_layer.add_child(vignette)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 30
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)
	_fade_caption = Label.new()
	_fade_caption.position = Vector2(0, 170)
	_fade_caption.size = Vector2(640, 20)
	_fade_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade_caption.add_theme_font_size_override("font_size", 15)
	_fade_caption.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	_fade_caption.modulate.a = 0.0
	fade_layer.add_child(_fade_caption)


# ------------------------------------------------------------------ Odalar

## Odayı sıfırdan kurar (düşmanlar böylece yenilenir) ve oyuncuyu yerleştirir.
## door: girilen kapının harfi ("" ise başlangıç noktası). at_station: vagon durağına in.
func _load_room(room_id: String, door: String, at_station := false) -> void:
	player.stop_riding()
	player.drop_flame()
	if room:
		_holder.remove_child(room)
		room.queue_free()
	room = Room.new()
	room.setup(room_id)
	_holder.add_child(room)
	room.door_entered.connect(_on_door_entered)

	hud.clear_toast()
	hud.hide_boss()  # dövüş ortasında ölünce / çıkınca can çubuğu kalmasın
	play_room_music()
	if room.data.has("respawn"):
		Game.respawn_room = room.data["respawn"]  # son boss'ta ölünce yakındaki durağa dön
	var first_visit := not Game.visited.has(room_id)
	Game.visited[room_id] = true
	Game.chapter = room.chapter
	if room.has_station and (Game.respawn_room == Game.START_ROOM or RoomDB.WORLD.has(room_id)):
		Game.respawn_room = room_id  # ilk bulunan durak: ölünce eğitim odasına dönülmesin

	var pos := room.safe_point()
	var side := ""
	if at_station and room.has_station:
		pos = room.station_point
	elif door != "":
		var spawn := room.door_spawn(door)
		pos = spawn["pos"]
		side = spawn["side"]
	elif room.start_point != Vector2.ZERO:
		pos = room.start_point
	player.place_at(pos, side)

	var cam := player.camera
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = room.w * Room.TILE
	cam.limit_bottom = room.h * Room.TILE
	cam.reset_physics_interpolation()
	cam.reset_smoothing()

	Game.save_game()
	_door_block = 0.25
	_door_waits = ""
	if first_visit:
		hud.show_room_title(room.data["name"])
		if room.data.has("story"):
			hud.show_lines(room.data["story"])
		if room.data.has("hint"):
			hud.show_toast(room.data["hint"], 4.5)


## Emniyet: oyuncu bir şekilde odanın dışına çıkarsa güvenli noktaya geri koy.
func _physics_process(delta: float) -> void:
	_door_block = maxf(_door_block - delta, 0.0)
	if _door_block <= 0.0 and _door_waits != "":
		var letter := _door_waits
		_door_waits = ""
		if room and room.doors.has(letter) and room.doors[letter]["rect"].grow(48.0).has_point(player.global_position) \
				and not Rect2(Vector2.ZERO, room.size_px()).grow(-20.0).has_point(player.global_position):
			_on_door_entered(letter)
	_autosave += delta
	Game.play_time += delta
	if _autosave > 10.0:
		_autosave = 0.0
		Game.save_game()
	if room and not _busy and not player.riding and not Rect2(Vector2.ZERO, room.size_px()).grow(80.0).has_point(player.global_position):
		push_warning("The player left room %s, moving back." % room.id)
		player.place_at(room.safe_point(), "")


func _on_door_entered(letter: String) -> void:
	if _busy or player.is_dead():
		return
	if _door_block > 0.0:
		_door_waits = letter  # he has turned back at once, e.g. with a dash
		return
	var target: Array = room.data["doors"].get(letter, [])
	if target.is_empty():
		return
	var closed: Array = room.data.get("closed", {}).get(letter, [])
	if not closed.is_empty() and Game.visited.has(closed[0]):
		_turn_back(closed[1])
		return
	_transition(func() -> void: _load_room(target[0], target[1]))


## Hob talks first, then he shows what he can do.
func open_forge(lines: Array) -> void:
	if get_tree().paused or _busy:
		return
	_forge_after_talk = true
	dialog.open("Hob", lines)


## A way that is lost for good ("closed" in rooms.gd: door -> [visited room, text]).
func _turn_back(text: String) -> void:
	_transition(func() -> void: player.place_at(player.global_position + Vector2(-60, -10), ""), 0.3, 0.3)
	hud.show_toast(text, 3.0)


## Ekranı karartır, load_fn'yi çalıştırır, ekranı açar. Bu sırada oyuncu donar.
func _transition(load_fn: Callable, fade_out := 0.14, fade_in := 0.205, hold := 0.0, caption := "") -> void:
	_busy = true
	player.input_enabled = false
	player.set_physics_process(false)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, fade_out)
	if caption != "":
		t.tween_callback(func() -> void: _fade_caption.text = caption)
		t.tween_property(_fade_caption, "modulate:a", 1.0, 0.25)
	t.tween_callback(load_fn)
	if hold > 0.0:
		t.tween_interval(hold)
	if caption != "":
		t.tween_property(_fade_caption, "modulate:a", 0.0, 0.25)
	t.tween_property(_fade, "color:a", 0.0, fade_in)
	t.tween_callback(func() -> void:
		_busy = false
		player.input_enabled = true
		player.set_physics_process(true)
	)


func play_room_music() -> void:
	if room.style == "storm":
		Sound.music("title" if Game.bosses.has("morvath") else "")  # Morvath'tan önce sessizlik
	elif room.style == "town":
		Sound.music("town" if room.is_safe() else "town_dark")
	elif room.style == "home":
		Sound.music("memory")
	elif room.style in ["cave", "dungeon"] or room.id in ["crypt", "dungeon"]:
		Sound.music("depths")
	else:
		Sound.music("crystal" if room.style == "crystal" or room.id == "terrace" else "castle")


## Can bitti: "Oyun Bitti" ekranı açılır.
func _on_player_died() -> void:
	_busy = true
	Game.deaths += 1
	Sound.music("")
	await get_tree().create_timer(0.35).timeout
	await get_tree().physics_frame  # menü fizik karesinde açılsın (yoksa havadaki altınlar için motor uyarı basıyor)
	game_over_menu.open("The Dark Takes You", "Get up, Aren. She is still waiting.", [
		{"text": "Get Up Again", "enabled": true, "note": "You wake at the last wagon station, with everything you carried."},
		{"text": "Rest for Today", "enabled": true, "note": "Your journey is saved."},
	], "Up/Down: select    {ok}: confirm")


func _on_game_over_chosen(index: int) -> void:
	if index == 0:
		game_over_menu.close()  # kapanınca _respawn() çağrılır
	else:
		_go_to_title(game_over_menu)


func _go_to_title(menu: ListMenu) -> void:
	_leaving = true
	menu.close()
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/intro.tscn")


## Son durakta dolu canla yeniden başlar.
func _respawn() -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.3)
	t.tween_callback(func() -> void:
		Game.heal_full()
		player.revive()
		_load_room(Game.respawn_room, "", true)
	)
	t.tween_property(_fade, "color:a", 0.0, 0.45)
	t.tween_callback(func() -> void: _busy = false)


# ------------------------------------------------------------------ Market

## Lenny ile ilk konuşma dükkânı anlatır; sonrakilerde doğrudan dükkân açılır.
func talk_to_merchant() -> void:
	if get_tree().paused or _busy:
		return
	if Game.bosses.has("raven") and not Game.flags.has("lenny_told"):
		_lenny_tells_secret()
		return
	if Game.flags.has("met_lenny"):
		open_shop()
		return
	_shop_after_talk = true
	Game.flags["met_lenny"] = true
	if RoomDB.WORLD.has(room.id):
		dialog.open("Lenny", People.LENNY_FIRST)
		return
	dialog.open("Lenny", [
		"You look terrible, lad. Runa walked past me this morning. She asked me what my name was.",
		"Morvath took her memories of you and hid them in three places: with his captain, with his raven, and with your old horse. Bring back all three, and she will know you.",
		"Bring me the gold you find. I sharpen swords, mend hearts and sell potions: press %s to drink one. Now go and get her back." % InputSetup.prompt("potion"),
	])


## 2. boss'tan sonra Lenny, Morvath'ın yerini söyler (haritada da işaretlenir).
func _lenny_tells_secret() -> void:
	Game.flags["met_lenny"] = true
	Game.flags["lenny_told"] = true
	Game.save_game()
	_shop_after_talk = true
	dialog.open("Lenny", [
		"I found him, lad! At night I hear steps above my ceiling. Morvath is up there, and he has Runa in a cage.",
		"The door is at the top of my shop, on the left. You need the wings and the dash to reach it.",
		"But listen. His curse does not die with him. It goes into the one who gives her memories back.",
		"You carry all three of her memories. She will know you. Go." if Memories.complete() \
				else "You carry %d of her 3 memories. You can go now, but she will not know you until you have them all." % Memories.count(),
	])
	room.refresh_doors()


## A boss gave a memory back: wait for the dust to settle, then show it. Tests without a screen only set the flag.
func remember(id: String) -> void:
	if RoomDB.WORLD.has(room.id) or not id in Memories.ORDER:
		return  # this boss guards something else
	Game.flags["memory:" + id] = true
	Game.save_game()
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(2.2).timeout
	if not _busy and not get_tree().paused and not player.is_dead():
		memory.show_memory(id)


## Ember carries the player to the sea (ember.gd -> ride.gd).
func start_ride() -> void:
	if _busy or get_tree().paused:
		return
	if RoomDB.WORLD.has(room.id):
		if not Game.flags.has("freed:fiddler"):
			await say([["Aren", "Ember! They took you too, to pull their wagons."], ["Aren", "Wait for me, girl. Jory is still up there. I will not leave him in the mine."]])
			return
		await say(ESCAPE_TALK)
		_transition(func() -> void:
			_load_room("escape", "")
			var ride := Ride.new()
			ride.mine = true
			room.add_child(ride)
			ride.begin(player)
			hud.show_toast(Lang.t("%s: jump. The mine is falling in behind you!") % InputSetup.prompt("jump"), 3.0), 0.3, 0.3)
		return
	_transition(func() -> void:
		_load_room("ride", "")
		var ride := Ride.new()
		room.add_child(ride)
		ride.begin(player)
		hud.show_toast("%s: jump. Do not let the darkness catch you!" % InputSetup.prompt("jump"), 3.0), 0.3, 0.3)


func finish_ride() -> void:
	if _busy:
		return
	if RoomDB.WORLD.has(room.id):
		_transition(func() -> void: _load_room("castle_tower", ""), 0.8, 0.6)
		return
	var first := not Memories.has("ember")
	_transition(func() -> void:
		_load_room("sunken_road", "")
		for n in room.get_children():
			if n.get_script() == Room.EmberScript:
				player.place_at(n.position + Vector2(-46, -11), "left"), 0.8, 0.5)
	if first:
		Game.abilities["wall_grip"] = true
		hud.show_lines(["New ability: Wall Grip  -  hold towards a wall to slide, press %s to jump off it" % InputSetup.prompt("jump")])
		remember("ember")


## All street lamps burn (lamp.gd): the monsters leave and the people come back.
func town_wakes() -> void:
	Game.save_game()
	_transition(func() -> void: _load_room(room.id, "a"), 0.8, 0.8)
	await get_tree().create_timer(1.8).timeout
	listen("Townsperson", ["Light! The street is light again! I know this street. I live here!",
			"Runa used to do this every evening. Here, take this bag. You can carry one more potion now."])


## Echoes in the rooms (echo.gd).
func listen(speaker: String, lines: Array) -> void:
	if not get_tree().paused and not _busy:
		dialog.open(speaker, lines)


## Konuşma kutusunu açar ve bitmesini bekler. Satırlar: [konuşan, yazı]
func say(lines: Array) -> void:
	dialog.open("", lines)
	await dialog.finished


## Son boss yenildi: kafes kırılır, gün doğar, Runa ile konuşulur ve son ekrana geçilir.
func morvath_defeated() -> void:
	_busy = true
	player.safe = true
	player.input_enabled = false
	hud.hide_boss()
	Sound.music("title")
	var cage := get_tree().get_first_node_in_group("cage")
	var new_story := RoomDB.WORLD.has(room.id)
	await cage.break_open().finished
	# Ekran kararırken şövalyeyi Runa'nın yanına getir, sonra gün doğsun
	await create_tween().tween_property(_fade, "color:a", 1.0, 0.4).finished
	room.unlock_doors()
	if new_story:
		cage.come_down(400.0)
	player.place_at(Vector2(434.0 if new_story else cage.global_position.x + 34.0, 22 * Room.TILE - 11), "")
	player.facing = -1
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)
	if new_story:
		await _homecoming()
		return
	if Memories.complete():
		await room.make_dawn().finished  # the storm ends only with the true ending
	else:
		await get_tree().create_timer(1.0).timeout
	if Memories.complete():
		await _true_ending()
		Game.bosses["morvath"] = true
	else:
		await say(_stranger())
		Game.flags["first_ending"] = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 1.5)
	await t.finished
	Game.heal_full()
	Game.respawn_room = "courtyard"
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/ending.tscn")


## The end of the story: Runa is free, those in the wall find peace, and the two go home.
func _homecoming() -> void:
	room.make_dawn()
	await get_tree().create_timer(1.6).timeout
	await say(FREE_TALK)
	await create_tween().tween_property(_fade, "color:a", 1.0, 1.2).finished
	Game.bosses["morvath"] = true
	Game.flags["home"] = true
	Game.heal_full()
	_load_room("village_street", "")
	Game.respawn_room = "village_square"
	Game.save_game()
	Sound.music("title")
	hud.visible = false
	player.input_enabled = false
	player.place_at(Vector2(50.8 * Room.TILE, 22 * Room.TILE - 11), "")  # under the arch
	player.facing = -1
	var runa := Figure.new()
	runa.kind = Figure.Kind.RUNA
	runa.position = Vector2(48.0 * Room.TILE, 22 * Room.TILE)
	room.add_child(runa)
	var places := {"lenny": 49, "marta": 43, "mila": 41, "healer": 54, "smith": 57, "fiddler": 38, "archer": 60}
	for who: String in places:
		if who in ["marta", "lenny"] or Game.flags.has("freed:" + who):
			var person := AnimatedSprite2D.new()
			person.sprite_frames = load("res://resources/anim/%s.tres" % ("oldman" if who == "lenny" else People.picture(who)))
			person.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			person.offset = Vector2(0, -person.sprite_frames.get_frame_texture("idle", 0).get_height() * 0.5)
			person.position = Vector2(places[who] * Room.TILE + 8, 22 * Room.TILE)
			person.flip_h = places[who] > 48
			person.z_index = -1
			room.add_child(person)
			person.play("idle")
	for thing in room.get_children():
		if thing is Interactable and thing.get("kind") in ["arch", "glove"]:
			thing.set("prompt_text", "")
			thing.process_mode = Node.PROCESS_MODE_DISABLED  # no key hint over the wedding
			thing.visible = thing.get("kind") == "arch"
	var warm := Art.make_light(Color(1.0, 0.82, 0.62), 130.0, 1.15)  # Aren and Runa have their own light layer
	warm.range_item_cull_mask = 2
	warm.position = Vector2(49.5 * Room.TILE, 20 * Room.TILE)
	room.add_child(warm)
	var lights := SkyLanterns.new()
	lights.position = Vector2(48 * Room.TILE, 21 * Room.TILE)
	room.add_child(lights)
	await create_tween().tween_property(_fade, "color:a", 0.0, 1.5).finished
	await say(People.last_words())
	lights.rise()
	await get_tree().create_timer(6.0).timeout
	await say([["Runa", "Good evening. All of you."]])
	await get_tree().create_timer(2.0).timeout
	await say(People.vows())
	Sound.music("memory")  # her waltz
	runa.pose = "dance"
	await get_tree().create_timer(5.0).timeout
	await create_tween().tween_property(_fade, "color:a", 1.0, 1.8).finished
	get_tree().change_scene_to_file("res://scenes/ending.tscn")


## True ending: she gets all her memories back, and the curse takes his.
func _true_ending() -> void:
	var lines := [
		["Runa", "...You stole the captain's horse."],
		["Aren", "You remember."],
		["Runa", "All of it. The dance. The sea. My poor foot."],
		["Runa", "But the curse is leaving me. It is going into you. You are going to forget me."],
		["Aren", "I know. Lenny told me."],
		["Runa", "You knew, and you did it anyway?"],
		["Aren", "You will just have to come and tell me who you are."],
		["Runa", "Every time."],
	]
	await say(lines)
	await create_tween().tween_property(_fade, "color:a", 1.0, 1.0).finished
	await get_tree().create_timer(0.6).timeout
	await create_tween().tween_property(_fade, "color:a", 0.0, 1.0).finished
	lines = [
		["Aren", "...Excuse me. Do I know you?"],
		["Runa", "Not yet. My name is Runa. I light the lamps here."],
	]
	if Game.flags.has("runa_ring"):
		lines.append(["Aren", "That is a beautiful ring."])
		lines.append(["Runa", "It is. A very good man made it for me."])
	lines.append(["Runa", "Come, walk with me. I have a story for you. It starts with a dance."])
	await say(lines)


## First ending: she is free, but memories are missing. The player can go on looking.
func _stranger() -> Array:
	return [
		["Runa", "Thank you, sir. You saved me."],
		["Aren", "Runa. It is me."],
		["Runa", "I am sorry. There is music, and someone stepping on my foot. And then nothing."],
		["Aren", ["All of your memories are", "One of your memories is", "Two of your memories are", "Your memories are"][Memories.ORDER.size() - Memories.count()] + " still out there."],
		["Runa", "Then will you go and look for them? I think I would like to know you."],
	]


## seller: "" is Lenny, "smith" is Hob at his forge.
func open_shop(seller := "") -> void:
	if get_tree().paused or _busy:
		return
	_seller = seller
	_shop_menu.show_person("bearded" if seller == "smith" else "oldman")
	_shop_menu.open("Hob's Forge" if seller == "smith" else "Lenny's Shop", _gold_text(), _shop_items(),
			"Up/Down: select    {ok}: buy    {geri}: close")


func _wares() -> Array:
	return Game.SHOP_ITEMS.filter(func(item: Dictionary) -> bool: return item.get("seller", "") == _seller)


func _shop_items() -> Array:
	var items := []
	for item: Dictionary in _wares():
		var sold := Game.is_sold_out(item)
		items.append({
			"text": item["name"],
			"right": "yours" if sold else Lang.t("%d gold") % item["price"],
			"enabled": not sold,
			"note": item["desc"],
			"icon": item["id"],
			"owned": sold,
		})
	return items


func _on_shop_chosen(index: int) -> void:
	var item: Dictionary = _wares()[index]
	var error := Game.buy(item["id"])
	if error == "":
		_shop_menu.show_message(Lang.t("%s is yours now.") % Lang.t(item["name"]), Color(0.6, 1.0, 0.6))
		Game.save_game()
	else:
		_shop_menu.show_message(error, Color(1.0, 0.5, 0.5))
	_shop_menu.set_items(_shop_items())
	_shop_menu.set_subtitle(_gold_text())


func _gold_text() -> String:
	var words: String = ["Hold it straight, and it will hold you.", "Steel does not lie. People do."][Game.gold % 2] if _seller == "smith" else ["Look with your eyes, lad, not with your fingers.", "Good steel. My brother made it.", "For you? Almost a fair price.",
			"Buy something. I am old, I need the walk."][(Game.gold + Game.purchased.size()) % 4]
	return Lang.t("\"%s\"\nYou have %d gold") % [Lang.t(words), Game.gold]


# ------------------------------------------------------------------ Vagon (hızlı seyahat)

## Bütün durakların listesi (harita sırasıyla). Henüz ayak basılmamış bölgenin durakları listelenmez.
func station_rooms() -> Array[String]:
	var ids: Array[String] = []
	for id: String in RoomDB.ROOMS:
		var d: Dictionary = RoomDB.ROOMS[id]
		if d.get("hidden", false) or not chapter_known(d.get("chapter", 1)):
			continue
		if d.get("chapter", 1) == 2 and Game.visited.has("castle_tower"):
			continue  # the mine has fallen in
		for row: String in d["map"]:
			if row.contains("S"):
				ids.append(id)
				break
	return ids


static func chapter_known(ch: int) -> bool:
	if ch == 1:
		return true
	for id: String in Game.visited:
		if RoomDB.ROOMS[id].get("chapter", 1) == ch:
			return true
	return false


func open_travel_menu(from_room: String) -> void:
	if get_tree().paused or _busy:
		return
	_travel_ids = station_rooms()
	var items := []
	for id in _travel_ids:
		var found := Game.stations.has(id)
		var here := id == from_room
		var right := "we are here" if here else ("" if found else "not found yet")
		items.append({
			"text": RoomDB.ROOMS[id]["name"] if found else "???",
			"right": right,
			"enabled": found and not here,
			"note": "" if found else "The wagon only goes where you have already been.",
		})
	_travel_menu.open("Wagon Station", "If you fall, you wake up here. Where shall we go?", items,
			"Up/Down: select    {ok}: travel    {geri}: close")


func _on_travel_chosen(index: int) -> void:
	var target := _travel_ids[index]
	_travel_menu.close()
	Game.respawn_room = target  # inilen durak yeni kayıt noktası olur
	_transition(func() -> void: _load_room(target, "", true), 0.325, 0.4, 0.75,
			Lang.t("The wagon rolls to %s...") % Lang.t(RoomDB.ROOMS[target]["name"]))


# ------------------------------------------------------------------ Esc menüsü ve tuş ayarları

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit") and not get_tree().paused and not _busy:
		get_viewport().set_input_as_handled()
		open_pause()


func open_pause() -> void:
	pause_menu.open("A Quiet Moment", "Catch your breath.", [
		{"text": "Carry On", "enabled": true},
		{"text": "Map", "enabled": true, "right": InputSetup.prompt("map"), "note": "The roads you have walked so far."},
		{"text": "Controls", "enabled": true, "note": "Keys and buttons, and how to change them."},
		{"text": "Sound", "enabled": true, "note": "How loud the music and the fighting should be."},
		{"text": "Language", "enabled": true, "right": Lang.NAMES[Lang.language], "note": "Türkçe or English"},
		{"text": "The Missing", "enabled": true, "right": "%d/%d" % [People.freed(), People.TAKEN.size()], "note": "The people who were taken from the town."},
		{"text": "Back to the Beginning", "enabled": true, "note": "Your journey is saved. You will wake at your last station."},
		{"text": "Leave the Game", "enabled": true, "note": "Your journey is saved. You will wake at your last station."},
	], "Up/Down: select    {ok}: confirm    {geri}: resume")


func _on_pause_chosen(index: int) -> void:
	match index:
		0:
			pause_menu.close()
		1:
			pause_menu.close()
			_map_from_pause = true
			map_overlay.open()
		2:
			_leaving = true
			pause_menu.close()
			_leaving = false
			open_keys()
		3:
			_leaving = true
			pause_menu.close()
			_leaving = false
			sound_menu.open_sound()
		4:
			Lang.switch()
			open_pause()
			pause_menu.select(4)
		5:
			pause_menu.close()
			dialog.open("The Missing", People.journal())
		6:
			_go_to_title(pause_menu)
		7:
			Game.save_game()
			get_tree().quit()


func open_keys() -> void:
	keys_menu.open("Controls", _pad_status(), _keys_items(), "{ok}: change    {geri}: back")


func _pad_status() -> String:
	var pad: String = InputSetup.pad_label()
	return Lang.t("Controller connected: %s") % pad if pad != "" else "No controller connected (works as soon as you plug it in)"


func _keys_items() -> Array:
	var items := []
	for pair: Array in InputSetup.REBINDABLE:
		var action: String = pair[0]
		var fixed: bool = not InputSetup.PAD_REBINDABLE.has(action)
		items.append({"text": pair[1], "enabled": true,
			"cols": [InputSetup.keys_text(action), InputSetup.pad_pretty(InputSetup.pad_code(action))],
			"note": "On the controller this is always the left stick." if fixed \
					else "Select it, then press the new key or button."})
	items.append({"text": "Layout", "enabled": true, "cols": [InputSetup.LAYOUT_NAMES[InputSetup.layout], ""],
			"note": "Keyboard only, or walking with WASD and aiming with the mouse."})
	items.append({"text": "Restore Defaults", "enabled": true, "note": "Resets every key and button."})
	items.append({"text": "Back", "enabled": true, "note": ""})
	return items


func _on_keys_chosen(index: int) -> void:
	var count: int = InputSetup.REBINDABLE.size()
	if index < count:
		var action: String = InputSetup.REBINDABLE[index][0]
		keys_menu.show_message(Lang.t("Press a new key or button for '%s'...  (%s: cancel)") % [
				InputSetup.label(action), InputSetup.fmt("{menu}")], Color(1, 0.85, 0.5), 600.0)
		keys_menu.capture_input(_on_key_captured.bind(action))
	elif index == count:
		InputSetup.set_layout("keys" if InputSetup.layout == "mouse" else "mouse")
		keys_menu.set_items(_keys_items())
		keys_menu.show_message(Lang.t("Now: %s.") % Lang.t(InputSetup.LAYOUT_NAMES[InputSetup.layout]), Color(0.6, 1.0, 0.6))
	elif index == count + 1:
		InputSetup.reset_defaults()
		keys_menu.set_items(_keys_items())
		keys_menu.show_message("Default controls restored.", Color(0.6, 1.0, 0.6))
	else:
		keys_menu.close()


func _on_key_captured(event: InputEvent, action: String) -> void:
	if event == null:
		keys_menu.show_message("Cancelled.", Color(0.8, 0.8, 0.85))
		return
	var msg := "%s  -  " % InputSetup.label(action)
	if InputSetup.code_of(event) > 0:
		var code: int = InputSetup.code_of(event)
		var taken: String = InputSetup.rebind(action, code)
		msg += InputSetup.pretty(code)
		if taken != "":
			msg += Lang.t("   ('%s' lost this key)") % InputSetup.label(taken)
	else:
		var code: int = InputSetup.pad_code_of(event)
		if not InputSetup.PAD_REBINDABLE.has(action):
			keys_menu.show_message("Controller movement is fixed: left stick and D-pad.", Color(1, 0.5, 0.5), 2.5)
			return
		if not InputSetup.pad_allowed(action, code):
			keys_menu.show_message("The D-pad is reserved for movement.", Color(1, 0.5, 0.5), 2.5)
			return
		var swapped: String = InputSetup.rebind_pad(action, code)
		msg += InputSetup.pad_pretty(code)
		if swapped != "":
			msg += Lang.t("   ('%s' is now %s)") % [InputSetup.label(swapped), InputSetup.pad_pretty(InputSetup.pad_code(swapped))]
	keys_menu.set_items(_keys_items())
	keys_menu.show_message(msg, Color(0.6, 1.0, 0.6), 2.5)


## Ekran sarsıntısı (boss yere vurunca, mühür kırılınca).
func shake(strength: float, duration: float) -> void:
	var cam := player.camera
	var t := create_tween()
	var steps := maxi(int(duration / 0.04), 1)
	for i in steps:
		var k := 1.0 - float(i) / steps
		t.tween_property(cam, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, 0.04)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.04)


## Boss sahnesi: kamera boss'a kayar, siyah şeritler iner; bitince oyuncuya döner.
func boss_camera(boss: Node2D, duration: float) -> void:
	player.input_enabled = false
	hud.letterbox(true)
	var cam := player.camera
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "position", boss.global_position - player.global_position + Vector2(0, -30), duration * 0.35)
	t.tween_interval(duration * 0.4)
	t.tween_property(cam, "position", Vector2.ZERO, duration * 0.25)
	t.tween_callback(func() -> void:
		hud.letterbox(false)
		if not _busy:
			player.input_enabled = true)


## A scene in the middle of a fight: black bars, nobody can be hurt, and the camera goes where the story is.
func scene_begin() -> void:
	if _in_scene:
		return
	_in_scene = true
	_was_safe = player.safe
	player.safe = true
	player.input_enabled = false
	hud.letterbox(true)


func scene_look(point: Vector2, zoom: float, seconds: float) -> void:
	var cam := player.camera
	if _scene_tween:
		_scene_tween.kill()
	_scene_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_scene_tween.tween_property(cam, "position", point - player.global_position, seconds)
	_scene_tween.tween_property(cam, "zoom", Vector2(zoom, zoom), seconds)


func scene_end(seconds: float) -> void:
	if not _in_scene:
		return
	scene_look(player.global_position, 1.0, seconds)
	hud.letterbox(false)
	await get_tree().create_timer(seconds, false).timeout
	_in_scene = false
	player.safe = _was_safe
	if not _busy:
		player.input_enabled = true


## Kısa ağır çekim (boss ölünce). Süre gerçek saniye.
func slow_motion(speed: float, duration: float) -> void:
	await get_tree().create_timer(0.07, true, false, true).timeout  # son vuruşun duraklaması bitsin
	Engine.time_scale = speed
	get_tree().create_timer(duration, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


## Testler ve hata ayıklama için: doğrudan bir odaya ışınlan.
func debug_travel(room_id: String) -> void:
	_load_room(room_id, "", true)
