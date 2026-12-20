extends Node2D
## Oyun dünyası: aktif oda, oyuncu, kamera sınırları, oda geçişleri, ölüm,
## HUD, harita, market ve vagon (hızlı seyahat) menüleri.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const HudScript := preload("res://scripts/ui/hud.gd")
const DialogScript := preload("res://scripts/ui/dialog.gd")
const MapScript := preload("res://scripts/ui/map_overlay.gd")

var room: Room
var player: Player
var hud: CanvasLayer
var map_overlay: CanvasLayer

var _holder: Node2D
var _fade: ColorRect
var _fade_caption: Label
var _busy := false
var _door_block := 0.0  ## Odaya girer girmez aynı kapıdan geri dönülmesin (saniye)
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
var _shop_after_talk := false  ## Lenny ile konuşma bitince dükkân açılsın
var _map_from_pause := false  ## Harita Esc menüsünden açıldı: kapanınca menüye dön


func _ready() -> void:
	add_to_group("world")
	var continuing := Game.continue_requested and Game.load_game()
	Game.continue_requested = false
	if not continuing:
		Game.new_game()
	_holder = Node2D.new()
	_holder.name = "RoomHolder"
	add_child(_holder)
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.died.connect(_on_player_died)
	_build_ui()
	if continuing:
		_load_room(Game.respawn_room, "", true)
	else:
		_load_room(Game.start_room, "")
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
		if _shop_after_talk:
			_shop_after_talk = false
			open_shop()
	)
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
	keys_menu.header = ["Klavye", "Oyun Kolu"]
	InputSetup.device_changed.connect(func() -> void:
		if keys_menu.visible:  # kol takıldı/çıktı: adlar ve bağlantı yazısı yenilensin
			keys_menu.set_subtitle(_pad_status())
			keys_menu.set_items(_keys_items())
	)
	InputSetup.pad_lost.connect(func() -> void:
		if not get_tree().paused and not _busy:
			open_pause()
			pause_menu.show_message("Oyun kolunun bağlantısı koptu.", Color(1.0, 0.7, 0.5), 4.0)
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
	_fade_caption.add_theme_font_size_override("font_size", 12)
	_fade_caption.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	_fade_caption.modulate.a = 0.0
	fade_layer.add_child(_fade_caption)


# ------------------------------------------------------------------ Odalar

## Odayı sıfırdan kurar (düşmanlar böylece yenilenir) ve oyuncuyu yerleştirir.
## door: girilen kapının harfi ("" ise başlangıç noktası). at_station: vagon durağına in.
func _load_room(room_id: String, door: String, at_station := false) -> void:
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
	if room.has_station and Game.respawn_room == Game.START_ROOM:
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
	cam.reset_smoothing()

	Game.save_game()
	_door_block = 0.25
	if first_visit:
		hud.show_room_title(room.data["name"])
		if room.data.has("story"):
			hud.show_lines(room.data["story"])
		if room.data.has("hint"):
			hud.show_toast(room.data["hint"], 4.5)


## Emniyet: oyuncu bir şekilde odanın dışına çıkarsa güvenli noktaya geri koy.
func _physics_process(delta: float) -> void:
	_door_block = maxf(_door_block - delta, 0.0)
	_autosave += delta
	Game.play_time += delta
	if _autosave > 10.0:
		_autosave = 0.0
		Game.save_game()
	if room and not _busy and not Rect2(Vector2.ZERO, room.size_px()).grow(80.0).has_point(player.global_position):
		push_warning("Oyuncu %s odasının dışına çıktı, geri konuyor." % room.id)
		player.place_at(room.safe_point(), "")


func _on_door_entered(letter: String) -> void:
	if _busy or _door_block > 0.0 or player.is_dead():
		return
	var target: Array = room.data["doors"].get(letter, [])
	if target.is_empty():
		return
	_transition(func() -> void: _load_room(target[0], target[1]))


## Ekranı karartır, load_fn'yi çalıştırır, ekranı açar. Bu sırada oyuncu donar.
func _transition(load_fn: Callable, fade_out := 0.18, fade_in := 0.25, hold := 0.0, caption := "") -> void:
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
	else:
		Sound.music("crystal" if room.chapter == 2 else "castle")


## Can bitti: "Oyun Bitti" ekranı açılır.
func _on_player_died() -> void:
	_busy = true
	Game.deaths += 1
	Sound.music("")
	await get_tree().create_timer(0.5).timeout
	await get_tree().physics_frame  # menü fizik karesinde açılsın (yoksa havadaki altınlar için motor uyarı basıyor)
	game_over_menu.open("OYUN BİTTİ", "Yeminin henüz tamamlanmadı.", [
		{"text": "Son Duraktan Devam", "enabled": true, "note": "Altınların ve eşyaların sende kalır."},
		{"text": "Başlık Ekranı", "enabled": true, "note": "İlerlemen kaydedilir."},
	], "Yukarı/Aşağı: seç    {ok}: onayla")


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
	t.tween_property(_fade, "color:a", 1.0, 0.4)
	t.tween_callback(func() -> void:
		Game.heal_full()
		player.revive()
		_load_room(Game.respawn_room, "", true)
	)
	t.tween_property(_fade, "color:a", 0.0, 0.6)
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
	dialog.open("Lenny", [
		"Vay, buralarda canlı bir yüz! Ben Lenny. Bu kalenin son tüccarı.",
		"Yaratıklar altın düşürür, sandıklar da altın doludur. Topladıkça bana gel, dükkânımdan alışveriş yapabilirsin.",
		"Kılıcını bilerim, canını artırırım. İksir de satarım: zor anında %s ile içersin. Haydi, bir bak!" % InputSetup.prompt("potion"),
	])


## 2. boss'tan sonra Lenny, Morvath'ın yerini söyler (haritada da işaretlenir).
func _lenny_tells_secret() -> void:
	Game.flags["met_lenny"] = true
	Game.flags["lenny_told"] = true
	Game.save_game()
	_shop_after_talk = true
	dialog.open("Lenny", [
		"Döndün! Sırtındaki o parıltı... Kuzgunun kanatları artık senin demek.",
		"Sana bir şey söylemeliyim. Geceleri tavanımdan ayak sesleri geliyor. Fare sanıyordum... Meğer Morvath'mış.",
		"Dükkânımın en tepesinde, sol üstte bir kapı var. Oraya sadece kanatla çıkılmaz, gölge gibi atılman da gerekir.",
		"Haritana işaretledim. Prenses orada, hemen üstümüzde. Hazırlığını yap, sonra git onu getir!",
	])


## Konuşma kutusunu açar ve bitmesini bekler. Satırlar: [konuşan, yazı]
func say(lines: Array) -> void:
	dialog.open("", lines)
	await dialog.finished


## Son boss yenildi: kafes kırılır, gün doğar, Elara ile konuşulur ve son ekrana geçilir.
func morvath_defeated() -> void:
	_busy = true
	player.safe = true
	player.input_enabled = false
	hud.hide_boss()
	Sound.music("title")
	var cage := get_tree().get_first_node_in_group("cage")
	await cage.break_open().finished
	# Ekran kararırken şövalyeyi Elara'nın yanına getir, sonra gün doğsun
	await create_tween().tween_property(_fade, "color:a", 1.0, 0.4).finished
	room.unlock_doors()
	player.place_at(Vector2(cage.global_position.x + 34.0, 22 * Room.TILE - 11), "")
	player.facing = -1
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)
	await room.make_dawn().finished
	var lines := [
		["Elara", "Geldin... Yeminini unutmadın."],
		["Şövalye", "Bir an bile unutmadım."],
	]
	if Game.flags.has("elara_crown"):
		cage.elara.crown = true
		lines.append(["Şövalye", "Bu sana ait. Terasta bulmuştum."])
		lines.append(["Elara", "Tacım! Onu bulacağını biliyordum, bu yüzden bırakmıştım."])
	lines.append(["Elara", "Bak, güneş doğuyor. Haydi, eve dönelim."])
	await say(lines)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 1.5)
	await t.finished
	Game.bosses["morvath"] = true
	Game.heal_full()
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/ending.tscn")


func open_shop() -> void:
	if get_tree().paused or _busy:
		return
	_shop_menu.open("Lenny'nin Dükkânı", _gold_text(), _shop_items(),
			"Yukarı/Aşağı: seç    {ok}: satın al    {geri}: kapat")


func _shop_items() -> Array:
	var items := []
	for item: Dictionary in Game.SHOP_ITEMS:
		var sold := Game.is_sold_out(item)
		items.append({
			"text": item["name"],
			"right": "ALINDI" if sold else "%d altın" % item["price"],
			"enabled": not sold,
			"note": item["desc"],
			"icon": item["id"],
			"owned": sold,
		})
	return items


func _on_shop_chosen(index: int) -> void:
	var item: Dictionary = Game.SHOP_ITEMS[index]
	var error := Game.buy(item["id"])
	if error == "":
		_shop_menu.show_message("%s satın alındı!" % item["name"], Color(0.6, 1.0, 0.6))
		Game.save_game()
	else:
		_shop_menu.show_message(error, Color(1.0, 0.5, 0.5))
	_shop_menu.set_items(_shop_items())
	_shop_menu.set_subtitle(_gold_text())


func _gold_text() -> String:
	return "Altının: %d     Canın: %d/%d" % [Game.gold, Game.hp, Game.max_hp]


# ------------------------------------------------------------------ Vagon (hızlı seyahat)

## Bütün durakların listesi (harita sırasıyla). Henüz ayak basılmamış bölgenin durakları listelenmez.
func station_rooms() -> Array[String]:
	var ids: Array[String] = []
	for id: String in RoomDB.ROOMS:
		var d: Dictionary = RoomDB.ROOMS[id]
		if d.get("hidden", false) or not chapter_known(d.get("chapter", 1)):
			continue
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
		var right := "buradasın" if here else ("" if found else "keşfedilmedi")
		items.append({
			"text": RoomDB.ROOMS[id]["name"] if found else "???",
			"right": right,
			"enabled": found and not here,
			"note": "" if found else "Bu durağı kullanmak için önce onu bulmalısın.",
		})
	_travel_menu.open("Vagon Durağı", "Öldüğünde burada canlanırsın. Nereye gidelim?", items,
			"Yukarı/Aşağı: seç    {ok}: yolculuk    {geri}: kapat")


func _on_travel_chosen(index: int) -> void:
	var target := _travel_ids[index]
	_travel_menu.close()
	Game.respawn_room = target  # inilen durak yeni kayıt noktası olur
	_transition(func() -> void: _load_room(target, "", true), 0.4, 0.5, 0.9,
			"Vagonla %s durağına gidiliyor..." % RoomDB.ROOMS[target]["name"])


# ------------------------------------------------------------------ Esc menüsü ve tuş ayarları

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit") and not get_tree().paused and not _busy:
		get_viewport().set_input_as_handled()
		open_pause()


func open_pause() -> void:
	pause_menu.open("DURAKLATILDI", "Son Yemin", [
		{"text": "Devam Et", "enabled": true},
		{"text": "Harita", "enabled": true, "right": InputSetup.prompt("map"), "note": "Gezdiğin yerleri gör."},
		{"text": "Kontroller", "enabled": true, "note": "Klavye tuşlarını ve oyun kolu düğmelerini gör, değiştir."},
		{"text": "Ses", "enabled": true, "note": "Müzik ve efekt sesini ayarla."},
		{"text": "Başlık Ekranına Dön", "enabled": true, "note": "İlerlemen kaydedilir. Devam edince son durağından başlarsın."},
		{"text": "Oyundan Çık", "enabled": true, "note": "İlerlemen kaydedilir. Devam edince son durağından başlarsın."},
	], "Yukarı/Aşağı: seç    {ok}: onayla    {geri}: devam et")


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
			_go_to_title(pause_menu)
		5:
			Game.save_game()
			get_tree().quit()


func open_keys() -> void:
	keys_menu.open("KONTROLLER", _pad_status(), _keys_items(), "{ok}: değiştir    {geri}: geri")


func _pad_status() -> String:
	var pad: String = InputSetup.pad_label()
	return "Oyun kolu bağlı: %s" % pad if pad != "" else "Oyun kolu bağlı değil (takınca hemen çalışır)"


func _keys_items() -> Array:
	var items := []
	for pair: Array in InputSetup.REBINDABLE:
		var action: String = pair[0]
		var fixed: bool = not InputSetup.PAD_REBINDABLE.has(action)
		items.append({"text": pair[1], "enabled": true,
			"cols": [InputSetup.keys_text(action), InputSetup.pad_pretty(InputSetup.pad_code(action))],
			"note": "Kolda sol çubuk da hareket ettirir. Kolda hareket sabittir." if fixed \
					else "Seç, sonra yeni klavye tuşuna ya da kol düğmesine bas."})
	items.append({"text": "Varsayılanlara Dön", "enabled": true, "note": "Bütün tuşları ve düğmeleri ilk hallerine getirir."})
	items.append({"text": "Geri", "enabled": true, "note": ""})
	return items


func _on_keys_chosen(index: int) -> void:
	var count: int = InputSetup.REBINDABLE.size()
	if index < count:
		var action: String = InputSetup.REBINDABLE[index][0]
		keys_menu.show_message("'%s' için yeni tuşa ya da düğmeye bas...  (%s: iptal)" % [
				InputSetup.label(action), InputSetup.fmt("{menu}")], Color(1, 0.85, 0.5), 600.0)
		keys_menu.capture_input(_on_key_captured.bind(action))
	elif index == count:
		InputSetup.reset_defaults()
		keys_menu.set_items(_keys_items())
		keys_menu.show_message("Varsayılan tuşlar geri yüklendi.", Color(0.6, 1.0, 0.6))
	else:
		keys_menu.close()


func _on_key_captured(event: InputEvent, action: String) -> void:
	if event == null:
		keys_menu.show_message("İptal edildi.", Color(0.8, 0.8, 0.85))
		return
	var msg := "%s  →  " % InputSetup.label(action)
	if event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		var taken: String = InputSetup.rebind(action, code)
		msg += InputSetup.pretty(code)
		if taken != "":
			msg += "   ('%s' bu tuşu kaybetti)" % InputSetup.label(taken)
	else:
		var code: int = InputSetup.pad_code_of(event)
		if not InputSetup.PAD_REBINDABLE.has(action):
			keys_menu.show_message("Kolda hareket sabit: sol çubuk ve D-pad.", Color(1, 0.5, 0.5), 2.5)
			return
		if not InputSetup.pad_allowed(action, code):
			keys_menu.show_message("D-pad hareket için ayrıldı.", Color(1, 0.5, 0.5), 2.5)
			return
		var swapped: String = InputSetup.rebind_pad(action, code)
		msg += InputSetup.pad_pretty(code)
		if swapped != "":
			msg += "   ('%s' artık %s)" % [InputSetup.label(swapped), InputSetup.pad_pretty(InputSetup.pad_code(swapped))]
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


## Testler ve hata ayıklama için: doğrudan bir odaya ışınlan.
func debug_travel(room_id: String) -> void:
	_load_room(room_id, "", true)
