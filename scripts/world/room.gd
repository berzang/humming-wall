class_name Room
extends Node2D
## Bir odayı RoomDB verisinden kurar: zemin, platformlar, dikenler, kapılar, düşmanlar, sandıklar.
## Odaya her girildiğinde sıfırdan kurulur — bu yüzden düşmanlar her girişte yenilenir.

signal door_entered(door: String)

const TILE := 16
const CrawlerScript := preload("res://scripts/enemies/crawler.gd")
const FlyerScript := preload("res://scripts/enemies/flyer.gd")
const SpitterScript := preload("res://scripts/enemies/spitter.gd")
const ChestScript := preload("res://scripts/pickups/chest.gd")
const StationScript := preload("res://scripts/world/station.gd")
const MerchantScript := preload("res://scripts/world/merchant.gd")
const WardenScript := preload("res://scripts/enemies/warden.gd")
const SignScript := preload("res://scripts/world/sign.gd")
const LockedDoorScript := preload("res://scripts/world/locked_door.gd")
const DummyScript := preload("res://scripts/world/training_dummy.gd")
const TutorialScript := preload("res://scripts/world/tutorial.gd")
const RavenScript := preload("res://scripts/enemies/raven.gd")
const GuardScript := preload("res://scripts/enemies/guard.gd")
const LeaperScript := preload("res://scripts/enemies/leaper.gd")
const IceEyeScript := preload("res://scripts/enemies/ice_eye.gd")
const IcicleScript := preload("res://scripts/enemies/icicle.gd")
const StoryItemScript := preload("res://scripts/pickups/story_item.gd")
const KeyScript := preload("res://scripts/pickups/key_pickup.gd")

const BramScript := preload("res://scripts/enemies/shieldbearer.gd")
const EmberScript := preload("res://scripts/world/ember.gd")
const BeaconScript := preload("res://scripts/enemies/beacon_keeper.gd")
const EchoScript := preload("res://scripts/world/echo.gd")
const GateScript := preload("res://scripts/world/gate.gd")
const LeverScript := preload("res://scripts/world/lever.gd")
const CrackedWallScript := preload("res://scripts/world/cracked_wall.gd")
const LostPersonScript := preload("res://scripts/world/lost_person.gd")
const LostThingScript := preload("res://scripts/pickups/lost_thing.gd")
const MoteScript := preload("res://scripts/pickups/light_mote.gd")
const BrazierScript := preload("res://scripts/world/brazier.gd")
const LampScript := preload("res://scripts/world/lamp.gd")
const MovingScript := preload("res://scripts/world/moving_platform.gd")
const CrumblingScript := preload("res://scripts/world/crumbling_platform.gd")
const GhoulScript := preload("res://scripts/enemies/ghoul.gd")
const CultistScript := preload("res://scripts/enemies/cultist.gd")
const TownspersonScript := preload("res://scripts/world/townsperson.gd")
const TalkerScript := preload("res://scripts/world/talker.gd")
const CaptiveScript := preload("res://scripts/world/captive.gd")
const TobinScript := preload("res://scripts/world/tobin.gd")
const MomentScript := preload("res://scripts/world/moment.gd")
const HomeLampScript := preload("res://scripts/world/home_lamp.gd")
const BellScript := preload("res://scripts/world/bell.gd")
const ThornsScript := preload("res://scripts/world/thorns.gd")
const ChandelierScript := preload("res://scripts/world/chandelier.gd")
const ArcheryScript := preload("res://scripts/world/archery.gd")
const NoteScript := preload("res://scripts/world/note.gd")
const ShardScript := preload("res://scripts/pickups/heart_shard.gd")

const GodKingScript := preload("res://scripts/enemies/god_king.gd")
const MorvathScene := preload("res://scenes/morvath.tscn")
const CageScript := preload("res://scripts/world/cage.gd")

const LAYER_PLAYER := 2
const LAYER_HAZARD := 16

var id := ""
var data: Dictionary = {}
var grid: Array[String] = []
var w := 0
var h := 0
var start_point := Vector2.ZERO
var station_point := Vector2.ZERO   ## Vagon durağı varsa oyuncunun ineceği yer
var has_station := false
var has_merchant := false
var chapter := 1
var key_info: Dictionary = {}  ## Bu bölümün mühür / anahtar bilgisi
var doors: Dictionary = {}  ## harf -> {"rect": Rect2 (piksel), "side": "left"/"right"/"up"/"down"}

var _theme := Color(0.15, 0.15, 0.25)
## Oda tarzı -> karo seti
const STYLE_TILES := {"hall": "castle", "dungeon": "castle", "mine": "cave", "outdoor": "graveyard", "forest": "forest", "cave": "cave", "crystal": "crystal", "storm": "storm", "town": "town", "church": "church", "home": "town"}
const ROW_TOP := 0
const ROW_TRIM := 1
const ROW_WALL := 2
const ROW_FILL := 3
const TILE_PLATFORM := Vector2i(0, 4)
const TILE_SPIKES := Vector2i(3, 4)
const TILE_INVISIBLE := Vector2i(5, 4)
const PROPS := {
	"outdoor": ["tree_1", "stone_1", "bush_small", "stone_2", "tree_3", "stone_3", "statue", "bush_large", "stone_4", "tree_2"],
	"forest": ["fern", "root", "thicket"],
}
const LANTERN := preload("res://assets/props/lantern.png")

var _gate: Node2D
var _cover: TileMapLayer   ## Hides the secret space until its wall is broken
var _shut_doors: Dictionary = {}  ## Doors that a story flag keeps closed: letter -> body
var _ground: TileMapLayer
var _trim: TileMapLayer
var _path_grid := AStarGrid2D.new()  ## Uçan düşmanların yol bulması için (bkz. find_path)
var _door_areas: Dictionary = {}  ## harf -> Area2D


## add_child'dan önce çağrılır.
func setup(room_id: String) -> void:
	id = room_id
	name = "Room_" + room_id
	data = RoomDB.ROOMS[room_id]
	_theme = data.get("color", _theme)
	for row: String in data["map"]:
		w = maxi(w, row.length())
	chapter = data.get("chapter", 1)
	key_info = Game.KEYS[chapter]
	var seal_open := Game.flags.has(key_info["seal"])
	for row: String in data["map"]:
		var r := row.rpad(w, ".")
		if seal_open:
			r = r.replace("X", ".")
		if Game.flags.has("wall:" + id) or Game.open_secrets:
			r = r.replace("W", ".")
		if Game.flags.has("gate:" + id) or Game.open_secrets:
			r = r.replace("Z", ".")
		if Game.flags.has("thorns:" + id) or Game.open_secrets:
			r = r.replace("5", ".")
		grid.append(r)
	h = grid.size()


func _ready() -> void:
	add_to_group("room")
	_build_atmosphere()
	_build_tiles()
	_build_path_grid()
	if style == "mine":
		_draw_mine_wood()
	_scan_cells()
	_build_secrets()
	_shut_story_doors()
	for e: Array in data.get("echoes", []):
		var echo := EchoScript.new()
		echo.lines = e[2]
		_spawn(echo, Vector2(e[0] * TILE + TILE * 0.5, (e[1] + 1) * TILE))
	if data.has("lost"):
		var person := LostPersonScript.new()
		person.id = data["lost"][0]
		_spawn(person, Vector2(data["lost"][1] * TILE + TILE * 0.5, (data["lost"][2] + 1) * TILE))
	if data.has("thing") and not LostThings.found(data["thing"][0]):
		var thing := LostThingScript.new()
		thing.id = data["thing"][0]
		_spawn(thing, Vector2(data["thing"][1] * TILE + TILE * 0.5, data["thing"][2] * TILE + TILE * 0.5))
	for area: Array in data.get("underground", []):
		var earth := ColorRect.new()
		earth.position = Vector2(area[0], area[1]) * TILE
		earth.size = Vector2(area[2], area[3]) * TILE
		earth.color = Color(0.1, 0.075, 0.12)
		earth.z_index = -7  # in front of the sky, behind everything else
		earth.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(earth)
		for i in area[2] * area[3] / 5:  # stones in the earth
			var stone := ColorRect.new()
			stone.position = Vector2(int(Art.hash01(i, 3, 1) * (area[2] * 8 - 4)) * 2, int(Art.hash01(i, 5, 2) * (area[3] * 8 - 4)) * 2)
			stone.size = Vector2(4 + int(Art.hash01(i, 7, 3) * 5) * 2, 4)
			stone.color = Color(0.15, 0.115, 0.17) if i % 3 else Color(0.065, 0.045, 0.085)
			stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
			earth.add_child(stone)
	if data.has("tobin"):
		_spawn(TobinScript.new(), Vector2(data["tobin"][0] * TILE + TILE * 0.5, (data["tobin"][1] + 1) * TILE))
	for hint: Array in data.get("hints", []):
		var moment := MomentScript.new()
		moment.hint = hint[2]
		_place_moment(moment, hint)
	for i in data.get("thoughts", []).size():
		var moment := MomentScript.new()
		moment.thought = data["thoughts"][i][2]
		moment.flag = "thought:%s:%d" % [id, i]
		if not Game.flags.has(moment.flag):
			_place_moment(moment, data["thoughts"][i])
	for person: Array in data.get("captives", []):
		if not Game.flags.has("freed:" + person[0]):
			var captive := CaptiveScript.new()
			captive.who = person[0]
			_spawn(captive, Vector2(person[1] * TILE + TILE * 0.5, (person[2] + 1) * TILE))
	for person: Array in data.get("talkers", []):
		if person.size() > 3 and person[3] == "-raven":
			if Game.bosses.has("raven"):
				continue
		elif person.size() > 3 and not Game.flags.has(person[3]):
			continue  # not home yet
		var talker := TalkerScript.new()
		talker.who = person[0]
		_spawn(talker, Vector2(person[1] * TILE + TILE * 0.5, (person[2] + 1) * TILE))
	for i in data.get("home_lamps", []).size():
		var home_lamp := HomeLampScript.new()
		home_lamp.number = i
		_spawn(home_lamp, Vector2(data["home_lamps"][i] * TILE + TILE * 0.5, 22 * TILE))
	for note: Array in data.get("notes", []):
		var thing_to_see := NoteScript.new()
		thing_to_see.kind = note[0]
		thing_to_see.lines = note[3]
		_spawn(thing_to_see, Vector2(note[1] * TILE + TILE * 0.5, (note[2] + 1) * TILE))
	if is_safe() and data.has("archery"):
		var game := ArcheryScript.new()
		game.spots = data["archery"][2].map(func(s: Array) -> Vector2: return Vector2(s[0] * TILE + 8, s[1] * TILE + 8))
		_spawn(game, Vector2(data["archery"][0] * TILE + TILE * 0.5, (data["archery"][1] + 1) * TILE))
	if is_safe():
		for person: Array in data.get("people", []):
			var walker := TownspersonScript.new()
			walker.who = person[0]
			_spawn(walker, Vector2(person[1] * TILE, (person[2] + 1) * TILE))
	for prop: Array in data.get("props", []):
		_add_prop(prop[0], prop[1], prop[2], 1.0)
	if data.has("forge"):
		var lit := Game.flags.has("freed:smith")
		_add_prop("forge" if lit else "forge_cold", data["forge"][0], data["forge"][1], 1.0)
		if lit:
			var fire := Art.make_light(Color(1.0, 0.6, 0.28), 120.0, 1.1)
			fire.position = Vector2(data["forge"][0] * TILE - 8, data["forge"][1] * TILE - 16)
			add_child(fire)
	for s: Array in data.get("signs", []):
		var sign_node = SignScript.new()
		sign_node.text = s[2]
		sign_node.direction = s[3]
		sign_node.needs_boss = s[4] if s.size() > 4 else ""
		_spawn(sign_node, Vector2(s[0] * TILE + TILE * 0.5, (s[1] + 1) * TILE))
	if data.get("tutorial", false) and not Game.flags.has("tutorial_done"):
		lock_doors()
		add_child(TutorialScript.new())  # görevler bitince kapıyı açar
	_add_props()
	queue_redraw()


## A hint or a thought stands over the ground of its place.
func _place_moment(moment: Node2D, entry: Array) -> void:
	var x: int = entry[0]
	var y := 1
	while y < h - 1 and not is_solid(cell(x, y)):
		y += 1
	moment.width = entry[1] * TILE
	_spawn(moment, Vector2(x * TILE + TILE * 0.5, y * TILE))


## Mezarlık süsleri: düz zeminin üstüne ağaç, mezar taşı, çalı.
func _add_props() -> void:
	if not PROPS.has(style):
		return
	var next_x := 3
	for x in range(2, w - 8):
		if x < next_x:
			continue
		for y in range(3, h):
			if cell(x, y) != "#" or cell(x, y - 1) != ".":
				continue
			if data.get("underground", []).any(func(r: Array) -> bool: return Rect2i(r[0], r[1], r[2], r[3]).has_point(Vector2i(x, y))):
				continue  # nothing grows below the ground
			var roll := Art.hash01(x, y, 31)
			var prop: String = PROPS[style][int(roll * PROPS[style].size())]
			var wide := prop.begins_with("tree")
			var room_for_it := true
			for k in range(-1, 3 if wide else 2):
				if cell(x + k, y) != "#" or cell(x + k, y - 1) != ".":
					room_for_it = false
			if not room_for_it or Art.hash01(x, y, 32) < 0.35:
				continue
			_add_prop(prop, x, y, 0.72)
			next_x = x + (9 if wide else 4)
			break


## y: the floor row the prop stands on. light: darker props look further away.
func _add_prop(prop: String, x: int, y: int, light: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/props/%s.png" % prop)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.offset = Vector2(-int(sprite.texture.get_width() * 0.5), -sprite.texture.get_height())
	sprite.position = Vector2(x * TILE + 8, y * TILE + 3)
	sprite.z_index = -2
	sprite.modulate = Color(light, light * 0.95, minf(light * 1.1, 1.0))
	add_child(sprite)


func size_px() -> Vector2:
	return Vector2(w * TILE, h * TILE)


func cell(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= w or y >= h:
		return "#"
	return grid[y][x]


static func is_solid(c: String) -> bool:
	return c == "#" or c == "X" or c == "W" or c == "Z" or c == "5"


## Dikenlere düşünce dönülecek güvenli nokta bilinmiyorsa kullanılacak yer.
func safe_point() -> Vector2:
	if has_station:
		return station_point
	if start_point != Vector2.ZERO:
		return start_point
	var letters := doors.keys()
	letters.sort()  # "a" her zaman odanın ana girişi
	for letter: String in letters:
		var side: String = doors[letter]["side"]
		if side == "left" or side == "right":
			return door_spawn(letter)["pos"]
	return Vector2(w * TILE * 0.5, TILE * 3)


## Bir kapıdan girince oyuncunun duracağı yer ve kapının hangi kenarda olduğu.
func door_spawn(letter: String) -> Dictionary:
	if not doors.has(letter):
		return {"pos": start_point, "side": ""}
	var r: Rect2 = doors[letter]["rect"]
	var side: String = doors[letter]["side"]
	var pos := start_point
	match side:
		"left":
			pos = Vector2(r.end.x + TILE * 1.5, r.end.y - 11)
		"right":
			pos = Vector2(r.position.x - TILE * 1.5, r.end.y - 11)
		"up":
			pos = Vector2(r.get_center().x, r.end.y + TILE + 11)
		"down":
			pos = Vector2(r.get_center().x, r.position.y - 14)
	return {"pos": pos, "side": side}


# ------------------------------------------------------------------ Kurulum

## Harita metnini TileMap'e çevirir. Çarpışma da karoların kendisinden gelir (resources/tiles/*.tres).
func _build_tiles() -> void:
	var tiles: TileSet = load("res://resources/tiles/%s.tres" % STYLE_TILES.get(style, "castle"))
	_ground = _tile_layer("Ground", tiles, 0)
	_trim = _tile_layer("Trim", tiles, -1)
	_trim.collision_enabled = false
	_paint_tiles()


func _paint_tiles() -> void:
	_ground.clear()
	_trim.clear()
	for y in h:
		for x in w:
			var c := cell(x, y)
			if c == "#":
				var tile := _pick_tile(x, y)
				_ground.set_cell(Vector2i(x, y), 0, tile)
				if tile.y == ROW_TOP:  # zeminin arkada yükselen kenarı
					_trim.set_cell(Vector2i(x, y - 1), 0, Vector2i(tile.x, ROW_TRIM))
			elif c == "-":
				_ground.set_cell(Vector2i(x, y), 0, TILE_PLATFORM)
			elif c == "^":
				_ground.set_cell(Vector2i(x, y), 0, TILE_SPIKES + Vector2i(x % 2, 0))


func _tile_layer(layer_name: String, tiles: TileSet, z: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tiles
	layer.z_index = z
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(layer)
	return layer


## Komşulara bakıp uygun karoyu seçer (autotile). Karo düzeni: tools/build_assets.py
func _pick_tile(x: int, y: int) -> Vector2i:
	if open_sky() and y == 0:
		return TILE_INVISIBLE  # açık havada tavan görünmez ama katıdır
	var top_open := _is_open(x, y - 1)
	var left_open := _is_open(x - 1, y)
	var right_open := _is_open(x + 1, y)
	var pair := x % 2  # desenler iki karo genişliğinde
	var luck := Art.hash01(x / 2, y, 7)
	if top_open:
		if left_open:
			return Vector2i(6, ROW_TOP)
		if right_open:
			return Vector2i(7, ROW_TOP)
		return Vector2i((0 if luck < 0.6 else (2 if luck < 0.8 else 4)) + pair, ROW_TOP)
	if left_open or right_open:
		if _is_open(x, y - 2):
			return Vector2i(6 if left_open else 7, 4)
		return Vector2i((4 if left_open else 6) + y % 2, ROW_WALL)
	if _is_open(x, y + 1):
		return Vector2i(4 + pair + (2 if luck > 0.5 else 0), ROW_FILL)
	if _is_open(x, y - 2):
		return Vector2i(pair + (2 if luck > 0.6 else 0), ROW_WALL)
	if _solid_depth(x, y) <= 2 and luck < 0.45:
		return Vector2i(1 + (x + y) % 3, ROW_FILL)
	return Vector2i(0, ROW_FILL)


func _is_open(x: int, y: int) -> bool:
	return not is_solid(cell(x, y)) or (open_sky() and y == 0)


## A* ızgarası: her karo bir nokta, duvarlar kapalı.
func _build_path_grid() -> void:
	_path_grid.region = Rect2i(0, 0, w, h)
	_path_grid.cell_size = Vector2(TILE, TILE)
	_path_grid.offset = Vector2(TILE, TILE) * 0.5  # karonun ortası
	_path_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_path_grid.update()
	for y in h:
		for x in w:
			if is_solid(cell(x, y)):
				_path_grid.set_point_solid(Vector2i(x, y))


## İki nokta arasındaki en kısa yol (piksel noktaları). Yol yoksa boş döner.
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Vector2i(from / TILE).clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1))
	var b := Vector2i(to / TILE).clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1))
	return _path_grid.get_point_path(a, b)


func _add_rect(body: StaticBody2D, rect: Rect2, one_way: bool) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = rect.get_center()
	cs.one_way_collision = one_way
	body.add_child(cs)


func _scan_cells() -> void:
	var door_cells: Dictionary = {}  # harf -> Rect2
	for y in h:
		for x in w:
			var c := cell(x, y)
			var center := Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			if c in ["C", "F", "R", "A", "Y", "G", "L", "E"] and Game.visited.has(data.get("quiet_after", "-")):
				continue  # the monsters have left this place
			match c:
				"P":
					start_point = Vector2(center.x, (y + 1) * TILE - 11)
				"^":
					_add_spike(x, y)
				"C":
					_spawn(CrawlerScript.new(), center)
				"F":
					_spawn(FlyerScript.new(), center)
				"R":
					_spawn(SpitterScript.new(), center)
				"T":
					var chest = ChestScript.new()
					chest.key = "%s:%d,%d" % [id, x, y]
					chest.gold_inside = 15 if chapter == 1 else 30
					_spawn(chest, Vector2(center.x, (y + 1) * TILE - 6))
				"S":
					var station = StationScript.new()
					station.room_id = id
					_spawn(station, Vector2(center.x, (y + 1) * TILE))
					has_station = true
					station_point = Vector2(center.x - TILE * 2, (y + 1) * TILE - 11)
					Game.stations[id] = true  # odaya girince durak haritaya eklenir
				"M":
					_spawn(MerchantScript.new(), Vector2(center.x, (y + 1) * TILE))
					has_merchant = true
				"J":
					_spawn(DummyScript.new(), Vector2(center.x, (y + 1) * TILE))
				"K":
					if not Game.flags.has("key_piece:" + id):
						var piece = KeyScript.new()
						piece.chapter = chapter
						piece.room_id = id
						_spawn(piece, center)
				"G":
					_spawn(GuardScript.new(), center)
				"L":
					_spawn(LeaperScript.new(), center)
				"E":
					_spawn(IceEyeScript.new(), center)
				"I":
					_spawn(IcicleScript.new(), Vector2(center.x, y * TILE))
				"Q":
					_spawn(StoryItemScript.new(), Vector2(center.x, (y + 1) * TILE))
				"N":
					if not Game.bosses.has("raven"):
						_spawn(RavenScript.new(), center)
				"V":
					if not Game.bosses.has("morvath"):
						_spawn(GodKingScript.new() if RoomDB.WORLD.has(id) else MorvathScene.instantiate(), center)
				"H":
					_spawn(CageScript.new(), center)
				"1":
					_spawn_mini_boss("bram", BramScript, center)
				"2":
					if not RoomDB.WORLD.has(id) or Game.bosses.has("raven"):
						_spawn(EmberScript.new(), Vector2(center.x, (y + 1) * TILE))
				"*":
					_spawn(MoteScript.new(), center)
				"&":
					_spawn(BrazierScript.new(), Vector2(center.x, (y + 1) * TILE))
				"%":
					var lamp := LampScript.new()
					lamp.street = style == "town"
					_spawn(lamp, Vector2(center.x, (y + 1) * TILE))
				"A":
					if not is_safe():
						_spawn(GhoulScript.new(), center)
				"Y":
					if not is_safe():
						_spawn(CultistScript.new(), center)
				"=", "|":
					var platform := MovingScript.new()
					platform.travel = Vector2(80, 0) if c == "=" else Vector2(0, -144)
					platform.time = 1.9 if c == "=" else 2.8
					platform.texture = _tile_picture()
					_spawn(platform, Vector2(center.x, y * TILE))
				"~":
					var weak := CrumblingScript.new()
					weak.texture = _tile_picture()
					_spawn(weak, Vector2(center.x, y * TILE))
				"3":
					_spawn_mini_boss("beacon", BeaconScript, center)
				"O":
					var key := "shard:%s:%d,%d" % [id, x, y]
					if not Game.flags.has(key):
						var shard := ShardScript.new()
						shard.key = key
						_spawn(shard, center)
				"D":
					_spawn(BellScript.new(), center)
				"4":
					_spawn(ChandelierScript.new(), center)
				"U":
					_spawn(LeverScript.new(), Vector2(center.x, (y + 1) * TILE))
				"B":
					if not Game.bosses.has("warden"):
						_spawn(WardenScript.new(), center)
				_:
					if c >= "a" and c <= "z":
						var r := Rect2(x * TILE, y * TILE, TILE, TILE)
						door_cells[c] = door_cells[c].merge(r) if door_cells.has(c) else r
	for letter: String in door_cells:
		_add_door(letter, door_cells[letter])
	_build_seal()


func _spawn_mini_boss(boss_id: String, script: GDScript, pos: Vector2) -> void:
	if not Game.bosses.has(boss_id):
		_spawn(script.new(), pos)


# ------------------------------------------------------------------ Secrets, shortcuts and story doors

## Cracked wall ('W') and shortcut gate ('Z'). At most one of each per room.
func _build_secrets() -> void:
	var wall_cells: Array[Vector2i] = []
	var gate := Rect2()
	var thorn_area := Rect2()
	for y in h:
		for x in w:
			if cell(x, y) == "W":
				wall_cells.append(Vector2i(x, y))
			elif cell(x, y) == "Z":
				var r := Rect2(x * TILE, y * TILE, TILE, TILE)
				gate = gate.merge(r) if gate.has_area() else r
			elif cell(x, y) == "5":
				var r := Rect2(x * TILE, y * TILE, TILE, TILE)
				thorn_area = thorn_area.merge(r) if thorn_area.has_area() else r
	if not wall_cells.is_empty():
		var wall := CrackedWallScript.new()
		wall.cells = wall_cells
		wall.boards = data.get("boards", false)
		wall.crystal = style == "mine"
		wall.texture = (_ground.tile_set.get_source(0) as TileSetAtlasSource).texture
		add_child(wall)
		_cover_secret(wall_cells)
	if thorn_area.has_area():
		var thorns := ThornsScript.new()
		thorns.rect = thorn_area
		thorns.ice = style == "crystal"
		add_child(thorns)
	if gate.has_area():
		_gate = GateScript.new()
		_gate.rect = gate
		add_child(_gate)


## Hides the space behind the cracked wall until the wall is broken.
func _cover_secret(wall_cells: Array[Vector2i]) -> void:
	const LARGEST := 260  # the open room is bigger than this, the secret is smaller
	for start in wall_cells:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var found := {}
			var queue: Array[Vector2i] = [start + side]
			while not queue.is_empty() and found.size() <= LARGEST:
				var c: Vector2i = queue.pop_back()
				if found.has(c) or is_solid(cell(c.x, c.y)):
					continue
				found[c] = true
				for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					queue.append(c + step)
			if found.is_empty() or found.size() > LARGEST:
				continue
			_cover = _tile_layer("SecretCover", _ground.tile_set, 6)
			_cover.collision_enabled = false
			for c: Vector2i in found:
				_cover.set_cell(c, 0, Vector2i(1 + (c.x + c.y) % 3 if Art.hash01(c.x, c.y, 8) < 0.3 else 0, ROW_FILL))
				_cover.set_cell(c + Vector2i.DOWN, 0, Vector2i(0, ROW_FILL))
			return


func _tile_picture() -> Texture2D:
	return (_ground.tile_set.get_source(0) as TileSetAtlasSource).texture


func break_wall() -> void:
	Game.flags["wall:" + id] = true
	if _cover:
		create_tween().tween_property(_cover, "modulate:a", 0.0, 0.6)
	_clear_cells("W")


## The Raven is dead: Ember has torn herself loose and waits.
func ember_comes() -> void:
	for y in h:
		for x in w:
			if cell(x, y) == "2":
				_spawn(EmberScript.new(), Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE))


func clear_thorns() -> void:
	Game.flags["thorns:" + id] = true
	_clear_cells("5")


func open_gate(text := "") -> void:
	if text == "":
		text = data.get("gate_text", "The old gate opens. A shorter way home.")
	Game.flags["gate:" + id] = true
	if _gate:
		_gate.open()
		_gate = null
	_clear_cells("Z")
	get_tree().call_group("hud", "show_toast", text, 2.5)


func _clear_cells(letter: String) -> void:
	for i in grid.size():
		grid[i] = grid[i].replace(letter, ".")
	_build_path_grid()
	_paint_tiles()
	queue_redraw()


## A door stays shut while the room behind it needs a story flag ("needs" in rooms.gd).
func _shut_story_doors() -> void:
	for letter: String in data["doors"]:
		var needs: String = RoomDB.ROOMS[data["doors"][letter][0]].get("needs", "")
		if needs != "" and not Game.flags.has(needs) and doors.has(letter):
			_shut_doors[letter] = _make_barrier(letter)


## Called after a conversation: the flag may have been set while the player is in this room.
func refresh_doors() -> void:
	for letter: String in _shut_doors.keys():
		if Game.flags.has(RoomDB.ROOMS[data["doors"][letter][0]].get("needs", "")):
			_shut_doors[letter].queue_free()
			_shut_doors.erase(letter)


func _spawn(node: Node2D, pos: Vector2) -> void:
	node.position = pos
	add_child(node)


func _add_spike(x: int, y: int) -> void:
	var area := Area2D.new()
	area.collision_layer = LAYER_HAZARD
	area.collision_mask = LAYER_PLAYER
	area.add_to_group("hazard")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE - 4, TILE * 0.5)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.75)
	area.add_child(cs)
	add_child(area)  # hasarı oyuncu verir: player.gd her karede "hazard" grubuna bakar


func _add_door(letter: String, r: Rect2) -> void:
	var side := "left"
	if r.position.x <= 0.0:
		side = "left"
	elif r.end.x >= w * TILE:
		side = "right"
	elif r.position.y <= 0.0:
		side = "up"
	elif r.end.y >= h * TILE:
		side = "down"
	doors[letter] = {"rect": r, "side": side}

	var area := Area2D.new()
	area.name = "Door_" + letter
	area.collision_layer = 0
	area.collision_mask = LAYER_PLAYER
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = r.get_center()
	area.add_child(cs)
	add_child(area)
	_door_areas[letter] = area


## Kapıya her karede bakılır (sadece ilk değişte değil): geçiş o an yapılamıyorsa bir sonraki karede yapılır,
## oyuncu kapının içinden haritanın dışına çıkamaz.
func _physics_process(_delta: float) -> void:
	for letter: String in _door_areas:
		var area: Area2D = _door_areas[letter]
		for body in area.get_overlapping_bodies():
			if body is Player:
				door_entered.emit(letter)
				return


# ------------------------------------------------------------------ Atmosfer: arka plan, ışık, parçacık

const BackdropScript := preload("res://scripts/art/backdrop_layer.gd")

## Tarza göre genel ortam ışığı (CanvasModulate) ve parçacık rengi.
const STYLE_AMBIENT := {
	"outdoor": Color(0.86, 0.86, 0.96),
	"forest": Color(1.0, 0.9, 0.84),
	"hall": Color(0.82, 0.8, 0.88),
	"dungeon": Color(0.86, 0.8, 0.84),
	"mine": Color(0.84, 0.88, 1.0),
	"cave": Color(0.74, 0.76, 0.86),
	"crystal": Color(0.74, 0.8, 0.92),
	"storm": Color(0.95, 0.78, 0.86),
	"town": Color(0.95, 0.88, 0.9),
	"church": Color(0.9, 0.88, 0.96),
}
const STYLE_MOTES := {
	"outdoor": Color(0.85, 0.88, 1.0),
	"forest": Color(1.0, 0.82, 0.5),
	"hall": Color(1.0, 0.85, 0.55),
	"dungeon": Color(0.9, 0.8, 0.7),
	"mine": Color(0.6, 0.88, 1.0),
	"cave": Color(0.5, 1.0, 0.95),
	"crystal": Color(0.8, 0.95, 1.0),
	"storm": Color(1.0, 0.45, 0.4),
	"town": Color(1.0, 0.75, 0.5),
	"church": Color(1.0, 0.8, 0.6),
}

var style := "hall"
var _backdrops: Array[Node2D] = []
var _ambient: CanvasModulate
var _lantern_spots: Array[Vector2] = []
var _glow_spots: Array[Vector2] = []


func _build_atmosphere() -> void:
	style = data.get("style", "hall")
	var seed_value := Art.string_seed(id)
	var depths := [0.0, 0.2, 0.5]
	for i in 3:
		var layer: Node2D = BackdropScript.new()
		layer.layer = i
		layer.depth = depths[i]
		layer.style = style
		layer.theme = _theme
		layer.room_size = size_px()
		layer.seed_value = seed_value
		if data.has("hall"):
			layer.moon_at = Vector2(384, 100)  # behind the round window over the throne
			if i == 0:
				layer.depth = 1.0
		add_child(layer)
		_backdrops.append(layer)

	if data.has("hall"):  # one painted picture for the whole room, the sky is seen through its window
		var hall := Sprite2D.new()
		hall.texture = load("res://assets/backgrounds/%s.png" % data["hall"])
		hall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hall.centered = false
		hall.z_index = -6
		add_child(hall)
	var ambient := CanvasModulate.new()
	ambient.color = data.get("ambient", STYLE_AMBIENT.get(style, Color(0.6, 0.6, 0.7)))
	if style in ["town", "forest"] and Game.visited.has("graveyard"):
		ambient.color *= Color(0.55, 0.52, 0.8)  # the sun is down when he comes back
	add_child(ambient)
	_ambient = ambient
	if style == "storm" and Game.bosses.has("morvath"):
		_set_dawn(1.0)  # Morvath yenildiyse hava hep açık

	_find_decor_spots()
	for p in _lantern_spots:
		var l := Art.make_light(Color(1.0, 0.75, 0.45), 120.0, 0.9)
		l.position = p
		add_child(l)
	for p in _glow_spots:
		var l := Art.make_light(Color(0.4, 1.0, 0.9), 60.0, 0.7)
		l.position = p
		add_child(l)
	var seal := _seal_center()
	if seal != Vector2.ZERO:
		var l := Art.make_light(Color(1.0, 0.8, 0.55), 110.0, 0.9)
		l.position = seal
		add_child(l)

	add_child(_motes())


## The town is safe once its street lamps burn.
func is_safe() -> bool:
	return style == "town" and (Game.flags.has("freed:fiddler") if RoomDB.WORLD.has(id) else Game.flags.has("lamps:town_street"))


func open_sky() -> bool:
	return style == "outdoor" or style == "forest" or style == "storm" or style == "town"


## Morvath yenilince fırtına diner, gün doğar (3 saniye sürer).
func make_dawn() -> Tween:
	var t := create_tween()
	t.tween_method(_set_dawn, 0.0, 1.0, 3.0)
	return t


func _set_dawn(value: float) -> void:
	for layer in _backdrops:
		layer.set("dawn", value)
	_ambient.color = STYLE_AMBIENT["storm"].lerp(Color(0.8, 0.74, 0.7), value)


## Fener (salon / açık hava) ve parlayan mantar (mağara) yerlerini seçer.
## Is there something else in the way: a cage, a wagon, a person, a chest?
func _taken(x: int, y: int) -> bool:
	for dy in range(-3, 1):
		for dx in range(-3, 4):
			if cell(x + dx, y + dy) in ["S", "T", "2", "M", "U", "Z", "W", "^"]:
				return true
	var things: Array = data.get("captives", []) + data.get("talkers", []) + data.get("notes", []) + ([["", data["tobin"][0], data["tobin"][1]]] if data.has("tobin") else [])
	for s: Array in data.get("signs", []):
		things.append(["", s[0], s[1]])
	return things.any(func(t: Array) -> bool: return absi(t[1] - x) < 4 and absi(t[2] - y) < 4)


## The mine: wooden walkways that can be seen, and red spikes. Blue crystal is only people, red is danger.
func _draw_mine_wood() -> void:
	var wood := Node2D.new()
	wood.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var plank: Texture2D = load("res://assets/props/mine_plank.png")
	var spikes: Texture2D = load("res://assets/props/mine_spikes.png")
	wood.draw.connect(func() -> void:
		for y in h:
			for x in w:
				if cell(x, y) == "-":
					wood.draw_texture(plank, Vector2(x * TILE, y * TILE - 1))
				elif cell(x, y) == "^":
					wood.draw_texture(spikes, Vector2(x * TILE, y * TILE - 3)))
	add_child(wood)


func _find_decor_spots() -> void:
	var last_x := -100
	for x in range(2, w - 2):
		if style in ["cave", "crystal", "mine"]:
			for y in range(2, h - 1):
				if is_solid(cell(x, y)) and cell(x, y - 1) == "." and Art.hash01(x, y, 3) < 0.07 and not _taken(x, y - 1) \
						and x - last_x > 4 and _glow_spots.size() < 8:
					_glow_spots.append(Vector2(x * TILE + TILE * 0.5, y * TILE - 4))
					last_x = x
		else:
			if x - last_x < 9 or _lantern_spots.size() >= 6:
				continue
			for y in range(1, h - 4):
				var ceiling := is_solid(cell(x, y)) and not (open_sky() and y == 0)
				if ceiling and cell(x, y + 1) == "." and cell(x, y + 2) == "." and cell(x, y + 3) == "." \
						and Art.hash01(x, y, 5) < 0.35:
					var hang := 14.0 + Art.hash01(x, y, 6) * 22.0
					_lantern_spots.append(Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE + hang))
					last_x = x
					break


func _seal_center() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for y in h:
		for x in w:
			if cell(x, y) == "X":
				sum += Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
				n += 1
	return sum / n if n > 0 else Vector2.ZERO


## Havada süzülen toz / kül / spor parçacıkları.
func _motes() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var size := size_px()
	p.position = size * 0.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = size * 0.5
	p.amount = clampi(int(size.x * size.y / 4500.0), 25, 90)
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector2(1, -0.4)
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector2(0, -1.5)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.8
	var c: Color = STYLE_MOTES.get(style, Color.WHITE)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(c, 0.0))
	ramp.set_color(1, Color(c, 0.0))
	ramp.add_point(0.3, Color(c, 0.55))
	ramp.add_point(0.7, Color(c, 0.4))
	p.color_ramp = ramp
	p.z_index = 2
	return p


# ------------------------------------------------------------------ Çizim

func _draw() -> void:
	_draw_outside()
	var edge := _theme.lightened(0.28)
	for letter: String in doors:
		var r: Rect2 = doors[letter]["rect"]
		for k in 4:
			draw_rect(r.grow(-k * 2.0), Color(edge, 0.04))
	for p in _lantern_spots:
		_draw_lantern(p)
	for p in _glow_spots:
		if style == "crystal":
			_draw_crystals(p)
		else:
			_draw_glow_mushroom(p)


## Oda ekrandan küçükse dışarıda kalan yer duvar rengiyle dolar.
func _draw_outside() -> void:
	if open_sky():
		return
	var tiles := _ground.tile_set.get_source(0) as TileSetAtlasSource
	var wall := tiles.texture.get_image().get_pixel(8, ROW_FILL * TILE + 8)
	var s := size_px()
	const FAR := 400.0
	draw_rect(Rect2(-FAR, -FAR, FAR, s.y + FAR * 2.0), wall)
	draw_rect(Rect2(s.x, -FAR, FAR, s.y + FAR * 2.0), wall)
	draw_rect(Rect2(0, -FAR, s.x, FAR), wall)
	draw_rect(Rect2(0, s.y, s.x, FAR), wall)


## Yüzeye uzaklık (0 = yüzey, 3 = derin). Kenarlar aydınlık, içi koyu görünsün diye.
func _solid_depth(x: int, y: int) -> int:
	for d in range(1, 4):
		for dx in range(-d, d + 1):
			var dy := d - absi(dx)
			if not is_solid(cell(x + dx, y + dy)) or not is_solid(cell(x + dx, y - dy)):
				return d - 1
	return 3


func _draw_lantern(p: Vector2) -> void:
	p = p.round()
	# Zincir: fenerden yukarı, tavana değene kadar
	var y := p.y - 8.0
	while y > 0.0 and not is_solid(cell(int(p.x / TILE), int((y - 1.0) / TILE))):
		draw_rect(Rect2(p.x - 1, y - 2, 2, 2), Color(0.24, 0.21, 0.23))
		draw_rect(Rect2(p.x, y - 4, 1, 2), Color(0.12, 0.1, 0.13))
		y -= 4.0
	Art.glow(self, p, 34.0, Color(1.0, 0.72, 0.36, 0.45))
	draw_texture(LANTERN, p - Vector2(6, 6))


func _draw_glow_mushroom(p: Vector2) -> void:
	var stem := Color(0.75, 0.85, 0.85)
	var cap := Color(0.3, 0.85, 0.85)
	for k in 3:
		var off := Vector2((k - 1) * 4.5, 0)
		var hgt := 4.0 + k % 2 * 3.0
		draw_line(p + off + Vector2(0, 4), p + off + Vector2(0, 4 - hgt), stem, 1.2)
		draw_colored_polygon(Art.ellipse(p + off + Vector2(0, 4 - hgt), Vector2(3, 2.2), 10, PI, TAU), cap)
	Art.glow(self, p, 22.0, Color(0.4, 1.0, 0.9, 0.4))


func _draw_crystals(p: Vector2) -> void:
	Art.glow(self, p, 26.0, Color(0.5, 0.85, 1.0, 0.4))
	for k in 4:
		var x := (k - 1.5) * 4.0
		var tall := 8.0 + Art.hash01(int(p.x), k, 4) * 12.0
		var tip := p + Vector2(x * 1.5, 4.0 - tall)
		draw_colored_polygon(PackedVector2Array([p + Vector2(x - 2.4, 4), tip, p + Vector2(x + 2.4, 4)]), Color(0.36, 0.62, 0.88))
		draw_colored_polygon(PackedVector2Array([p + Vector2(x - 1.6, 4), tip, p + Vector2(x, 4)]), Color(0.78, 0.94, 1.0))


# ------------------------------------------------------------------ Mühürlü kapı ve boss kapıları

var _seal_body: StaticBody2D
var _seal_light: PointLight2D
var _seal_door: Node2D
var _barriers: Array[Node] = []


## 'X' hücrelerini ayrı bir duvar olarak kurar; yanına gelince bütün anahtarlar varsa kilit açılır.
func _build_seal() -> void:
	var bounds := Rect2()
	var found := false
	_seal_body = StaticBody2D.new()
	_seal_body.name = "Seal"
	for y in h:
		for x in w:
			if cell(x, y) == "X":
				var r := Rect2(x * TILE, y * TILE, TILE, TILE)
				_add_rect(_seal_body, r, false)
				bounds = r if not found else bounds.merge(r)
				found = true
	if not found:
		_seal_body.free()
		_seal_body = null
		return
	add_child(_seal_body)
	_seal_door = LockedDoorScript.new()
	_seal_door.rect = bounds
	_seal_door.tint = key_info["color"]
	add_child(_seal_door)
	for child in get_children():
		if child is PointLight2D and child.position.distance_to(bounds.get_center()) < 2.0:
			_seal_light = child

	var trigger := Area2D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = LAYER_PLAYER
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = bounds.size + Vector2(48, 0)
	cs.shape = shape
	cs.position = bounds.get_center() - Vector2(24, 0)
	trigger.add_child(cs)
	add_child(trigger)
	trigger.body_entered.connect(func(body: Node2D) -> void:
		if not body is Player or _seal_body == null:
			return
		if Game.flags.has(key_info["flag"]):
			open_seal()
		else:
			get_tree().call_group("hud", "show_toast", "The lock is cold. %d pieces of its key are still missing." % [
					key_info["rooms"].size() - Game.key_pieces(chapter)], 3.5)
	)


func open_seal() -> void:
	if _seal_body == null:
		return
	Game.flags[key_info["seal"]] = true
	get_tree().call_group("hud", "clear_toast")
	var body := _seal_body
	_seal_body = null
	var player := get_tree().get_first_node_in_group("player") as Player
	var from: Vector2 = player.global_position if player else _seal_door.rect.position
	if player:
		player.input_enabled = false  # kısa animasyon boyunca bekle
	await _seal_door.open(from + Vector2(0, -8)).finished
	if player:
		player.input_enabled = true
	body.queue_free()
	for i in grid.size():
		grid[i] = grid[i].replace("X", ".")
	_build_path_grid()
	queue_redraw()
	if _seal_light:
		create_tween().tween_property(_seal_light, "energy", 0.0, 0.8)


## Boss dövüşü başlayınca girişleri kapatır.
func lock_doors() -> void:
	for letter: String in doors:
		_barriers.append(_make_barrier(letter))


## Glowing bars in front of one door.
func _make_barrier(letter: String) -> StaticBody2D:
	var r: Rect2 = doors[letter]["rect"]
	var side: String = doors[letter]["side"]
	var inward := {"left": Vector2(TILE, 0), "right": Vector2(-TILE, 0), "up": Vector2(0, TILE), "down": Vector2(0, -TILE)}
	var br := Rect2(r.position + inward.get(side, Vector2.ZERO), r.size)
	var body := StaticBody2D.new()
	_add_rect(body, br, false)
	var bars := Node2D.new()
	bars.draw.connect(func() -> void:
		bars.draw_rect(br, Color(0.25, 0.08, 0.35, 0.55))
		var n := int(br.size.x / 5.0) if br.size.x > br.size.y else int(br.size.y / 5.0)
		for k in n:
			if br.size.y >= br.size.x:
				bars.draw_line(Vector2(br.position.x + 2, br.position.y + k * 5.0 + 2), Vector2(br.end.x - 2, br.position.y + k * 5.0 + 2), Color(0.8, 0.45, 1.0), 1.2)
			else:
				bars.draw_line(Vector2(br.position.x + k * 5.0 + 2, br.position.y + 2), Vector2(br.position.x + k * 5.0 + 2, br.end.y - 2), Color(0.8, 0.45, 1.0), 1.2)
	)
	body.add_child(bars)
	var l := Art.make_light(Color(0.7, 0.35, 1.0), 50.0, 0.9)
	l.position = br.get_center()
	body.add_child(l)
	add_child(body)
	return body


func unlock_doors() -> void:
	for b in _barriers:
		if is_instance_valid(b):
			b.queue_free()
	_barriers.clear()
