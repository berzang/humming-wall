extends Node
## Oyunun kalıcı durumu (autoload "Game"): altın, can, ziyaret edilen odalar, sandıklar,
## bulunan vagon durakları, satın alınan eşyalar. Oda değişince silinmeyen her şey burada.

signal gold_changed(total: int)
signal health_changed(hp: int, max_hp: int)
signal upgrades_changed

const START_ROOM := "forest"
const BASE_MAX_HP := 3

## Tüccarın sattıkları. "once": sadece bir kez alınabilir.
const SHOP_ITEMS := [
	{"id": "potion", "name": "Healing Tonic", "desc": "Warm as a hearth. Drink it any time and every wound closes. You can carry 2.", "price": 35, "once": false},
	{"id": "heart_1", "name": "Heart of Courage", "desc": "One more heart.", "price": 70, "once": true},
	{"id": "heart_2", "name": "Heart of the Promise", "desc": "And one more. For her.", "price": 160, "once": true},
	{"id": "sharp_sword", "name": "Honed Blade", "desc": "Hob grinds your sword all night. It cuts twice as deep.", "price": 90, "once": true, "seller": "smith"},
	{"id": "crystal_sword", "name": "Tobin's Blade", "desc": "Forged with the piece that grew over his heart. It cuts three times as deep and reaches further.", "price": 150, "once": true,
			"seller": "smith", "needs": "tobin_crystal", "missing": "Hob needs something harder than steel for this one."},
]

const MAX_POTIONS := 2
const MAX_ARROWS := 6

## Mühürlü kapıların anahtarları, hikâye bölümüne göre. Parçalar odalardaki 'K' hücrelerinde.
const KEYS := {
	1: {"flag": "shadow_key", "seal": "seal_open", "name": "Shadow Key", "place": "The locked door in the Shadow Cave",
		"color": Color(0.8, 0.55, 1.0), "rooms": ["library", "east_station", "dungeon"]},
	2: {"flag": "frost_key", "seal": "frost_seal_open", "name": "Frost Key", "place": "The locked door in the Ice Sanctum",
		"color": Color(0.55, 0.92, 1.0), "rooms": ["frost_garden", "howling_bridge"]},
}

var gold := 0
var potions := 0                     ## Taşınan Şifa İksiri sayısı
var arrows := MAX_ARROWS             ## In the quiver. Sword hits, wagon stations and picked up arrows fill it.
var endless_arrows := false          ## During the archery game
var chapter := 1                     ## Bulunulan bölge (oda verisindeki "chapter"); oyuncuya söylenmez
var max_hp := BASE_MAX_HP
var hp := BASE_MAX_HP
var visited: Dictionary = {}         ## oda_id -> true
var opened_chests: Dictionary = {}   ## "oda:x,y" -> true
var stations: Dictionary = {}        ## vagon durağı bulunan oda_id -> true
var purchased: Dictionary = {}       ## eşya_id -> adet
var respawn_room := START_ROOM       ## Ölünce dönülecek durak (en son dinlenilen)
var flags: Dictionary = {}           ## Hikâye / dünya durumu: "shadow_key", "seal_open" ...
var abilities: Dictionary = {}       ## Kazanılan yetenekler: "dash"
var bosses: Dictionary = {}          ## Yenilen boss'lar: "warden", "raven", "morvath"
var play_time := 0.0                 ## Oynama süresi (saniye), son ekranda gösterilir
var deaths := 0                      ## Ölüm sayısı, son ekranda gösterilir
var open_secrets := false            ## Tests: cracked walls and shortcut gates are open everywhere
var keep_state := false              ## The world is built again without starting a new game (first ending)
var start_room := START_ROOM         ## Testler başka bir odadan başlatabilir


# ------------------------------------------------------------------ Kayıt

const SAVE_PATH := "user://last_oath.dat"  ## The first version saved to kayit.dat: that file is left alone
const SAVE_VERSION := 1
const SAVED := ["gold", "potions", "max_hp", "hp", "visited", "opened_chests", "stations", "purchased",
		"respawn_room", "flags", "abilities", "bosses", "play_time", "deaths", "arrows"]
## Sonradan eklenen değerler: eski kayıtlarda yoksa kayıt yine de açılsın.
const ADDED_LATER := ["play_time", "deaths", "arrows"]

## Sadece başlık ekranından başlayan oyun kaydedilir; testler oyuncunun kaydına dokunmaz.
var save_enabled := false
var continue_requested := false      ## Başlıkta "Continue" seçildi: dünya kurulurken kayıt yüklenir
var save_path := SAVE_PATH


func has_save() -> bool:
	return not _read_save().is_empty()


func _read_save() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null or f.get_length() < 8:
		return {}
	var data: Variant = f.get_var()
	if not data is Dictionary or data.get("version", 0) != SAVE_VERSION:
		return {}
	for key: String in SAVED:
		if not data.has(key) and key in ADDED_LATER:
			data[key] = MAX_ARROWS if key == "arrows" else get(key) * 0  # older save
		if not data.has(key) or typeof(data[key]) != typeof(get(key)):
			return {}
	return data


## Önce geçici dosyaya yazar: yazarken oyun kapanırsa eski kayıt bozulmaz.
func save_game() -> void:
	if not save_enabled:
		return
	var data := {"version": SAVE_VERSION}
	for key: String in SAVED:
		data[key] = get(key)
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save the game: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(data)
	f.close()
	var err := DirAccess.rename_absolute(tmp, save_path)
	if err != OK:
		push_warning("Could not save the game: %s" % error_string(err))


func load_game() -> bool:
	var data := _read_save()
	if data.is_empty():
		return false
	new_game()
	for key: String in SAVED:
		set(key, data[key])
	if not RoomDB.ROOMS.has(respawn_room):
		respawn_room = START_ROOM
	for id: String in visited.keys():
		if not RoomDB.ROOMS.has(id):
			visited.erase(id)
	if hp <= 0:
		hp = max_hp
	gold_changed.emit(gold)
	health_changed.emit(hp, max_hp)
	upgrades_changed.emit()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func new_game() -> void:
	gold = 0
	potions = 0
	chapter = 1
	max_hp = BASE_MAX_HP
	hp = max_hp
	visited.clear()
	opened_chests.clear()
	stations.clear()
	purchased.clear()
	flags.clear()
	abilities.clear()
	bosses.clear()
	play_time = 0.0
	deaths = 0
	arrows = MAX_ARROWS
	endless_arrows = false
	if easy_wanted:
		flags["easy"] = true
		max_hp += 2
		hp = max_hp
	respawn_room = START_ROOM
	gold_changed.emit(gold)
	health_changed.emit(hp, max_hp)
	upgrades_changed.emit()


func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)


func set_hp(value: int) -> void:
	hp = clampi(value, 0, max_hp)
	health_changed.emit(hp, max_hp)


func max_arrows() -> int:
	return MAX_ARROWS + (4 if flags.has("big_quiver") or flags.has("freed:archer") else 0)


func has_arrows() -> bool:
	return arrows > 0 or endless_arrows


func add_arrows(amount: int) -> void:
	arrows = clampi(arrows + amount, 0, max_arrows())


func use_arrow() -> void:
	if not endless_arrows:
		add_arrows(-1)


func refill_arrows() -> void:
	arrows = max_arrows()


func heal_full() -> void:
	set_hp(max_hp)


# ------------------------------------------------------------------ Market

func item_by_id(id: String) -> Dictionary:
	for item: Dictionary in SHOP_ITEMS:
		if item["id"] == id:
			return item
	return {}


## A thankful neighbour gives a bag when the street lamps burn again.
func max_potions() -> int:
	return MAX_POTIONS + (1 if flags.has("big_bag") or flags.has("freed:healer") else 0)


func is_sold_out(item: Dictionary) -> bool:
	return item["once"] and purchased.has(item["id"])


## Satın almayı dener. Başarılıysa "" döner, değilse sebebini.
func buy(id: String) -> String:
	var item := item_by_id(id)
	if item.is_empty():
		return "There is no such item."
	if is_sold_out(item):
		return "You already carry this."
	if item.has("needs") and not flags.has(item["needs"]):
		return item["missing"]
	if gold < item["price"]:
		return "Not enough gold, lad."
	if id == "potion" and potions >= max_potions():
		return Lang.t("You can carry at most %d potions.") % max_potions()
	gold -= item["price"]
	purchased[id] = purchased.get(id, 0) + 1
	match id:
		"potion":
			potions += 1
		"heart_1", "heart_2":
			max_hp += 1
			heal_full()
	gold_changed.emit(gold)
	upgrades_changed.emit()
	return ""


## Taşınan iksirlerden birini içer.
func drink_potion() -> bool:
	if potions <= 0 or hp >= max_hp:
		return false
	potions -= 1
	heal_full()
	return true


# ------------------------------------------------------------------ Anahtar parçaları

func key_pieces(ch: int) -> int:
	var n := 0
	for id: String in KEYS[ch]["rooms"]:
		if flags.has("key_piece:" + id):
			n += 1
	return n


## Parçayı alır; hepsi tamamlanınca anahtar oluşur. Oyuncuya gösterilecek metni döndürür.
func collect_piece(ch: int, room_id: String) -> String:
	flags["key_piece:" + room_id] = true
	var key: Dictionary = KEYS[ch]
	var total: int = key["rooms"].size()
	var n := key_pieces(ch)
	if n >= total:
		flags[key["flag"]] = true
		return "%s found (%d/%d). %s can be opened now!" % [key["name"], n, total, key["place"]]
	return "%s piece found (%d/%d). The others must be in other rooms." % [key["name"], n, total]


## Ekranın sağ üstünde yazan görev ("" ise görev yok).
func current_quest() -> String:
	if bosses.has("morvath"):
		return ""
	if not visited.is_empty() and RoomDB.WORLD.has(visited.keys()[-1]):
		return _quest()
	if flags.has("lenny_told"):
		return "Find Morvath"
	if bosses.has("raven"):
		return "Return to Lenny"
	if flags.has("tutorial_done") and not flags.has("met_lenny"):
		return "Speak to Lenny"
	if flags.has("met_lenny"):
		return "Her memories: %d/%d" % [Memories.count(), Memories.ORDER.size()]
	return ""


## Easy: two more hearts, more time to recover and to block, slower and weaker enemies. Chosen when a game begins.
func easy() -> bool:
	return flags.has("easy")


var easy_wanted := false             ## The choice of the title screen for the next new game

## The goal of the story so far.
func _quest() -> String:
	if not visited.has("village_street"):
		return "Go home"
	if not flags.has("met_lenny"):
		return "Find out what happened"
	if not visited.has("graveyard"):
		return "Follow the wagon tracks"
	if not flags.has("wall:graveyard"):
		return "Find a way into the castle"
	if visited.has("castle_tower"):
		return "Find Runa"
	if bosses.has("raven"):
		return "Get out of the mine!"
	return Lang.t("Bring them home: %d/%d") % [People.freed(), People.TAKEN.size()]


## Oathfire (Beacon Keeper): only at full health.
func oathfire_ready() -> bool:
	return has_ability("oathfire") and hp >= max_hp


func has_ability(id: String) -> bool:
	return abilities.has(id)


func sword_damage() -> int:
	if purchased.has("crystal_sword"):
		return 3
	return 2 if purchased.has("sharp_sword") else 1


func sword_reach() -> float:
	if purchased.has("long_sword"):  # only in old tests
		return 1.4
	return 1.25 if purchased.has("crystal_sword") else 1.0
