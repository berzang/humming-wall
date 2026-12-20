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
		grid.append(r.replace("X", ".") if seal_open else r)
	h = grid.size()


func _ready() -> void:
	add_to_group("room")
	_build_atmosphere()
	_build_tiles()
	_build_path_grid()
	_scan_cells()
	for s: Array in data.get("signs", []):
		var sign_node = SignScript.new()
		sign_node.text = s[2]
		sign_node.direction = s[3]
		sign_node.needs_boss = s[4] if s.size() > 4 else ""
		_spawn(sign_node, Vector2(s[0] * TILE + TILE * 0.5, (s[1] + 1) * TILE))
	if data.get("tutorial", false) and not Game.flags.has("tutorial_done"):
		lock_doors()
		add_child(TutorialScript.new())  # görevler bitince kapıyı açar
	queue_redraw()


func size_px() -> Vector2:
	return Vector2(w * TILE, h * TILE)


func cell(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= w or y >= h:
		return "#"
	return grid[y][x]


static func is_solid(c: String) -> bool:
	return c == "#" or c == "X"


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

func _build_tiles() -> void:
	var solids := StaticBody2D.new()
	solids.name = "Solids"
	add_child(solids)
	for y in h:
		var x := 0
		while x < w:
			var c := cell(x, y)
			if c == "#" or c == "-":
				var start := x
				var one_way := c == "-"
				while x < w and (cell(x, y) == "-" if one_way else cell(x, y) == "#"):
					x += 1
				var run := x - start
				var height := 4 if one_way else TILE
				_add_rect(solids, Rect2(start * TILE, y * TILE, run * TILE, height), one_way)
			else:
				x += 1


## A* ızgarası: her karo bir nokta, duvarlar kapalı.
func _build_path_grid() -> void:
	_path_grid.region = Rect2i(0, 0, w, h)
	_path_grid.cell_size = Vector2(TILE, TILE)
	_path_grid.offset = Vector2(TILE, TILE) * 0.5  # karonun ortası
	_path_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_path_grid.update()
	for y in h:
		for x in w:
			if cell(x, y) == "#" or cell(x, y) == "X":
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
						_spawn(MorvathScene.instantiate(), center)
				"H":
					_spawn(CageScript.new(), center)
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
	"outdoor": Color(0.74, 0.77, 0.92),
	"hall": Color(0.6, 0.58, 0.68),
	"cave": Color(0.52, 0.54, 0.68),
	"crystal": Color(0.56, 0.62, 0.8),
	"storm": Color(0.72, 0.56, 0.66),
}
const STYLE_MOTES := {
	"outdoor": Color(0.85, 0.88, 1.0),
	"hall": Color(1.0, 0.85, 0.55),
	"cave": Color(0.5, 1.0, 0.95),
	"crystal": Color(0.8, 0.95, 1.0),
	"storm": Color(1.0, 0.45, 0.4),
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
		add_child(layer)
		_backdrops.append(layer)

	var ambient := CanvasModulate.new()
	ambient.color = STYLE_AMBIENT.get(style, Color(0.6, 0.6, 0.7))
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


func open_sky() -> bool:
	return style == "outdoor" or style == "storm"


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
func _find_decor_spots() -> void:
	var last_x := -100
	for x in range(2, w - 2):
		if style == "cave" or style == "crystal":
			for y in range(2, h - 1):
				if is_solid(cell(x, y)) and cell(x, y - 1) == "." and Art.hash01(x, y, 3) < 0.07 \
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
	var rock := _theme.darkened(0.6)
	var rock_deep := _theme.darkened(0.88)
	var edge := _theme.lightened(0.28)
	var moss: Color = {"outdoor": Color(0.36, 0.46, 0.33), "cave": Color(0.26, 0.5, 0.52), "crystal": Color(0.62, 0.85, 0.98)}.get(style, Color(0.55, 0.5, 0.42))

	for y in h:
		for x in w:
			var c := cell(x, y)
			if is_solid(c):
				if open_sky() and y == 0:
					continue  # açık havada tavan yerine gökyüzü
				_draw_solid(x, y, c, rock, rock_deep, edge, moss)
	for y in h:
		for x in w:
			var c := cell(x, y)
			var r := Rect2(x * TILE, y * TILE, TILE, TILE)
			if c == "-":
				_draw_plank(x, y, r)
			elif c == "^":
				_draw_thorns(x, y, r)
			elif c >= "a" and c <= "z":
				for k in 4:
					draw_rect(r.grow(-k * 2.0), Color(edge, 0.03))
	for p in _lantern_spots:
		_draw_lantern(p)
	for p in _glow_spots:
		if style == "crystal":
			_draw_crystals(p)
		else:
			_draw_glow_mushroom(p)


## Yüzeye uzaklık (0 = yüzey, 3 = derin). Kenarlar aydınlık, içi koyu görünsün diye.
func _solid_depth(x: int, y: int) -> int:
	for d in range(1, 4):
		for dx in range(-d, d + 1):
			var dy := d - absi(dx)
			if not is_solid(cell(x + dx, y + dy)) or not is_solid(cell(x + dx, y - dy)):
				return d - 1
	return 3


func _draw_solid(x: int, y: int, c: String, rock: Color, rock_deep: Color, edge: Color, moss: Color) -> void:
	var r := Rect2(x * TILE, y * TILE, TILE, TILE)
	var p := r.position
	if c == "X":
		return  # ahşap kapıyı locked_door.gd çizer

	var depth := _solid_depth(x, y)
	var col := rock.lerp(rock_deep, depth / 3.0)
	draw_rect(r, col)

	# Doku: salonda taş tuğla, diğerlerinde çakıl
	if depth <= 1:
		var line := Color(col.darkened(0.45), 0.8)
		if style == "hall":
			var off := 0.0 if y % 2 == 0 else 8.0
			draw_line(p + Vector2(0, 8), p + Vector2(TILE, 8), line, 1.0)
			draw_line(p + Vector2(off, 0), p + Vector2(off, 8), line, 1.0)
			draw_line(p + Vector2(fmod(off + 8.0, 16.0), 8), p + Vector2(fmod(off + 8.0, 16.0), 16), line, 1.0)
		else:
			for k in 2:
				var hv := Art.hash01(x, y, k)
				if hv < 0.55:
					var pc := p + Vector2(3 + Art.hash01(x, y, k + 7) * 10, 3 + Art.hash01(x, y, k + 13) * 10)
					draw_circle(pc, 1.4 + hv * 2.2, col.lightened(0.07))

	var top_open := not is_solid(cell(x, y - 1)) or (open_sky() and y - 1 == 0)
	var bottom_open := not is_solid(cell(x, y + 1))
	var left_open := not is_solid(cell(x - 1, y))
	var right_open := not is_solid(cell(x + 1, y))

	if left_open:
		draw_rect(Rect2(p, Vector2(1.5, TILE)), Color(edge.darkened(0.25), 0.8))
	if right_open:
		draw_rect(Rect2(p + Vector2(TILE - 1.5, 0), Vector2(1.5, TILE)), Color(edge.darkened(0.4), 0.8))
	if bottom_open:
		draw_rect(Rect2(p + Vector2(0, TILE - 2), Vector2(TILE, 2)), rock_deep.darkened(0.3))
		if style != "hall" and Art.hash01(x, y, 9) < 0.4:  # sarkıt / sarkan yosun
			var sx := p.x + 3 + Art.hash01(x, y, 10) * 10
			var sl := 4.0 + Art.hash01(x, y, 11) * 7.0
			draw_colored_polygon(PackedVector2Array([Vector2(sx - 2.5, p.y + TILE), Vector2(sx + 2.5, p.y + TILE),
					Vector2(sx, p.y + TILE + sl)]), col)
	if top_open:
		draw_rect(Rect2(p, Vector2(TILE, 3)), edge)
		draw_rect(Rect2(p + Vector2(0, 3), Vector2(TILE, 1.5)), edge.darkened(0.45))
		draw_line(p + Vector2(0, 0.5), p + Vector2(TILE, 0.5), edge.lightened(0.35), 1.0)
		if left_open:
			draw_circle(p + Vector2(0.5, 1.5), 1.6, edge)
		if right_open:
			draw_circle(p + Vector2(TILE - 0.5, 1.5), 1.6, edge)
		if style == "hall":
			if Art.hash01(x, y, 21) < 0.15:  # moloz
				draw_circle(p + Vector2(4 + Art.hash01(x, y, 22) * 8, -1.2), 1.6, edge.darkened(0.2))
		else:
			for k in 4:  # çimen / yosun telleri
				var gx := p.x + 1.5 + k * 3.8 + Art.hash01(x, y, k) * 1.5
				var gh := 2.0 + Art.hash01(x, y, k + 20) * 5.0
				var bend := (Art.hash01(x, y, k + 40) - 0.5) * 3.0
				draw_line(Vector2(gx, p.y + 1), Vector2(gx + bend, p.y + 1 - gh), moss, 1.0)


func _draw_plank(x: int, y: int, r: Rect2) -> void:
	var wood := Color(0.38, 0.26, 0.16)
	var p := r.position
	draw_rect(Rect2(p, Vector2(TILE, 4)), wood)
	draw_line(p + Vector2(0, 0.5), p + Vector2(TILE, 0.5), wood.lightened(0.3), 1.0)
	draw_line(p + Vector2(0, 4), p + Vector2(TILE, 4), wood.darkened(0.55), 1.0)
	if x % 2 == 0:
		draw_line(p, p + Vector2(0, 4), wood.darkened(0.45), 1.0)
	draw_circle(p + Vector2(8, 2), 0.6, Color(0.7, 0.7, 0.72))
	if cell(x - 1, y) != "-":
		draw_colored_polygon(PackedVector2Array([p + Vector2(1, 4), p + Vector2(6, 4), p + Vector2(1, 11)]), wood.darkened(0.35))
	if cell(x + 1, y) != "-":
		draw_colored_polygon(PackedVector2Array([p + Vector2(15, 4), p + Vector2(10, 4), p + Vector2(15, 11)]), wood.darkened(0.35))


func _draw_thorns(x: int, y: int, r: Rect2) -> void:
	var base := r.position.y + TILE
	draw_rect(Rect2(r.position + Vector2(0, TILE - 4), Vector2(TILE, 4)), Color(0.55, 0.08, 0.14, 0.22))
	for k in 3:
		var cx := r.position.x + 2.5 + k * 5.5
		var ht := 7.0 + Art.hash01(x, y, k) * 6.0
		var lean := (Art.hash01(x, y, k + 5) - 0.5) * 3.0
		var tip := Vector2(cx + lean, base - ht)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 2.6, base), tip, Vector2(cx + 2.6, base)]), Color(0.17, 0.05, 0.08))
		draw_line(tip, tip.lerp(Vector2(cx, base), 0.35), Color(0.95, 0.32, 0.38), 1.0)


func _draw_lantern(p: Vector2) -> void:
	# Zincir: fenerden yukarı, tavana değene kadar
	var y := p.y - 10.0
	while y > 0.0 and not is_solid(cell(int(p.x / TILE), int((y - 1.0) / TILE))):
		draw_arc(Vector2(p.x, y - 2.0), 1.6, 0, TAU, 6, Color(0.25, 0.24, 0.28), 1.0)
		y -= 4.0
	var iron := Color(0.18, 0.17, 0.2)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -6), p + Vector2(4, -6), p + Vector2(5, 4), p + Vector2(-5, 4)]), iron)
	draw_rect(Rect2(p + Vector2(-3, -4), Vector2(6, 7)), Color(1.0, 0.78, 0.4))
	draw_rect(Rect2(p + Vector2(-0.5, -4), Vector2(1, 7)), iron)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -6), p + Vector2(5, -6), p + Vector2(0, -10)]), iron)
	Art.glow(self, p, 30.0, Color(1.0, 0.75, 0.4, 0.4))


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
			get_tree().call_group("hud", "show_toast", "Kapıyı açmak için %d anahtar daha bulman gerekiyor." % [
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
		_barriers.append(body)


func unlock_doors() -> void:
	for b in _barriers:
		if is_instance_valid(b):
			b.queue_free()
	_barriers.clear()
