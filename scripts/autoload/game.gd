extends Node
## Oyunun kalıcı durumu (autoload "Game"): altın, can, ziyaret edilen odalar, sandıklar,
## bulunan vagon durakları, satın alınan eşyalar. Oda değişince silinmeyen her şey burada.

signal gold_changed(total: int)
signal health_changed(hp: int, max_hp: int)
signal upgrades_changed

const START_ROOM := "tutorial"
const BASE_MAX_HP := 5

## Tüccarın sattıkları. "once": sadece bir kez alınabilir.
const SHOP_ITEMS := [
	{"id": "potion", "name": "Şifa İksiri", "desc": "Yanında taşırsın; istediğin an içince canını doldurur. En fazla 2 tane.", "price": 35, "once": false},
	{"id": "sharp_sword", "name": "Bilenmiş Kılıç", "desc": "Kılıç hasarın 2 katına çıkar.", "price": 130, "once": true},
	{"id": "long_sword", "name": "Uzun Kılıç", "desc": "Kılıcın daha uzağa ulaşır.", "price": 90, "once": true},
	{"id": "heart_1", "name": "Cesaret Kalbi", "desc": "En yüksek canın +1 artar.", "price": 70, "once": true},
	{"id": "heart_2", "name": "Yemin Kalbi", "desc": "En yüksek canın bir kez daha +1 artar.", "price": 160, "once": true},
]

const MAX_POTIONS := 2

## Mühürlü kapıların anahtarları, hikâye bölümüne göre. Parçalar odalardaki 'K' hücrelerinde.
const KEYS := {
	1: {"flag": "shadow_key", "seal": "seal_open", "name": "Gölge Anahtarı", "place": "Gölge Mağarası'ndaki kilitli kapı",
		"color": Color(0.8, 0.55, 1.0), "rooms": ["library", "east_station", "dungeon"]},
	2: {"flag": "frost_key", "seal": "frost_seal_open", "name": "Buz Anahtarı", "place": "Buz Tapınağı'ndaki kilitli kapı",
		"color": Color(0.55, 0.92, 1.0), "rooms": ["frost_garden", "howling_bridge"]},
}

var gold := 0
var potions := 0                     ## Taşınan Şifa İksiri sayısı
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
var start_room := START_ROOM         ## Testler başka bir odadan başlatabilir


# ------------------------------------------------------------------ Kayıt

const SAVE_PATH := "user://kayit.dat"
const SAVE_VERSION := 1
const SAVED := ["gold", "potions", "max_hp", "hp", "visited", "opened_chests", "stations", "purchased",
		"respawn_room", "flags", "abilities", "bosses", "play_time", "deaths"]
## Sonradan eklenen değerler: eski kayıtlarda yoksa kayıt yine de açılsın.
const ADDED_LATER := ["play_time", "deaths"]

## Sadece başlık ekranından başlayan oyun kaydedilir; testler oyuncunun kaydına dokunmaz.
var save_enabled := false
var continue_requested := false      ## Başlıkta "Devam Et" seçildi: dünya kurulurken kayıt yüklenir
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
			data[key] = get(key) * 0  # eski kayıt: sıfırdan başlasın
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
		push_warning("Oyun kaydedilemedi: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(data)
	f.close()
	var err := DirAccess.rename_absolute(tmp, save_path)
	if err != OK:
		push_warning("Oyun kaydedilemedi: %s" % error_string(err))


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


func heal_full() -> void:
	set_hp(max_hp)


# ------------------------------------------------------------------ Market

func item_by_id(id: String) -> Dictionary:
	for item: Dictionary in SHOP_ITEMS:
		if item["id"] == id:
			return item
	return {}


func is_sold_out(item: Dictionary) -> bool:
	return item["once"] and purchased.has(item["id"])


## Satın almayı dener. Başarılıysa "" döner, değilse sebebini.
func buy(id: String) -> String:
	var item := item_by_id(id)
	if item.is_empty():
		return "Böyle bir eşya yok."
	if is_sold_out(item):
		return "Bu zaten sende."
	if gold < item["price"]:
		return "Yeterli altının yok!"
	if id == "potion" and potions >= MAX_POTIONS:
		return "En fazla %d iksir taşıyabilirsin." % MAX_POTIONS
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
		return "%s bulundu (%d/%d). %s artık açılabilir!" % [key["name"], n, total, key["place"]]
	return "%s bulundu (%d/%d). Diğerleri başka odalarda olmalı." % [key["name"], n, total]


## Ekranın sağ üstünde yazan görev ("" ise görev yok).
func current_quest() -> String:
	if bosses.has("morvath"):
		return ""
	if flags.has("lenny_told"):
		return "Morvath'ı bul"
	if bosses.has("raven"):
		return "Lenny'ye geri dön"
	if flags.has("tutorial_done") and not flags.has("met_lenny"):
		return "Speak to Lenny"
	return ""


func has_ability(id: String) -> bool:
	return abilities.has(id)


func sword_damage() -> int:
	return 2 if purchased.has("sharp_sword") else 1


func sword_reach() -> float:
	return 1.4 if purchased.has("long_sword") else 1.0
