extends Node2D
## Parallax arka plan katmanı: kameradan daha yavaş kayarak derinlik hissi verir.
## layer 0: gökyüzü / uzak ışık (ekrana sabit)
## layer 1: uzak siluetler (kale kuleleri, gotik kemerler, mağara sütunları)
## layer 2: yakın siluetler ve sis (ağaçlar, sütunlar, zincirler, sancaklar, kökler)

const SCREEN := Vector2(640, 360)

var depth := 0.0          ## 0 = ekrana sabit, 1 = dünya ile aynı hızda
var layer := 0
var style := "hall"       ## outdoor / hall / cave / crystal
var theme := Color(0.2, 0.2, 0.3)
var room_size := Vector2(800, 384)
var seed_value := 0
var moon_at := Vector2(120, -70)   ## Only "storm"
var dawn := 0.0:          ## Sadece "storm": 0 = fırtına ve kızıl ay, 1 = gün doğumu
	set(v):
		dawn = v
		queue_redraw()

var _rng := RandomNumberGenerator.new()
var _picture: Texture2D


func _ready() -> void:
	z_index = -10 + layer
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # follows the camera every frame
	queue_redraw()


func _process(_delta: float) -> void:
	# What the screen really shows this frame (smoothed and interpolated camera)
	var center := get_canvas_transform().affine_inverse() * (get_viewport_rect().size * 0.5)
	position = center * (1.0 - depth)


## Bu katmanın kaplaması gereken yerel alan.
func _span() -> Rect2:
	var half := SCREEN * 0.5
	var x0 := half.x * depth - half.x - 60.0
	var x1 := (room_size.x - half.x) * depth + half.x + 60.0
	var y0 := half.y * depth - half.y - 60.0
	var y1 := (room_size.y - half.y) * depth + half.y + 60.0
	return Rect2(x0, y0, x1 - x0, y1 - y0)


## Hazır pixel art arka planlar: tarz -> her katmanın resmi ("" = bu katman boş).
const PICTURES := {
	"hall": ["", "castle", ""],
	"dungeon": ["", "dungeon", ""],
	"mine": ["", "mine", ""],
	"forest": ["forest_far", "forest", ""],
	"outdoor": ["moon", "mountains", "graveyard"],
	"cave": ["cave_far", "cave", ""],
	"crystal": ["", "ice_hall", ""],
	"church": ["", "church", ""],
	"town": ["sunset", "roofs", ""],
	"home": ["", "home", ""],
}


func _draw() -> void:
	_rng.seed = seed_value * 10 + layer
	var s := _span()
	if PICTURES.has(style):
		_draw_picture(s, PICTURES[style][layer])
		return
	match layer:
		0:
			_draw_sky(s)
		1:
			match style:
				"outdoor", "storm": _far_castle(s)
				"cave": _far_cave(s)
				"crystal": _far_crystal(s)
				_: _far_hall(s)
		2:
			match style:
				"outdoor", "storm": _near_outdoor(s)
				"cave": _near_cave(s)
				"crystal": _near_crystal(s)
				_: _near_hall(s)
			_draw_fog(s)


## Resmi yan yana dizerek katmanı doldurur.
func _draw_picture(s: Rect2, picture: String) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if picture == "":
		if layer == 0:
			draw_rect(s, {"crystal": Color(0.04, 0.065, 0.15), "church": Color(0.14, 0.13, 0.2)}.get(style, Color(0.05, 0.1, 0.12)))
		return
	_picture = load("res://assets/backgrounds/%s.png" % picture)  # üyede tutulur: silinirse beyaz çizilir
	var tex := _picture
	var size := tex.get_size()
	match picture:
		"moon", "sunset":  # tek parça gökyüzü, iki kat büyük
			draw_texture_rect(tex, Rect2(-size.x - 40.0, -size.y + 20.0, size.x * 2.0, size.y * 2.0), false)
			return
		"forest_far", "forest":  # tall trees: twice the size
			var y := s.end.y - size.y * 2.0 + 30.0
			draw_rect(Rect2(s.position.x, s.position.y, s.size.x, maxf(y - s.position.y, 0.0) + 1.0), _corner(tex, 2))
			_draw_row(tex, s, y, 2.0)
			draw_rect(Rect2(s.position.x, y + size.y * 2.0, s.size.x, 120.0), _corner(tex, int(size.y) - 1))
		"cave_far":
			var y := s.end.y - 40.0 - size.y
			_draw_row(tex, s, y)
			draw_rect(Rect2(s.position.x, s.position.y, s.size.x, maxf(y - s.position.y, 0.0) + 1.0), _corner(tex, 0))
			draw_rect(Rect2(s.position.x, y + size.y, s.size.x, 100.0), _corner(tex, int(size.y) - 1))
		"castle", "dungeon", "mine", "ice_hall", "church", "home":  # salon duvarı: her yöne tekrar eder
			var y := s.end.y - 60.0 - size.y
			while y > s.position.y - size.y:
				_draw_row(tex, s, y)
				y -= size.y
			draw_rect(Rect2(s.position.x, s.end.y - 60.0, s.size.x, 80.0), _corner(tex, 2))
		_:
			var y := s.end.y - 60.0 - size.y + (-12.0 if picture == "graveyard" else -8.0)
			_draw_row(tex, s, y)
			var below := y + size.y
			if picture == "cave":  # roots go up into the dark
				draw_rect(Rect2(s.position.x, s.position.y, s.size.x, maxf(y - s.position.y, 0.0) + 1.0), _corner(tex, 2))
			draw_rect(Rect2(s.position.x, below, s.size.x, maxf(s.end.y - below, 0.0) + 80.0),
					Color(0.0, 0.0, 0.125) if style == "outdoor" else _corner(tex, int(size.y) - 1))


## Colour of the picture at its left edge: fills the space above and below it.
func _corner(tex: Texture2D, y: int) -> Color:
	return tex.get_image().get_pixel(2, y)


func _draw_row(tex: Texture2D, s: Rect2, y: float, size := 1.0) -> void:
	var x := s.position.x - float(seed_value % 200)
	while x < s.end.x:
		draw_texture_rect(tex, Rect2(Vector2(roundf(x), roundf(y)), tex.get_size() * size), false)
		x += tex.get_width() * size


# ------------------------------------------------------------------ Gökyüzü

func _draw_sky(s: Rect2) -> void:
	var top := theme.darkened(0.8)
	var bottom := theme.darkened(0.35)
	if style == "outdoor":
		top = theme.darkened(0.7)
		bottom = theme.lightened(0.05)
	if style == "storm":
		top = Color(0.04, 0.01, 0.05).lerp(Color(0.3, 0.4, 0.66), dawn)
		bottom = Color(0.32, 0.05, 0.11).lerp(Color(1.0, 0.68, 0.42), dawn)
	var bands := 30
	for i in bands:
		var t := float(i) / (bands - 1)
		draw_rect(Rect2(s.position.x, s.position.y + s.size.y * i / bands, s.size.x, s.size.y / bands + 1.0),
				top.lerp(bottom, t * t))
	match style:
		"outdoor":
			for i in 70:
				var p := Vector2(_rng.randf_range(-330, 330), _rng.randf_range(-185, 60))
				var a := _rng.randf_range(0.2, 0.8)
				draw_circle(p, _rng.randf_range(0.4, 1.1), Color(1, 1, 0.92, a))
			var moon := Vector2(190, -105)
			Art.glow(self, moon, 120.0, Color(0.85, 0.88, 1.0, 0.35))
			draw_circle(moon, 22.0, Color(0.93, 0.94, 0.88))
			draw_circle(moon + Vector2(-6, -4), 5.0, Color(0.82, 0.83, 0.8))
			draw_circle(moon + Vector2(7, 6), 3.5, Color(0.84, 0.85, 0.82))
		"storm":
			# Kızıl ay, gün doğarken sarı güneşe döner
			var moon := Color(0.88, 0.13, 0.16).lerp(Color(1.0, 0.93, 0.68), dawn)
			Art.glow(self, moon_at, 190.0, Color(moon, 0.5))
			draw_circle(moon_at, 34.0, moon)
			for i in 9:  # bulutlar
				var c := Vector2(_rng.randf_range(-330, 330), _rng.randf_range(-180, -60)) + moon_at - Vector2(120, -70)
				var cloud := Color(0.09, 0.03, 0.09, 0.75).lerp(Color(1.0, 0.82, 0.74, 0.35), dawn)
				draw_colored_polygon(Art.ellipse(c, Vector2(_rng.randf_range(50, 110), _rng.randf_range(8, 17)), 24), cloud)
		"hall":
			Art.glow(self, Vector2(-60, -200), 330.0, Color(theme.lightened(0.5), 0.3))
		"cave":
			Art.glow(self, Vector2(120, 230), 330.0, Color(0.3, 0.7, 0.75, 0.25))
		"crystal":
			Art.glow(self, Vector2(-140, -120), 300.0, Color(0.45, 0.6, 1.0, 0.22))
			Art.glow(self, Vector2(170, 160), 330.0, Color(0.4, 0.85, 1.0, 0.24))


# ------------------------------------------------------------------ Uzak katman

func _far_color() -> Color:
	return theme.darkened(0.45).lerp(theme.lightened(0.1), 0.15)


func _far_castle(s: Rect2) -> void:
	var col := _far_color()
	var horizon := s.get_center().y + 70.0
	# Tepeler
	var hills := PackedVector2Array([Vector2(s.position.x, s.end.y)])
	var x := s.position.x
	while x <= s.end.x + 40.0:
		hills.append(Vector2(x, horizon + sin(x * 0.011 + seed_value) * 18.0 + sin(x * 0.027) * 8.0))
		x += 20.0
	hills.append(Vector2(s.end.x + 40.0, s.end.y))
	draw_colored_polygon(hills, col.darkened(0.15))
	# Uzak kale kuleleri
	x = s.position.x + _rng.randf_range(0, 80)
	while x < s.end.x:
		var w := _rng.randf_range(14, 28)
		var h := _rng.randf_range(60, 150)
		var base := horizon + 10.0
		draw_rect(Rect2(x, base - h, w, h + 200), col)
		if _rng.randf() < 0.6:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, base - h), Vector2(x + w + 4, base - h),
					Vector2(x + w * 0.5, base - h - w * 1.6)]), col)
		else:
			for k in int(w / 6.0):
				draw_rect(Rect2(x + k * 6.0, base - h - 5, 3.5, 5), col)
		if _rng.randf() < 0.7:
			draw_rect(Rect2(x + w * 0.4, base - h + 18, 3, 5), Color(1.0, 0.8, 0.45, 0.55))
		x += w + _rng.randf_range(40, 140)


func _far_hall(s: Rect2) -> void:
	var col := _far_color()
	var spacing := 150.0
	var x := s.position.x - fmod(s.position.x, spacing)
	var top := s.position.y + 40.0
	while x < s.end.x + spacing:
		# Uzun gotik pencere ve içinden süzülen ışık
		var wx := x + spacing * 0.5
		var win := PackedVector2Array()
		win.append(Vector2(wx - 12, s.end.y - 120))
		win.append_array(Art.bezier(Vector2(wx - 12, top + 60), Vector2(wx - 12, top + 20), Vector2(wx, top + 5), 8))
		win.append_array(Art.bezier(Vector2(wx, top + 5), Vector2(wx + 12, top + 20), Vector2(wx + 12, top + 60), 8))
		win.append(Vector2(wx + 12, s.end.y - 120))
		draw_colored_polygon(win, Color(theme.lightened(0.45), 0.22))
		draw_line(Vector2(wx, top + 8), Vector2(wx, s.end.y - 120), Color(col, 0.9), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(wx - 12, top + 40), Vector2(wx + 12, top + 40),
				Vector2(wx + 90, s.end.y), Vector2(wx + 20, s.end.y)]), Color(theme.lightened(0.5), 0.045))
		# Sütun ve kemer
		draw_rect(Rect2(x - 9, top + 30, 18, s.size.y), col)
		var arch := Art.bezier(Vector2(x, top + 40), Vector2(x + spacing * 0.5, top - 30), Vector2(x + spacing, top + 40), 16)
		draw_polyline(arch, col, 10.0)
		x += spacing


func _far_cave(s: Rect2) -> void:
	var col := _far_color()
	var x := s.position.x
	while x < s.end.x:
		var w := _rng.randf_range(30, 70)
		# Tavandan sarkan dev sarkıt
		var len_top := _rng.randf_range(60, 170)
		draw_colored_polygon(PackedVector2Array([Vector2(x, s.position.y), Vector2(x + w, s.position.y),
				Vector2(x + w * 0.55, s.position.y + 60 + len_top)]), col)
		# Yerden yükselen dikit
		var len_bot := _rng.randf_range(50, 150)
		var bx := x + _rng.randf_range(0, 60)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, s.end.y), Vector2(bx + w, s.end.y),
				Vector2(bx + w * 0.45, s.end.y - 60 - len_bot)]), col.darkened(0.1))
		# Uzak parlayan kristaller
		if _rng.randf() < 0.5:
			var cp := Vector2(bx + w * 0.5, s.end.y - 70 - _rng.randf_range(0, 60))
			draw_circle(cp, 6.0, Color(0.45, 0.9, 0.95, 0.08))
			draw_circle(cp, 1.5, Color(0.55, 0.95, 1.0, 0.6))
		x += w + _rng.randf_range(10, 60)


# ------------------------------------------------------------------ Yakın katman

func _near_color() -> Color:
	return theme.darkened(0.72)


func _near_outdoor(s: Rect2) -> void:
	var col := _near_color()
	var ground := s.end.y - 40.0
	var x := s.position.x + _rng.randf_range(0, 100)
	while x < s.end.x:
		if _rng.randf() < 0.55:
			_dead_tree(Vector2(x, ground), _rng.randf_range(70, 130), col)
		else:
			# Yıkık sur parçası
			var w := _rng.randf_range(50, 110)
			var h := _rng.randf_range(40, 90)
			draw_rect(Rect2(x, ground - h, w, h + 60), col)
			for k in int(w / 14.0):
				draw_rect(Rect2(x + k * 14.0, ground - h - 7, 8, 7), col)
		x += _rng.randf_range(120, 240)
	draw_rect(Rect2(s.position.x, ground, s.size.x, 80), col)


func _dead_tree(base: Vector2, height: float, col: Color) -> void:
	var trunk := Art.bezier(base, base + Vector2(_rng.randf_range(-15, 15), -height * 0.5), base + Vector2(_rng.randf_range(-20, 20), -height), 10)
	draw_colored_polygon(Art.tapered(trunk, 9.0, 1.5), col)
	for i in 5:
		var t := _rng.randf_range(0.35, 0.9)
		var p := trunk[int(t * (trunk.size() - 1))]
		var dir := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-0.8, -0.2)).normalized()
		var length := height * _rng.randf_range(0.2, 0.4)
		var branch := Art.bezier(p, p + dir * length * 0.5 + Vector2(0, -6), p + dir * length, 6)
		draw_colored_polygon(Art.tapered(branch, 3.0, 0.6), col)


func _near_hall(s: Rect2) -> void:
	var col := _near_color()
	var x := s.position.x + _rng.randf_range(0, 120)
	while x < s.end.x:
		var w := _rng.randf_range(26, 40)
		# Sütun: gövde, başlık, kaide
		draw_rect(Rect2(x, s.position.y, w, s.size.y), col)
		draw_rect(Rect2(x - 5, s.position.y + 70, w + 10, 8), col.lightened(0.04))
		draw_rect(Rect2(x - 5, s.end.y - 90, w + 10, 10), col.lightened(0.04))
		draw_line(Vector2(x + w * 0.3, s.position.y), Vector2(x + w * 0.3, s.end.y), Color(theme, 0.12), 2.0)
		# Asılı zincir ya da yırtık sancak
		var hx := x + w + _rng.randf_range(30, 70)
		if _rng.randf() < 0.5:
			var chain_len := _rng.randf_range(60, 140)
			for k in int(chain_len / 6.0):
				draw_arc(Vector2(hx, s.position.y + 70 + k * 6.0), 2.2, 0, TAU, 8, col.lightened(0.05), 1.2)
		else:
			var banner_top := s.position.y + 80.0
			var bw := 22.0
			var bh := _rng.randf_range(50, 90)
			draw_colored_polygon(PackedVector2Array([Vector2(hx, banner_top), Vector2(hx + bw, banner_top),
					Vector2(hx + bw, banner_top + bh), Vector2(hx + bw * 0.7, banner_top + bh - 10),
					Vector2(hx + bw * 0.45, banner_top + bh + 4), Vector2(hx + bw * 0.2, banner_top + bh - 8),
					Vector2(hx, banner_top + bh)]), Color(0.3, 0.06, 0.09).lerp(col, 0.35))
			draw_rect(Rect2(hx - 3, banner_top - 2, bw + 6, 3), col.lightened(0.1))
		x += _rng.randf_range(180, 300)


func _near_cave(s: Rect2) -> void:
	var col := _near_color()
	var x := s.position.x
	while x < s.end.x:
		# Sarkan kökler
		var rx := x + _rng.randf_range(0, 40)
		var root := Art.bezier(Vector2(rx, s.position.y), Vector2(rx + _rng.randf_range(-20, 20), s.position.y + 80),
				Vector2(rx + _rng.randf_range(-10, 10), s.position.y + _rng.randf_range(100, 200)), 10)
		draw_colored_polygon(Art.tapered(root, 6.0, 0.8), col)
		# Parlayan mantarlar
		if _rng.randf() < 0.6:
			var mx := x + _rng.randf_range(0, 80)
			var my := s.end.y - 60.0
			draw_line(Vector2(mx, my), Vector2(mx, my - 10), col, 2.0)
			draw_colored_polygon(Art.ellipse(Vector2(mx, my - 10), Vector2(6, 4), 12, PI, TAU), col.lightened(0.05))
			draw_circle(Vector2(mx, my - 11), 8.0, Color(0.4, 0.95, 0.9, 0.07))
			draw_circle(Vector2(mx - 2, my - 12), 0.9, Color(0.6, 1.0, 0.95, 0.7))
		x += _rng.randf_range(60, 150)
	draw_rect(Rect2(s.position.x, s.end.y - 60, s.size.x, 60), col)


## Tabandan yükselen, iki yüzü farklı tonda tek kristal.
func _crystal(base: Vector2, height: float, width: float, lean: float, col: Color, shine: Color) -> void:
	var tip := base + Vector2(lean, -height)
	var shoulder := base + Vector2(lean * 0.75, -height * 0.78)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-width, 0), shoulder + Vector2(-width * 0.8, 0), tip,
			shoulder + Vector2(width * 0.8, 0), base + Vector2(width, 0)]), col)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-width * 0.2, 0), shoulder + Vector2(-width * 0.1, 0), tip,
			shoulder + Vector2(width * 0.8, 0), base + Vector2(width, 0)]), shine)


func _far_crystal(s: Rect2) -> void:
	var col := _far_color()
	var x := s.position.x
	while x < s.end.x:
		for k in 3:
			var height := _rng.randf_range(70, 220)
			_crystal(Vector2(x + k * 16.0, s.end.y), height, _rng.randf_range(8, 18), _rng.randf_range(-40, 40), col, col.lightened(0.07))
		# Tavandan sarkan kristal
		var tw := _rng.randf_range(10, 24)
		draw_colored_polygon(PackedVector2Array([Vector2(x - tw, s.position.y), Vector2(x + tw, s.position.y),
				Vector2(x + _rng.randf_range(-12, 12), s.position.y + _rng.randf_range(90, 190))]), col.darkened(0.12))
		if _rng.randf() < 0.6:
			Art.glow(self, Vector2(x + 20, s.end.y - _rng.randf_range(60, 150)), 40.0, Color(0.5, 0.85, 1.0, 0.22))
		x += _rng.randf_range(70, 130)


func _near_crystal(s: Rect2) -> void:
	var col := _near_color()
	var x := s.position.x + _rng.randf_range(0, 60)
	while x < s.end.x:
		for k in _rng.randi_range(2, 4):
			_crystal(Vector2(x + k * 12.0, s.end.y - 30), _rng.randf_range(50, 130), _rng.randf_range(6, 11),
					_rng.randf_range(-22, 22), col, col.lightened(0.06))
		var hang := x + _rng.randf_range(40, 110)
		draw_colored_polygon(PackedVector2Array([Vector2(hang - 14, s.position.y), Vector2(hang + 14, s.position.y),
				Vector2(hang + 3, s.position.y + _rng.randf_range(80, 150))]), col)
		x += _rng.randf_range(130, 240)
	draw_rect(Rect2(s.position.x, s.end.y - 32, s.size.x, 40), col)


func _draw_fog(s: Rect2) -> void:
	var fog := theme.lightened(0.35)
	var bottom := s.end.y - 40.0
	for i in 10:
		draw_rect(Rect2(s.position.x, bottom - i * 12.0, s.size.x, 12.0), Color(fog, 0.05 * (1.0 - i / 10.0)))
