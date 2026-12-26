extends SceneTree
## Oyunu baştan sona, SADECE tuşlara basarak oynayan bot (ışınlanma ve ölümsüzlük yok).
## Her odada oyuncunun gerçek fizik değerleriyle zıplamaları hesaplayıp yol bulur, düşmanlarla savaşır.
##   Tam tur:    Godot_console.exe --headless --fixed-fps 60 --path <proje> -s res://tests/playthrough.gd -- full
##   Kısa yol:   ... -- direct        (sadece zorunlu odalar; sandık ve alışveriş yok)
##   Ulaşılabilirlik: ... -- reach    (her odada her kapıdan her kapıya / sandığa / durağa rahatça gidilebiliyor mu?)
##   İsteğe bağlı 3. argüman: ekran görüntüsü klasörü (konsolsuz / pencereli çalıştırınca)

const T := 16.0
const DT := 1.0 / 60.0
## Yetenekle açılan yerler: "oda:hedef" -> yetenek
const GATES := {"warden_hall:b": "dash", "raven_aerie:b": "double_jump", "ice_sanctum:T": "double_jump",
	"market:c": "dash+double_jump",
	"chapel:O": "double_jump", "howling_bridge:O": "double_jump", "frost_garden:O": "double_jump"}
## Optional rooms and one-way shortcuts: the route finder does not walk through them.
const DETOURS := ["chapel", "sunken_road", "beacon", "town_square", "town_street", "runa_house"]
## Reached with a lift or with wall jumps (third_part_test.gd), which the route finder does not know
const BY_LIFT := ["east_station:c", "mine_gallery:b"]

var world: Node
var game: Node
var player: CharacterBody2D
var mode := "full"
var out := ""
var frame := 0
var damage_log := {}
var deaths := 0
var problems: Array[String] = []
var _last_hp := 0
var _held := {}
var _attack_frame := 0
var strict := false    # true: kenardan koşarak / geç zıplama gibi en zorlama hareketleri de dene
var _last_plan := ""
var _plans := {}       # oda -> {hücre -> [kenarlar]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1:
		out = args[1]
	seed(11 if mode == "full" else 42)
	game = root.get_node("Game")
	root.get_node("InputSetup").layout = "keys"
	root.get_node("InputSetup")._apply_defaults()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	physics_frame.connect(_watch)
	_run()


func _watch() -> void:
	frame += 1
	if frame > 60 * 3600:
		print("  [HATA] 60 dakikada bitmedi (oda: %s)" % world.room.id)
		print("SONUC: BASARISIZ")
		quit()
	if not is_instance_valid(player) or not is_instance_valid(world) or world.room == null:
		return
	if game.hp < _last_hp:
		var id: String = world.room.id
		damage_log[id] = damage_log.get(id, 0) + _last_hp - game.hp
		if mode.begins_with("boss"):
			for e in get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return not n.is_in_group("spirit")):
				var rel: Vector2 = e.global_position - player.global_position
				print("      vuruldu: boss durumu %d, mesafe (%.0f, %.0f), yerde %s" % [e._state, rel.x, rel.y, player.is_on_floor()])
		if game.hp == 0:
			deaths += 1
			_log("ÖLDÜ (%s)" % id)
	_last_hp = game.hp


func _log(msg: String) -> void:
	print("  [%5.1f sn] can %d/%d altın %3d | %s" % [frame * DT, game.hp, game.max_hp, game.gold, msg])


func _run() -> void:
	await _wait(60)
	player = world.player
	_last_hp = game.hp
	if mode.begins_with("reach"):  # "reach" ya da parça: "reach:1/4"
		await _reach_test()
		return
	if mode.begins_with("boss"):
		await _boss_practice()
		return
	if mode.begins_with("mini"):
		await _mini_practice()
		return
	if mode.begins_with("oda:"):
		await _room_practice()
		return
	await _tutorial()
	await _door("a", "market")
	await _shot("market")
	if mode == "full":
		await _full_route()
	else:
		await _direct_route()
	_log("BİTTİ")
	print("  Hasar (oda başına): ", damage_log)
	print("  Ölüm: %d   Süre: %.0f sn   Ziyaret: %d oda   Sandık: %d" % [deaths, frame * DT, game.visited.size(), game.opened_chests.size()])
	for p in problems:
		print("  [HATA] ", p)
	var won: bool = game.bosses.has("warden") and game.bosses.has("raven") and (game.bosses.has("morvath") or game.flags.has("first_ending"))
	print("SONUC: ", "TUM TESTLER GECTI" if won and problems.is_empty() else "BASARISIZ")
	quit()


# ------------------------------------------------------------------ Rotalar

func _tutorial() -> void:
	_log("eğitim odası")
	await _goto_x(30 * T)
	await _press("jump", 14, true)
	_hold("move_down", true)
	await _press("attack", 2)
	_release_all()
	await _land()
	await _press("attack", 2)
	await _wait(14)
	_hold("move_up", true)
	await _wait(1)
	await _press("attack", 2)
	_release_all()
	await _wait(16)
	await _press("bow", 3)
	await _wait(3)
	await _menu_key("map")
	await _wait(5)
	await _menu_key("map")
	await _wait(10)
	if not game.flags.has("tutorial_done"):
		problems.append("eğitim bitmedi")
	_log("eğitim bitti")


## Bütün odalar, bütün sandıklar, alışveriş.
func _full_route() -> void:
	await _door("a", "courtyard")
	await _clear_enemies()
	await _chest()
	await _door("c", "library")
	await _clear_enemies()
	await _chest()
	await _piece()
	await _door("a", "courtyard")
	await _door("a", "corridor")
	await _clear_enemies()
	await _chest()
	await _door("b", "tower")
	await _rest()
	await _chest()
	await _door("b", "ramparts")
	await _clear_enemies()
	await _chest()
	await _door("b", "east_station")
	await _piece()
	await _travel("courtyard")
	await _shop(["heart_1", "potion"])
	await _door("a", "courtyard")
	await _to_warden()
	if not game.bosses.has("warden"):
		return
	await _spend_boss_gold()
	await _chapter_two()


## Boss altınlarını topla, alışveriş yap, sonra yüksek kapıya dön.
func _spend_boss_gold() -> void:
	await _wait(60)
	for i in 6:
		await _collect()
	await _door("a", "cave")
	await _travel("courtyard")
	await _buy_upgrades()
	await _travel("cave")
	await _door("b", "warden_hall")


## Önce kılıç: parası yetmiyorsa kalbe harcamayıp biriktirir.
func _buy_upgrades() -> void:
	await _shop(["sharp_sword"])
	if game.purchased.has("sharp_sword"):
		await _shop_again(["heart_1", "potion", "potion"])
	await _door("a", "courtyard")


func _shop_again(wish: Array) -> void:
	await _wait(10)
	await _goto_cell(_find_cell("M"))
	await _press("interact", 2)
	await _wait(5)
	await _buy(wish)


## 2. boss'tan önce kılıç yoksa: para varsa vagonla dükkâna git gel.
func _sword_before_raven() -> void:
	for lap in 8:
		if game.purchased.has("sharp_sword"):
			return
		if game.gold >= 130:
			await _travel("courtyard")
			await _buy_upgrades()
			await _travel("ice_sanctum")
			return
		# Altın biriktir: yandaki madenin düşmanlarını temizle
		await _door("a", "crystal_mine")
		await _clear_enemies()
		await _travel_path("ice_sanctum")


## Sadece zorunlu odalar, sandık ve alışveriş yok.
func _direct_route() -> void:
	await _door("a", "courtyard")
	await _door("c", "library")
	await _piece()
	await _door("a", "courtyard")
	await _door("a", "corridor")
	await _door("b", "tower")
	await _rest()
	await _door("b", "ramparts")
	await _door("b", "east_station")
	await _piece()
	await _travel("courtyard")
	await _to_warden()
	if game.bosses.has("warden"):
		await _spend_boss_gold()
		await _chapter_two()


func _piece() -> void:
	var id: String = world.room.id
	for tries in 12:
		if game.flags.has("key_piece:" + id):
			_log("anahtar parçası alındı (%s)" % id)
			await _shot("parca_" + id)
			return
		await _travel_path(id)
		await _goto_cell(_find_cell("K"))
		await _wait(3)
	problems.append("%s parçası alınamadı" % id)


func _to_warden() -> void:
	await _door("a", "corridor")
	await _door("c", "crypt")
	await _door("c", "sewer")
	if mode == "full":
		await _clear_enemies()
		await _chest()
	await _door("b", "dungeon")
	await _piece()
	await _rest()
	await _travel_path("cave")
	await _rest()
	await _boss("warden", "cave", "warden_hall")


func _boss(id: String, station_room: String, arena: String) -> void:
	for attempt in 30:
		await _return_after_death(station_room)
		var seal: Dictionary = game.KEYS[world.room.chapter]
		if not game.flags.has(seal["seal"]):  # anahtarla mührün yanına git
			await _goto_cell(Vector2i(35, 18) if station_room == "cave" else Vector2i(33, 21))
			await _wait(90)  # kilit açılma animasyonu
		if not game.flags.has(seal["seal"]):
			continue
		await _door("b", arena)
		if world.room.id != arena:
			continue
		if id == "warden":
			await _fight_boss(attempt + 1)
		else:
			await _fight_raven(attempt + 1)
		if game.bosses.has(id):
			return
	problems.append("%s 30 denemede yenilemedi" % id)


func _chapter_two() -> void:
	await _door("b", "crystal_gate")
	await _shot("kristal_gecit")
	if world.room.id != "crystal_gate":
		return
	await _rest()
	if mode == "full":
		await _chest()
	await _door("b", "echo_shaft")
	await _shot("yanki_kuyusu")
	await _door("b", "howling_bridge")
	await _piece()
	if mode == "full":
		await _chest()
	await _door("a", "echo_shaft")
	await _door("c", "frost_garden")
	if mode == "full":
		await _chest()
	await _piece()
	await _door("a", "echo_shaft")
	await _door("d", "crystal_mine")
	if mode == "full":
		await _chest()
	await _door("b", "ice_sanctum")
	await _rest()
	await _sword_before_raven()
	await _boss("raven", "ice_sanctum", "raven_aerie")
	if not game.bosses.has("raven"):
		return
	await _door("b", "terrace")
	await _goto_cell(_find_cell("Q"))
	await _press("interact", 2)
	await _wait(40)
	await _shot("teras")
	if not game.flags.has("runa_ring"):
		problems.append("Runa'nın yüzüğü incelenemedi")
	if mode == "full":
		await _rest()
		await _door("a", "raven_aerie")
		await _door("a", "ice_sanctum")
		await _chest()
	await _finale()


func _return_after_death(room_id: String) -> void:
	await _until_ready()
	if world.room.id != room_id:
		await _travel_path(room_id)


## Ölümden sonra canlandığı duraktan hedef odaya yürür.
func _travel_path(target: String) -> void:
	for step in 20:
		await _until_ready()
		var from: String = world.room.id
		if from == target:
			return
		var queue := [from]
		var prev := {from: []}
		while not queue.is_empty():
			var id: String = queue.pop_front()
			for l: String in RoomDB.ROOMS[id]["doors"]:
				var to: String = RoomDB.ROOMS[id]["doors"][l][0]
				if not prev.has(to) and (to == target or not to in DETOURS):
					prev[to] = [id, l]
					queue.append(to)
		var at := target
		while prev[at][0] != from:
			at = prev[at][0]
		await _door(prev[at][1], at)


## Tek odayı izle: -- oda:crystal_mine:b:ice_sanctum  (oda : hedef kapı : beklenen oda)
func _room_practice() -> void:
	var a := mode.split(":")
	for i in 5:
		game.flags["tutorial_done"] = true
		game.bosses["warden"] = true
		game.abilities["dash"] = true
		game.purchased["sharp_sword"] = 1
		game.heal_full()
		player._invuln = 0.0
		world.debug_travel(a[1])
		await _wait(5)
		_log("deneme %d hücre %s" % [i + 1, _cell()])
		for tries in 60:
			if player.is_dead() or world.room.id != a[1]:
				break
			var before := _cell()
			var ok: bool = await _step(func(n: Variant) -> bool: return n is String and n == a[2])
			var e := _nearest_enemy(90.0)
			print("    %s -> %s can %d plan %s düşman %s%s" % [before, _cell(), game.hp, _last_plan,
					e.get_script().resource_path.get_file() if e else "-", "" if ok else "  YOL YOK"])
		await _until_ready()
		_log("sonuç: %s" % world.room.id)
	quit()


## Denge ayarı için: -- boss1 / boss2. Odaya ışınlanıp 6 kez dövüşür.
func _boss_practice() -> void:
	var second := mode != "boss1"
	var third := mode == "boss3"
	var wins := 0
	var easy := OS.get_environment("EASY") != ""
	for i in 4:
		game.flags["tutorial_done"] = true
		game.bosses.clear()
		game.max_hp = 4  # what the player has when he gets there: three hearts and the one in the street
		if easy:
			game.flags["easy"] = true
		if second:
			game.abilities["dash"] = true
			game.purchased["sharp_sword"] = 1
			game.potions = 2
			for who in ["healer", "mila", "smith", "fiddler"]:
				game.flags["freed:" + who] = true
		if third:
			game.flags["freed:archer"] = true
			game.purchased["crystal_sword"] = 1
			game.max_hp = 5
			game.potions = 3
			if OS.get_environment("BASIC") != "":  # somebody who bought almost nothing
				game.purchased.erase("crystal_sword")
				game.max_hp = 4
				game.potions = 1
			game.flags["morvath_met"] = true
			game.flags["morvath_woke"] = true
		if OS.get_environment("HEARTS") != "":
			game.max_hp = int(OS.get_environment("HEARTS"))
		if OS.get_environment("POTIONS") != "":
			game.potions = int(OS.get_environment("POTIONS"))
		if easy:
			game.max_hp += 2
		game.heal_full()
		player._invuln = 0.0
		world.debug_travel("crystal_throne" if third else ("ice_church" if second else "warden_hall"))
		await _wait(5)
		if third:
			await _fight_king(i + 1)
			if is_instance_valid(world) and not player.is_dead():
				wins += 1
			world.set("_leaving", true)
			world.queue_free()
			if current_scene:
				current_scene.queue_free()
			await _wait(5)
			paused = false
			world = load("res://scenes/main.tscn").instantiate()
			root.add_child(world)
			player = world.player
			await _wait(5)
			continue
		if second:
			await _fight_raven(i + 1)
		else:
			await _fight_boss(i + 1)
		if player.is_dead():
			await _until_ready()
		else:
			wins += 1
	print("  %d / 4 kazandı" % wins)
	print("SONUC: ", "TUM TESTLER GECTI" if wins > 0 else "BASARISIZ")
	quit()


## Can the mini bosses be beaten with the equipment the player has at that point? -- mini:bram
func _mini_practice() -> void:
	var id: String = mode.split(":")[1]
	var rooms := {"bram": ["chapel", 20.0], "beacon": ["beacon", 28.0]}
	var wins := 0
	for i in 5:
		game.flags["tutorial_done"] = true
		game.bosses.clear()
		game.max_hp = 5 if id == "bram" else 6
		if id != "bram":
			game.abilities["dash"] = true
			game.purchased["sharp_sword"] = 1
		game.heal_full()
		player._invuln = 0.0
		world.debug_travel(rooms[id][0])
		player.global_position = Vector2(rooms[id][1] * T, 22 * T - 11)
		await _wait(5)
		var boss: Node2D = get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return "boss_id" in e and not e.is_queued_for_deletion())[0]
		var began := frame
		await _fight_mini(boss)
		_log("%s: %s (%.0f sn, boss %d)" % [id, "ÖLDÜ" if player.is_dead() else "yendi", (frame - began) * DT, boss.hp if is_instance_valid(boss) else 0])
		if player.is_dead():
			await _until_ready()
		else:
			wins += 1
			await _wait(120)
	print("  %d / 5 kazandı" % wins)
	print("SONUC: ", "TUM TESTLER GECTI" if wins > 0 else "BASARISIZ")
	quit()


## Simple player: strikes from the tip of the sword, jumps over runs, steps back from warnings.
func _fight_mini(boss: Node2D) -> void:
	var began := frame
	var jump := 0
	while is_instance_valid(boss) and boss.hp > 0 and not player.is_dead() and frame - began < 60 * 150:
		var dx := boss.global_position.x - player.global_position.x
		var dist := absf(dx)
		var dir := signf(dx)
		var state: int = boss._state
		var anim: String = boss.boss_id
		var retreat := false
		var over := false
		match anim:
			"bram":
				retreat = state in [1, 2]          # sword cut
				over = state == 4 and dist < 98.0  # shield run
			"beacon":
				retreat = state == 5
		for n in world.room.get_children():
			if n is Area2D and n.get_script():
				var file: String = n.get_script().resource_path.get_file()
				var gap: float = n.global_position.x - player.global_position.x
				if file == "shockwave.gd" and signf(-gap) == n.direction and absf(gap) < 52.0:
					over = true
				elif file == "thrown_sword.gd" and absf(gap) < 60.0:
					over = true
				elif file == "fire_column.gd" and absf(gap) < 34.0:
					retreat = true
				elif file == "projectile.gd" and n.global_position.distance_to(player.global_position) < 44.0:
					_tap_attack()
		_hold("move_left", false)
		_hold("move_right", false)
		var near := 46.0
		if over and player.is_on_floor():
			jump = 26
		if over or jump > 0:
			_hold("move_right" if dir > 0.0 else "move_left", true)
		elif retreat:
			_hold("move_left" if dir > 0.0 else "move_right", dist < 130.0)
		elif dist > near + 8.0:
			_hold("move_right" if dir > 0.0 else "move_left", true)
		elif dist < near - 6.0:
			_hold("move_left" if dir > 0.0 else "move_right", true)
		elif player.facing != int(dir):
			_hold("move_right" if dir > 0.0 else "move_left", true)
		jump -= 1
		_hold("jump", jump > 2)
		if dist < near + 18.0 and player.facing == int(dir):
			_tap_attack()
		await _wait(1)
	_release_all()


# ------------------------------------------------------------------ Ulaşılabilirlik testi

func _reach_test() -> void:
	game.flags["seal_open"] = true
	game.flags["frost_seal_open"] = true
	game.flags["tutorial_done"] = true
	game.bosses["warden"] = true
	game.bosses["raven"] = true
	for id: String in ["bram", "ember", "beacon"]:
		game.bosses[id] = true
	game.flags["lenny_told"] = true
	game.open_secrets = true
	var count := 0
	var part := mode.trim_prefix("reach").trim_prefix(":").split("/")
	var number := -1
	for id: String in RoomDB.ROOMS:
		if RoomDB.ROOMS[id].get("hidden", false):
			continue
		number += 1
		if part.size() == 2 and number % int(part[1]) != int(part[0]) - 1:
			continue
		game.abilities.clear()
		_plans.clear()
		strict = false
		if RoomDB.ROOMS[id].get("chapter", 1) == 2:
			game.abilities["dash"] = true
		world.debug_travel(id)
		await _wait(3)
		var starts := {}
		for l: String in world.room.doors:
			for c in _entry_cells(l):
				starts["%s kapısı %s" % [l, c]] = c
		if _find_cell("P").x >= 0:
			starts["başlangıç"] = _find_cell("P")
		var targets := []
		for ch in ["T", "S", "M", "K", "Q", "O", "U", "%"]:
			if _find_cell(ch).x >= 0:
				targets.append([ch, _find_cell(ch)])
		for l: String in world.room.doors:
			if not (id + ":" + l) in BY_LIFT:
				targets.append([l, l])
		for t: Array in targets:
			var gate: String = GATES.get(id + ":" + t[0], "")
			if "+" in gate:
				count += 1
				_check_double_gate(id, t, starts, gate.split("+"))
				continue
			for from: String in starts:
				if from.begins_with(t[0] + " "):
					continue
				count += 1
				if gate != "":
					# Yetenek kapısı: yeteneksiz, en zorlama zıplamalarla bile çıkılamamalı; yetenekle çıkılmalı
					game.abilities.erase(gate)
					_plans.clear()
					strict = true
					if _reaches(starts[from], t[1]):
						problems.append("%s: '%s' %s OLMADAN ulaşılıyor" % [id, t[0], gate])
					strict = false
					game.abilities[gate] = true
					_plans.clear()
				if not _reaches(starts[from], t[1]):
					problems.append("%s: %s -> '%s' ulaşılamıyor" % [id, from, t[0]])
				elif gate != "":
					print("  [OK]   %s '%s': %s olmadan çıkılamıyor, onunla çıkılıyor" % [id, t[0], gate])
				if gate != "":
					game.abilities.erase(gate)
					_plans.clear()
	for p in problems:
		print("  [HATA] ", p)
	print("  %d yol denendi" % count)
	print("SONUC: ", "TUM TESTLER GECTI" if problems.is_empty() else "BASARISIZ")
	quit()


## İki yetenek birden isteyen yer: biri eksikken ulaşılamamalı, ikisi varken ulaşılmalı.
func _check_double_gate(id: String, t: Array, starts: Dictionary, needed: PackedStringArray) -> void:
	for from: String in starts:
		if from.begins_with(t[0] + " "):
			continue
		for missing: String in needed:
			game.abilities.clear()
			for a: String in needed:
				if a != missing:
					game.abilities[a] = true
			_plans.clear()
			strict = true
			if _reaches(starts[from], t[1]):
				problems.append("%s: '%s' %s OLMADAN ulaşılıyor" % [id, t[0], missing])
			strict = false
		for a: String in needed:
			game.abilities[a] = true
		_plans.clear()
		if _reaches(starts[from], t[1]):
			print("  [OK]   %s '%s': %s birlikte gerekiyor (%s)" % [id, t[0], " + ".join(needed), from])
		else:
			problems.append("%s: %s -> '%s' iki yetenekle bile ulaşılamıyor" % [id, from, t[0]])
	game.abilities.clear()
	_plans.clear()


func _reaches(from: Vector2i, goal: Variant) -> bool:
	if goal is Vector2i and goal == from:
		return true
	return not _find_path(from, func(n: Variant) -> bool: return typeof(n) == typeof(goal) and n == goal).is_empty()


## Bir kapıdan girince oyuncunun bastığı hücre(ler).
func _entry_cells(letter: String) -> Array:
	var d: Dictionary = world.room.doors[letter]
	var r: Rect2 = d["rect"]
	var x0 := int(r.position.x / T)
	var x1 := int(r.end.x / T) - 1
	match d["side"]:
		"left":
			return [Vector2i(x1 + 1, int(r.end.y / T) - 1)]
		"right":
			return [Vector2i(x0 - 1, int(r.end.y / T) - 1)]
		"down":
			return [Vector2i(x0 - 1, int(r.position.y / T) - 1), Vector2i(x1 + 1, int(r.position.y / T) - 1)]
	for y in range(1, world.room.h):
		if _standable(x0 + 1, y):
			return [Vector2i(x0 + 1, y)]
	return []


# ------------------------------------------------------------------ Görevler

func _door(letter: String, expect: String) -> void:
	var start_room: String = world.room.id
	for tries in 250:
		await _until_ready()
		if tries > 60 and tries % 30 == 0:
			_log("ilerleyemiyor: %s hücre %s kapı %s plan %s" % [world.room.id, _cell(), letter, _last_plan])
		if world.room.id == expect:
			_log("-> %s" % world.room.data["name"])
			return
		if world.room.id != start_room:
			# ölüp başka yerde canlandı ya da yanlış yere düştü: hedefe geri yürü
			if tries == 0:
				break
			_log("rota dışı: %s" % world.room.id)
			await _travel_path(expect)
			return
		if not await _step(func(n: Variant) -> bool: return n is String and n == letter):
			break
	problems.append("%s odasında '%s' kapısına ulaşılamadı (konum %s)" % [start_room, letter, str(_cell())])
	await _shot("takildi_%s_%s" % [start_room, letter])


func _goto_cell(c: Vector2i) -> bool:
	for tries in 120:
		await _until_ready()
		if _cell() == c and player.is_on_floor():
			return true
		if not await _step(func(n: Variant) -> bool: return n is Vector2i and n == c):
			return false
	return false


## Chests behind a bell gate or behind thorns. [where to stand, side to shoot to] or [bowl of fire, place next to the thorns]
const BELLS := {"corridor": [Vector2i(51, 9), -1.0], "crystal_gate": [Vector2i(27, 12), -1.0]}
const THORNS := {"sewer": [Vector2i(23, 17), Vector2i(37, 14)], "frost_garden": [Vector2i(11, 12), Vector2i(26, 13)]}


func _open_way() -> void:
	var id: String = world.room.id
	for tries in 8:
		await _travel_path(id)
		if BELLS.has(id) and not game.flags.has("gate:" + id):
			if await _goto_cell(BELLS[id][0]):
				await _face(BELLS[id][1])
				await _press("bow", 3)
				await _wait(45)
		elif THORNS.has(id) and not game.flags.has("thorns:" + id):
			if await _goto_cell(THORNS[id][0]):
				await _press("interact", 2)
				await _goto_cell(THORNS[id][1])
				await _wait(75)
		else:
			_log("the way is open (%s)" % id)
			return
	problems.append("the way to the chest stays closed in " + id)


func _chest() -> void:
	var id: String = world.room.id
	if BELLS.has(id) or THORNS.has(id):
		await _open_way()
	var c := _find_cell("T")
	var ok := false
	for dx in [-1, 1, -2, 2, -1, 1]:
		var spot := c + Vector2i(dx, 0)
		if not _standable(spot.x, spot.y):
			continue
		if not await _goto_cell(spot):
			if world.room.id != id:
				await _travel_path(id)
			continue
		await _face(signf(-dx))
		for i in 5:
			await _press("attack", 2)
			await _wait(12)
		ok = game.opened_chests.has("%s:%d,%d" % [id, c.x, c.y])  # düşman araya girdiyse yeniden dene
		if ok:
			break
	if world.room.id != id or not ok or not game.opened_chests.has("%s:%d,%d" % [id, c.x, c.y]):
		problems.append("%s sandığı açılamadı (oda %s, hücre %s, denendi %s, açık %s)" % [id, world.room.id, _cell(), ok,
				game.opened_chests.keys()])
		return
	await _wait(60)
	await _collect()
	_log("sandık açıldı")
	await _until_ready()
	if world.room.id != id:  # altınları toplarken öldüyse geri dön
		await _travel_path(id)


func _collect() -> void:
	for i in 25:
		var best: Node2D = null
		for coin in get_nodes_in_group("coin"):
			var d: Vector2 = coin.global_position - player.global_position
			if absf(d.y) < 20.0 and absf(d.x) < 130.0 and (best == null or absf(d.x) < absf(best.global_position.x - player.global_position.x)):
				var cx := int(coin.global_position.x / T)
				if _standable(cx, _cell().y) and _row_clear(_cell(), cx):
					best = coin
		if best == null:
			return
		await _goto_x(best.global_position.x)
		await _wait(3)


func _clear_enemies() -> void:
	var id: String = world.room.id
	for tries in 60:
		await _until_ready()
		if world.room.id != id:
			await _travel_path(id)
		var target := _nearest_enemy(99999.0)
		if target == null:
			break
		if await _fight(target):
			continue
		# Düşmanın altındaki / yanındaki en yakın durulabilir hücreye git
		var goal := _cell_near(target.global_position)
		if goal == _cell() or not await _step(func(n: Variant) -> bool: return n is Vector2i and n == goal):
			await _wait(20)
	await _collect()


func _rest() -> void:
	for tries in 10:
		await _until_ready()
		if not await _goto_cell(_find_cell("S")):
			return
		await _press("interact", 2)
		await _wait(5)
		if paused:
			break
	if not paused:
		problems.append("%s durağı açılmadı" % world.room.id)
		return
	await _menu_key("quit")
	await _wait(5)
	_log("durakta dinlendi")


func _travel(target: String) -> void:
	await _goto_cell(_find_cell("S"))
	await _press("interact", 2)
	await _wait(5)
	if not paused:
		problems.append("vagon menüsü açılmadı")
		return
	var want: int = world.station_rooms().find(target)
	for i in 12:
		if world._travel_menu._index == want:
			break
		await _menu_key("ui_down")
	await _shot("vagon")
	await _menu_key("jump")
	await _wait(30)
	await _until_ready()
	if world.room.id != target:
		problems.append("vagon %s yerine %s odasına götürdü" % [target, world.room.id])
	_log("vagonla %s" % world.room.data["name"])


func _shop(wish: Array) -> void:
	await _door("b", "market")
	await _goto_cell(_find_cell("M"))
	await _press("interact", 2)
	await _wait(5)
	if not paused:
		problems.append("market açılmadı")
		return
	await _buy(wish)


func _buy(wish: Array) -> void:
	for i in 12:  # Lenny'nin ilk konuşması
		if world.dialog.visible:
			await _menu_key("jump")
	await _wait(3)
	var at: int = world._shop_menu._index
	for id: String in wish:
		for i in game.SHOP_ITEMS.size():
			if game.SHOP_ITEMS[i]["id"] == id and game.gold >= game.SHOP_ITEMS[i]["price"]:
				while at != i:
					await _menu_key("ui_down" if i > at else "ui_up")
					at += 1 if i > at else -1
				await _menu_key("jump")
	await _shot("alisveris")
	await _menu_key("quit")
	await _wait(5)
	_log("alışveriş: %s" % str(game.purchased.keys()))


# ------------------------------------------------------------------ Savaş

func _nearest_enemy(max_dist: float) -> Node2D:
	var best: Node2D = null
	for e: Node2D in get_nodes_in_group("enemy"):
		if not e.is_alive():
			continue
		var d := e.global_position.distance_to(player.global_position)
		if d < max_dist:
			max_dist = d
			best = e
	return best


## Yakındaki düşmanla dövüşür. Menzilde değilse false.
func _fight(e: Node2D) -> bool:
	var fought := false
	for i in 240:
		if not is_instance_valid(e) or not e.is_alive() or player.is_dead() or world._busy:
			break
		var d := e.global_position - player.global_position
		if absf(d.x) > 70.0 or d.y > 24.0 or d.y < -75.0:
			break
		if d.y < -22.0 and absf(d.x) > 26.0:
			if not "flyer" in e.get_script().resource_path:
				break
		fought = true
		_release_all()
		if e.has_method("shield_up") and e.shield_up() and e._dir == -signf(d.x):
			if absf(d.x) < 58.0 and _safe_walk(-signf(d.x)):
				_hold("move_left" if d.x > 0.0 else "move_right", true)
			elif absf(d.x) < 45.0:
				_hold("jump", true)
				_hold("move_right" if d.x > 0.0 else "move_left", true)
			await _wait(1)
			continue
		if d.y < -22.0:
			_hold("move_up", true)
		elif player.facing != int(signf(d.x)) and d.x != 0.0:
			_hold("move_right" if d.x > 0.0 else "move_left", true)
		elif absf(d.x) > 38.0 and _safe_walk(signf(d.x)):
			_hold("move_right" if d.x > 0.0 else "move_left", true)
		elif absf(d.x) < 20.0 and _safe_walk(-signf(d.x)):
			_hold("move_left" if d.x > 0.0 else "move_right", true)
		if absf(d.x) < 42.0:
			_tap_attack()
		await _wait(1)
	_release_all()
	return fought


func _safe_walk(dir: float) -> bool:
	var c := _cell()
	var x := c.x + int(dir)
	return _standable(x, c.y) and not _is_spike(x, c.y) and _cellc(x, c.y) == "."


func _tap_attack() -> void:
	_attack_frame += 1
	if _attack_frame % 8 == 0:
		Input.action_press("attack")
	elif _attack_frame % 8 == 2:
		Input.action_release("attack")


func _fight_boss(attempt: int) -> void:
	_log("boss denemesi %d" % attempt)
	var boss: Node2D = null
	for e in get_nodes_in_group("enemy"):
		if not e.is_in_group("spirit") and not e.is_queued_for_deletion():
			boss = e
	if boss == null:
		return
	var shot := false
	var began := frame
	var jump_hold := 0
	while is_instance_valid(boss) and boss.hp > 0 and not player.is_dead():
		if frame - began > 60 * 240:
			problems.append("boss dövüşü 4 dakikada bitmedi")
			break
		var d := boss.global_position - player.global_position
		var dist := absf(d.x)
		var dir := signf(d.x)
		var threat := false
		_hold("move_left", false)
		_hold("move_right", false)
		if frame - began > 400 and not shot:
			shot = true
			_shot("boss")
		var open_side := 1.0 if player.global_position.x < 430.0 else -1.0
		match int(boss._state):
			0:
				_hold("move_right", true)
			8:  # hücum: yaklaşınca üstünden atla (ve öbür tarafa geç)
				threat = dist < 92.0 and boss._face == -dir
				if boss._face == -dir and not player.is_on_floor():
					_hold("move_right" if d.x > 0.0 else "move_left", true)
			7:  # hücuma hazırlanıyor: atlayabilmek için mesafe aç
				var back := player.global_position.x - dir * 30.0
				if back > 125.0 and back < 735.0:
					_hold("move_left" if d.x > 0.0 else "move_right", dist < 120.0)
			5:  # sıçrayış: boş tarafa kaç
				_hold("move_right" if open_side > 0.0 else "move_left", dist < 110.0)
			12, 13, 14, 15:  # tırpan / gölge patlaması: menzilden çık
				_hold("move_left" if d.x > 0.0 else "move_right", dist < 112.0)
			_:
				# Kılıcın ucuyla vur, gövdesine değme
				if dist > 50.0:
					_hold("move_right" if d.x > 0.0 else "move_left", true)
				elif dist < 42.0:
					_hold("move_left" if d.x > 0.0 else "move_right", true)
		for n in world.room.get_children():
			if n.get_script() and n.get_script().resource_path.ends_with("shockwave.gd"):
				var wx: float = player.global_position.x - n.global_position.x
				if signf(wx) == n.direction and absf(wx) < 50.0:
					threat = true
		if threat and player.is_on_floor() and jump_hold <= 0:
			jump_hold = 24
		jump_hold -= 1
		_hold("jump", jump_hold > 2)
		if dist < 62.0 and player.facing == int(dir):
			_tap_attack()
		elif dist <= 48.0 and player.facing != int(dir):
			_hold("move_left", false)
			_hold("move_right", false)
			_hold("move_right" if d.x > 0.0 else "move_left", true)
		await _wait(1)
	_release_all()
	if is_instance_valid(boss) and boss.hp > 0:
		_log("boss kazandı (boss canı %d/%d, %.0f sn)" % [boss.hp, boss.max_hp, (frame - began) * DT])
		await _wait(60)
	else:
		_log("BOSS YENİLDİ (%.0f sn)" % ((frame - began) * DT))
		await _wait(330)  # ölüm sahnesi ve ödül
		await _shot("zafer")


func _fight_raven(attempt: int) -> void:
	_log("kuzgun denemesi %d" % attempt)
	var boss: Node2D = null
	for e in get_nodes_in_group("enemy"):
		boss = e
	if boss == null:
		return
	await _wait(5)
	var began := frame
	var jump_hold := 0
	var run_dir := 1.0
	var state_was := -1
	var pillar_x := 0.0
	var shots := 0
	while is_instance_valid(boss) and boss.hp > 0 and not player.is_dead():
		if frame - began > 60 * 300:
			problems.append("kuzgun dövüşü 5 dakikada bitmedi")
			break
		var d := boss.global_position - player.global_position
		var dist := absf(d.x)
		var st := int(boss._state)
		if st != state_was:
			if st == 6:  # gaga: geniş tarafa kaç
				run_dir = 1.0 if player.global_position.x < 350.0 else -1.0
			if st == 10:
				pillar_x = player.global_position.x
			if st == 4 and shots == 0 or st == 8 and shots == 1 or st == 10 and shots == 2:
				shots += 1
				_shot("kuzgun%d" % shots)
			state_was = st
		var go := 0.0
		var threat := false
		match st:
			0:
				go = 1.0
			4:
				threat = dist < 100.0 and d.y > -75.0
			6, 7:
				go = run_dir
			8:
				go = signf(d.x) if dist > 34.0 else 0.0
			10:
				go = signf(pillar_x + 23.0 - player.global_position.x) if absf(pillar_x + 23.0 - player.global_position.x) > 3.0 else 0.0
			_:
				if absf(player.global_position.x - 350.0) > 190.0:
					go = signf(350.0 - player.global_position.x)
				elif d.y > -130.0 and dist < 30.0:
					threat = true  # alçaktan geçiyorsa zıplayıp yukarı vur
		for n in world.room.get_children():
			if n.get_script() and n.get_script().resource_path.ends_with("shockwave.gd"):
				var wx: float = player.global_position.x - n.global_position.x
				if signf(wx) == n.direction and absf(wx) < 50.0:
					threat = true
		if threat and player.is_on_floor() and jump_hold <= 0:
			jump_hold = 24
		jump_hold -= 1
		if st == 8 and dist < 50.0 and player.facing != int(signf(d.x)):
			go = signf(d.x)
		_hold("move_right", go > 0.0)
		_hold("move_left", go < 0.0)
		_hold("jump", jump_hold > 2)
		_hold("move_up", st != 8 and d.y < -30.0 and dist < 30.0)
		if (st == 8 and dist < 52.0) or (dist < 30.0 and d.y > -62.0):
			_tap_attack()
		else:
			for p: Node2D in get_nodes_in_group("projectile"):
				if p.global_position.distance_to(player.global_position) < 42.0:
					if player.facing == int(signf(p.global_position.x - player.global_position.x)):
						_tap_attack()
		if game.hp <= 1 and game.potions > 0 and (st == 9 or st == 1):
			await _maybe_drink()
		await _wait(1)
	_release_all()
	if is_instance_valid(boss) and boss.hp > 0:
		_log("kuzgun kazandı (canı %d/%d, %.0f sn)" % [boss.hp, boss.max_hp, (frame - began) * DT])
		await _wait(60)
	else:
		_log("KUZGUN YENİLDİ (%.0f sn)" % ((frame - began) * DT))
		await _wait(170)
		await _shot("kuzgun_zafer")


## Son boss. Pençeden uzaklaşır, dalga ve hücumun üstünden çift zıplar, dinlenirken vurur.
## The god-king: blocks the sword, jumps over the wheel, walks out of crystals and blades, strikes when he stands.
## It is not a perfect player: it only looks at things every few frames.
func _fight_king(attempt: int) -> void:
	_log("God-king, try %d" % attempt)
	await _wait(10)
	_hold("move_left", true)
	await _wait(80)
	_release_all()
	var boss: Node2D = get_nodes_in_group("boss")[0]
	var began := frame
	var marks := [frame]
	var phase := 1
	var jump := -1
	var go := 0.0
	var hurt := [0, 0, 0, 0]
	var hp := int(game.hp)
	while is_instance_valid(boss) and boss.hp > 0 and not player.is_dead():
		if frame - began > 60 * 300:
			problems.append("the god-king took longer than five minutes")
			break
		if world.dialog.visible:
			_release_all()
			await _menu_key("jump")
			continue
		if not player.input_enabled:
			_release_all()
			await _wait(1)
			hp = game.hp
			continue
		if boss._phase != phase:
			phase = boss._phase
			marks.append(frame)
		if game.hp < hp:
			hurt[phase] += hp - game.hp
		hp = game.hp
		var d := boss.global_position - player.global_position
		var dist := absf(d.x)
		var toward := signf(d.x)
		var low: bool = boss.global_position.y > 300.0
		if frame % 5 == 0:
			go = 0.0
			if boss._wheel:
				go = 0.0
			elif low:
				go = toward if dist > 52.0 else (-toward if dist < 34.0 else 0.0)
			else:
				go = toward if dist > 40.0 else 0.0
			# out of the way of crystals and blades
			var x := player.global_position.x
			var danger := func(at: float) -> bool:
				return get_nodes_in_group("king_hazard").any(func(n: Node2D) -> bool: return n.time_left() < 0.9 and absf(n.global_position.x - at) < 30.0)
			if danger.call(x):
				for step in [12.0, 24.0, 36.0, 48.0, 60.0, 72.0]:
					if not danger.call(x + step) and x + step < 740.0:
						go = 1.0
						break
					if not danger.call(x - step) and x - step > 28.0:
						go = -1.0
						break
			elif go != 0.0 and danger.call(x + go * 20.0):
				go = 0.0
		var block: bool = low and boss._state == 1 and not boss._wheel and dist < 130.0 and (boss._strike_left > 0.0 or (boss._hand_glow > 0.0 and boss._hand_glow < 0.14))
		if boss._wheel and boss._speed < 1000.0 and dist < 96.0 and boss._face == -toward and player.is_on_floor() and jump < 0:
			jump = 0
		if jump >= 0:
			jump += 1
			_hold("jump", jump < 20)
			if jump > 30 and player.is_on_floor():
				jump = -1
		for p: Node2D in get_nodes_in_group("projectile"):
			if p.global_position.distance_to(player.global_position) < 46.0:
				_tap_attack()
		if block and player.is_on_floor():
			_hold("move_left", false)
			_hold("move_right", false)
			if player.facing != int(toward):
				_hold("move_right" if toward > 0.0 else "move_left", true)
			_hold("block", true)
			await _wait(1)
			continue
		_hold("block", false)
		if low and dist < 62.0 and not boss._wheel:
			if player.facing == int(toward):
				_tap_attack()
			else:
				go = toward
		elif not low and game.has_arrows() and frame % 40 == 0:
			_hold("bow", true)
			await _wait(2)
			_hold("bow", false)
		_hold("move_right", go > 0.0)
		_hold("move_left", go < 0.0)
		if game.hp <= 2 and game.potions > 0 and low and boss._state == 2:
			await _maybe_drink()
		await _wait(1)
	_release_all()
	marks.append(frame)
	var times := []
	for i in marks.size() - 1:
		times.append("%.0f" % ((marks[i + 1] - marks[i]) * DT))
	_log("%s after %.0f s, seconds for each phase %s, hearts lost %s" % ["KING BEATEN" if not is_instance_valid(boss) or boss.hp <= 0 else "king wins (%d/%d)" % [boss.hp, boss.max_hp], (frame - began) * DT, times, hurt.slice(1)])


func _fight_morvath(attempt: int) -> void:
	_log("Morvath denemesi %d" % attempt)
	var boss: Node2D = null
	for e in get_nodes_in_group("enemy"):
		boss = e
	if boss == null:
		return
	var far := 41.0
	var near := 31.0
	var began := frame
	var jump := -1        # zıplamanın kaçıncı karesi (-1: yerde)
	var bolt_x := 0.0
	var was := -1
	while is_instance_valid(boss) and boss.hp > 0 and not player.is_dead():
		if frame - began > 60 * 300:
			problems.append("Morvath dövüşü 5 dakikada bitmedi")
			break
		if world.dialog.visible:
			_release_all()
			await _menu_key("jump")
			continue
		var d := boss.global_position - player.global_position
		var dist := absf(d.x)
		var toward := signf(d.x)
		var st := int(boss._state)
		if st != was:
			was = st
			bolt_x = player.global_position.x + 26.0
		var go := 0.0
		var threat := false
		match st:
			0:
				go = -1.0
			4:
				go = -toward if dist < 75.0 else 0.0
			7:
				threat = dist < 125.0 and boss._face == -toward
			6, 5:
				go = signf(384.0 - player.global_position.x) if absf(384.0 - player.global_position.x) > 60.0 else 0.0
			_:
				if st == 8 and boss._last_attack == "lightning":
					go = signf(bolt_x - player.global_position.x) if absf(bolt_x - player.global_position.x) > 4.0 else 0.0
				elif dist > far:
					go = toward
				elif dist < near:
					go = -toward
		for n in world.room.get_children():
			if n.get_script() and n.get_script().resource_path.ends_with("shockwave.gd"):
				var wx: float = player.global_position.x - n.global_position.x
				if signf(wx) == n.direction and absf(wx) < 95.0:
					threat = true
		for p: Node2D in get_nodes_in_group("projectile"):
			if p.global_position.distance_to(player.global_position) < 44.0:
				_tap_attack()
		if threat and player.is_on_floor() and jump < 0:
			jump = 0
		if jump >= 0:
			jump += 1
			_hold("jump", jump < 18 or (jump >= 21 and jump < 44))
			if jump > 48 and player.is_on_floor():
				jump = -1
		if dist < far + 9.0 and absf(d.y) < 70.0 and st != 4:
			if player.facing == int(toward):
				_tap_attack()
			else:
				go = toward
		_hold("move_right", go > 0.0)
		_hold("move_left", go < 0.0)
		if game.hp <= 2 and game.potions > 0 and (st == 9 or st == 10):
			await _maybe_drink()
		await _wait(1)
	_release_all()
	if is_instance_valid(boss) and boss.hp > 0:
		_log("Morvath kazandı (canı %d/%d, %.0f sn)" % [boss.hp, boss.max_hp, (frame - began) * DT])
	else:
		_log("MORVATH YENİLDİ (%.0f sn)" % ((frame - began) * DT))


## Kuzgundan sonra: Lenny ile konuş, tırman, Morvath'ı yen, son ekranı gör.
func _finale() -> void:
	await _travel_path("terrace")
	await _travel("courtyard")
	await _shop(["sharp_sword", "heart_1", "potion", "potion", "heart_2"])
	if not game.flags.has("lenny_told"):
		problems.append("Lenny, Morvath'ın yerini söylemedi")
	for attempt in 30:
		await _until_ready()
		await _door("c", "throne") if world.room.id == "market" else await _travel_path("throne")
		if world.room.id != "throne":
			continue
		await _fight_morvath(attempt + 1)
		if not player.is_dead():
			break
	for i in 1500:  # final konuşması ve son ekran
		if (game.bosses.has("morvath") or game.flags.has("first_ending")):
			break
		if world.dialog.visible:
			await _menu_key("jump")
		await _wait(1)
	if not (game.bosses.has("morvath") or game.flags.has("first_ending")):
		problems.append("Morvath 30 denemede yenilemedi")
	await _wait(5)


# ------------------------------------------------------------------ Yol bulma

func _cellc(x: int, y: int) -> String:
	return world.room.cell(x, y)


func _solid(x: int, y: int) -> bool:
	var c := _cellc(x, y)
	return c == "#" or c == "X" or c == "W" or c == "Z"


func _is_spike(x: int, y: int) -> bool:
	return _cellc(x, y) == "^"


func _is_door(c: String) -> bool:
	return c >= "a" and c <= "z"


func _standable(x: int, y: int) -> bool:
	if _solid(x, y) or _solid(x, y - 1):
		return false
	return _solid(x, y + 1) or _cellc(x, y + 1) == "-"


func _cell() -> Vector2i:
	return Vector2i(floori(player.global_position.x / T), floori((player.global_position.y + 8.0) / T))


func _find_cell(ch: String) -> Vector2i:
	for y in world.room.h:
		var x: int = world.room.grid[y].find(ch)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


func _row_clear(from: Vector2i, to_x: int) -> bool:
	for x in range(mini(from.x, to_x), maxi(from.x, to_x) + 1):
		if not _standable(x, from.y) or _is_spike(x, from.y) or _is_door(_cellc(x, from.y)):
			return false
	return true


func _cell_near(p: Vector2) -> Vector2i:
	var best := _cell()
	var best_d := 1e9
	for y in world.room.h:
		for x in world.room.w:
			if _standable(x, y) and not _is_spike(x, y) and not _is_door(_cellc(x, y)):
				var d := Vector2(x * T + 8, y * T).distance_to(p) + (6.0 if y * T < p.y - 12.0 else 0.0)
				if d < best_d:
					best_d = d
					best = Vector2i(x, y)
	return best


## Duran bir noktadan yapılabilecek hareketler: [hedef, plan, maliyet]. hedef: hücre ya da kapı harfi.
func _edges(c: Vector2i) -> Array:
	var key: String = world.room.id + str(world.room.grid.hash()) + str(game.abilities.keys())
	if not _plans.has(key):
		_plans[key] = {}
	if _plans[key].has(c):
		return _plans[key][c]
	var found := {}
	for dir in [-1, 1]:
		# Yürüme: bitişik hücre
		var nx: int = c.x + dir
		if _is_door(_cellc(nx, c.y)) and not _solid(nx, c.y):
			_offer(found, _cellc(nx, c.y), {"walk": dir}, 1.0)
		elif _standable(nx, c.y):
			_offer(found, Vector2i(nx, c.y), {"walk": dir}, 1.0 + (30.0 if _is_spike(nx, c.y) else 0.0))
		for jump in [false, true]:
			if not jump and _standable(nx, c.y):
				continue
			for delay in ([0, 10, 20] if jump else [0]):
				for length in [8, 14, 20, 27, 34, 42, 200]:
					_simulate(c, dir, jump, delay, length, found)
	_simulate(c, 0, true, 0, 0, found)
	var can_dash: bool = game.has_ability("dash")
	var can_double: bool = game.has_ability("double_jump")
	for dir in [-1, 1]:
		for length in [27, 200]:
			if can_dash:
				for d in [6, 14, 22, 30]:
					_simulate(c, dir, true, 0, length, found, {"dash": d})
			if can_double:
				for j in [24, 30, 38]:
					_simulate(c, dir, true, 0, length, found, {"double": j})
					if can_dash:
						for d in [8, 16, 26, 36]:
							_simulate(c, dir, true, 0, length, found, {"double": j, "dash": j + d})
		if can_double:
			for delay in [20, 30, 40]:  # önce dik yüksel, sonra yana geç
				_simulate(c, dir, true, delay, 200, found, {"double": 24})
		if strict:  # kenardan tam hızla çıkış ve düşerken geç zıplama
			for off in [0.0, 8.0, 12.0]:
				for late in [0, 4, 8, 12, 16, 20, 24]:
					_simulate(c, dir, late == 0, 0, 200, found, {"off": off, "vx": player.run_speed, "late": late})
					if can_double:
						for j in [18, 30, 42]:
							_simulate(c, dir, late == 0, 0, 200, found, {"off": off, "vx": player.run_speed, "late": late, "double": late + j})
					if can_dash:
						for d in [6, 14, 22, 30]:
							_simulate(c, dir, late == 0, 0, 200, found, {"off": off, "vx": player.run_speed, "late": late, "dash": late + d})
	var list := found.values()
	_plans[key][c] = list
	return list


func _offer(found: Dictionary, target: Variant, plan: Dictionary, cost: float) -> void:
	if not found.has(target) or found[target][2] > cost:
		found[target] = [target, plan, cost]


## player.gd'deki hareketin aynısını ızgara üstünde hesaplar.
func _simulate(c: Vector2i, dir: int, jump: bool, delay: int, length: int, found: Dictionary, extra := {}) -> void:
	var p := Vector2(c.x * T + 8.0 + dir * float(extra.get("off", 0.0)), (c.y + 1) * T - 11.0)
	var v := Vector2(dir * float(extra.get("vx", 0.0)), 0.0)
	var plan := {"dir": dir, "jump": jump, "delay": delay, "length": length}
	plan.merge(extra)
	var air := 0
	var g: float = 2.0 * player.jump_height / (player.time_to_peak * player.time_to_peak)
	var cost := 4.0 + (3.0 if not extra.is_empty() else 0.0)
	if jump:
		v.y = -2.0 * player.jump_height / player.time_to_peak
	var left_ground := jump
	for i in 170:
		var d := dir if i >= delay and i < delay + length else 0
		var acc: float = (player.ground_accel if d != 0 else player.ground_decel) if not left_ground \
				else (player.air_accel if d != 0 else player.air_decel)
		v.x = move_toward(v.x, d * player.run_speed, acc * DT)
		if not (jump and i == 0):
			v.y = minf(v.y + g * (player.fall_gravity_mult if v.y > 0.0 else 1.0) * DT, player.max_fall_speed)
		if extra.get("late", 0) > 0 and left_ground:
			air += 1
			if air == extra["late"]:
				v.y = -2.0 * player.jump_height / player.time_to_peak
		if extra.get("double", -1) == i:
			v.y = -2.0 * player.jump_height / player.time_to_peak
		if extra.has("dash") and i >= extra["dash"] and i < extra["dash"] + 10:
			v = Vector2(dir * player.dash_speed, 0.0)
		# yatay
		var nx := p.x + v.x * DT
		if _box_hits(nx, p.y - 0.2):
			v.x = 0.0
		else:
			p.x = nx
		# dikey
		var ny := p.y + v.y * DT
		var bottom := p.y + 11.0
		if v.y < 0.0:
			if _box_hits(p.x, ny):
				v.y = 0.0
			else:
				p.y = ny
		else:
			var row := floori((ny + 11.0) / T)
			var floor_y := row * T
			var lands := false
			for cx in [floori((p.x - 4.9) / T), floori((p.x + 4.9) / T)]:
				if _solid(cx, row) or (_cellc(cx, row) == "-" and bottom <= floor_y + 0.5):
					lands = true
			if lands and bottom <= floor_y + 8.0:
				p.y = floor_y - 11.0
				if left_ground:
					if absf(v.x) > player.run_speed + 5.0:  # atılımla inince biraz kayar
						p.x += signf(v.x) * v.x * v.x / (2.0 * player.ground_decel)
					var cell := Vector2i(floori(p.x / T), row - 1)
					# kenara kıl payı basan inişlere güvenme
					if _standable(cell.x, cell.y):
						if _is_spike(cell.x, cell.y):
							cost += 30.0
						_offer(found, cell, plan, cost + i * 0.12)
					return
				v.y = 0.0
			else:
				p.y = ny
				left_ground = true
		for oy in [-10.0, 0.0, 10.0]:
			var ch := _cellc(floori(p.x / T), floori((p.y + oy) / T))
			if _is_door(ch):
				_offer(found, ch, plan, cost + i * 0.12)
				return


func _box_hits(x: float, y: float) -> bool:
	for cx in [floori((x - 4.9) / T), floori((x + 4.9) / T)]:
		for oy in [-10.9, 0.0, 10.7]:
			if _solid(cx, floori((y + oy) / T)):
				return true
	return false


func _maybe_drink() -> void:
	if game.potions > 0 and game.hp <= 2 and player.is_on_floor():
		_release_all()
		var before: int = game.potions
		await _press("potion", 2)
		await _wait(34)
		if game.potions < before:
			_log("iksir içti")


## Hedefe giden yolun ilk adımını oynar. Yol yoksa false.
func _step(is_goal: Callable) -> bool:
	if not player.is_on_floor():
		await _land()
		if world._busy or not player.is_on_floor():
			return true
	if _nearest_enemy(90.0) == null:
		await _maybe_drink()
	var near := _nearest_enemy(60.0)
	if near and await _fight(near):
		return true
	var start := _cell()
	if not _standable(start.x, start.y):  # kenarda duruyor: en yakın sağlam hücreye kay
		for dx in [-1, 1]:
			if _standable(start.x + dx, start.y):
				await _goto_x((start.x + dx) * T + 8.0)
				return true
	var path := _find_path(start, is_goal)
	if path.is_empty():
		return false
	var plan: Dictionary = path[0][1]
	_last_plan = str(path[0])
	if plan.has("walk"):
		var n := 0
		while n < path.size() and path[n][1].get("walk", 0) == plan["walk"]:
			n += 1
		var last: Variant = path[n - 1][0]
		var to_x: float = (last.x * T + 8.0) if last is Vector2i else player.global_position.x + plan["walk"] * 400.0
		await _goto_x(to_x, true)
		return true
	await _goto_x(start.x * T + 8.0)
	if _cell() != start or not player.is_on_floor():
		return true
	if plan.has("dash"):
		while player._dash_cd > 0.0:
			await _wait(1)
	# Havadaki yol: önceden hesaplanan tuşları aynen bas
	for i in 190:
		var on: bool = i >= plan["delay"] and i < plan["delay"] + plan["length"]
		_hold("move_left", on and plan["dir"] < 0)
		_hold("move_right", on and plan["dir"] > 0)
		var dj: int = plan.get("double", -99)
		_hold("jump", plan["jump"] and i != dj - 1 and i != dj - 2)
		_hold("dash", plan.has("dash") and i >= plan["dash"] and i < plan["dash"] + 2)
		await _wait(1)
		if world._busy or player.is_dead() or player._hurt_lock > 0.0:
			break
		if i > 3 and player.is_on_floor() and (plan["jump"] or _cell().y != start.y):
			break
	_release_all()
	while player.is_on_floor() and absf(player.velocity.x) > 5.0:  # tamamen dur
		await _wait(1)
	await _wait(2)
	return true


func _find_path(start: Vector2i, is_goal: Callable) -> Array:
	var dist := {start: 0.0}
	var prev := {}
	var open := [start]
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if dist[open[i]] < dist[open[bi]]:
				bi = i
		var cur: Variant = open[bi]
		open.remove_at(bi)
		if is_goal.call(cur):
			var path := []
			while prev.has(cur):
				path.push_front(prev[cur][1])
				cur = prev[cur][0]
			return path
		if cur is String:
			continue  # başka kapıdan geçme
		for e: Array in _edges(cur):
			var nd: float = dist[cur] + e[2]
			if not dist.has(e[0]) or nd < dist[e[0]] - 0.001:
				if not dist.has(e[0]) or not open.has(e[0]):
					open.append(e[0])
				dist[e[0]] = nd
				prev[e[0]] = [cur, e]
	return []


# ------------------------------------------------------------------ Tuşlar

func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _hold(action: String, on: bool) -> void:
	if on == _held.get(action, false):
		return
	_held[action] = on
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _release_all() -> void:
	for a: String in _held.keys():
		_hold(a, false)
	Input.action_release("attack")


func _press(action: String, frames: int, keep := false) -> void:
	Input.action_press(action)
	await _wait(frames)
	if keep:
		_held[action] = true
	else:
		Input.action_release(action)


func _menu_key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame
		await process_frame


func _face(dir: float) -> void:
	var a := "move_right" if dir > 0.0 else "move_left"
	if player.facing != int(dir):
		await _press(a, 2)
		await _wait(4)


func _land() -> void:
	for i in 150:
		if player.is_on_floor() or world._busy or player.is_dead():
			break
		# Delikten yukarı çıktıysa en yakın zemine yönel
		var c := _cell()
		var below := false
		for y in range(c.y, world.room.h):
			if _is_door(_cellc(c.x, y)):
				below = true
		if below:
			var go := 0
			for k in range(1, 5):
				for s in [1, -1]:
					if go == 0 and not _is_door(_cellc(c.x + s * k, world.room.h - 1)):
						go = s
			_hold("move_right", go > 0)
			_hold("move_left", go < 0)
		await _wait(1)
	_release_all()
	await _wait(1)


func _until_ready() -> void:
	_release_all()
	for i in 600:
		if world.game_over_menu.visible:
			world._on_game_over_chosen(0)
		if not world._busy and not player.is_dead() and not paused:
			break
		await _wait(1)
	if not player.is_on_floor():
		await _land()


## Yürüyerek x'e gider ve durur. run: yolda düşman görünce / oda değişince bırakır.
func _goto_x(x: float, watch := false) -> void:
	var blocked := 0
	for i in 500:
		var dx := x - player.global_position.x
		if world._busy or player.is_dead():
			break
		if absf(dx) < 2.5 and absf(player.velocity.x) < 20.0:
			break
		if watch and not player.is_on_floor():
			break
		blocked = blocked + 1 if player.is_on_wall() and player.is_on_floor() else 0
		if blocked > 8:  # duvara dayandı (ör. çukura düştü): yolu yeniden hesapla
			break
		if watch:
			var e := _nearest_enemy(58.0)
			if e and absf(e.global_position.y - player.global_position.y) < 24.0:
				break
			# üstüne gelen gölge topunu kes
			for p: Node2D in get_nodes_in_group("projectile"):
				if p.global_position.distance_to(player.global_position) < 40.0:
					_tap_attack()
		# durma mesafesini hesaba kat
		var brake: float = player.velocity.x * player.velocity.x / (2.0 * player.ground_decel)
		var go := 0
		if absf(dx) > brake + 1.0:
			go = int(signf(dx))
			if absf(dx) < 8.0 and i % 3 != 0:
				go = 0
		_hold("move_right", go > 0)
		_hold("move_left", go < 0)
		await _wait(1)
	_release_all()
	await _wait(2)


func _shot(shot_name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	await process_frame
	root.get_texture().get_image().save_png("%s/p_%s_%s.png" % [out, mode, shot_name])
