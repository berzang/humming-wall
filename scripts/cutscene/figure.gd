@tool
class_name Figure
extends Node2D
## Karakter çizimleri (şövalye, prenses, Gölge Lordu) — koddan, yumuşak hatlarla.
## Ayaklar (0, 0) noktasında, karakter sağa bakar. Sola çevirmek için scale.x = -1.

enum Kind { KNIGHT, PRINCESS, VILLAIN }

@export var kind: Kind = Kind.KNIGHT:
	set(v):
		kind = v
		queue_redraw()
@export var bob_amount := 0.0   ## Yukarı-aşağı süzülme / titreme genliği (piksel)
@export var bob_speed := 2.0

var walking := false
var crown := true    ## Prensesin tacı (kafesteyken yok)
var sway := 0.0      ## -1..1: ileri koşarken pelerin geriye savrulur
var airborne := false
var vertical := 0.0  ## -1 yükseliyor .. 1 düşüyor (bacak ve pelerin duruşu)

var _phase := 0.0    ## Koşu adımı
var _run := 0.0      ## 0 duruyor .. 1 koşuyor (yumuşak geçiş)
var _air := 0.0
var _vert := 0.0
var _flow := 0.0

var _t := 0.0

# Kılıç savuruşu: 0 = yana, 1 = yukarı, 2 = aşağı
const SWING_TIME := 0.1
const SWING_HOLD := 0.05
const SWING_RETURN := 0.1
const SWORD_IDLE := 0.95   ## Boştayken kılıç aşağı-öne eğik (radyan)
const SWING_ARCS := [[-1.9, 0.9], [0.6, -2.4], [-0.6, 2.2]]  ## [başlangıç, bitiş] açıları
var _swing_start := -10.0
var _swing_kind := 0


## Oyuncu saldırınca çağırır: kılıç bir yay çizerek savrulur.
func swing(swing_kind: int) -> void:
	_swing_kind = clampi(swing_kind, 0, 2)
	_swing_start = _t


func _sword_angle() -> float:
	var e := _t - _swing_start
	if e < 0.0 or e > SWING_TIME + SWING_HOLD + SWING_RETURN:
		return SWORD_IDLE
	var a0: float = SWING_ARCS[_swing_kind][0]
	var a1: float = SWING_ARCS[_swing_kind][1]
	if e <= SWING_TIME:
		var p := 1.0 - pow(1.0 - e / SWING_TIME, 3.0)  # hızlı başlayıp yavaşlayan savuruş
		return lerpf(a0, a1, p)
	if e <= SWING_TIME + SWING_HOLD:
		return a1
	return lerpf(a1, SWORD_IDLE, (e - SWING_TIME - SWING_HOLD) / SWING_RETURN)


func is_swinging() -> bool:
	return _t - _swing_start <= SWING_TIME + SWING_HOLD

# Şövalye
const STEEL := Color(0.6, 0.64, 0.74)
const STEEL_LIGHT := Color(0.86, 0.89, 0.96)
const STEEL_DARK := Color(0.27, 0.29, 0.37)
const LEATHER := Color(0.3, 0.2, 0.14)
const VISOR := Color(0.62, 0.95, 1.0)
const PLUME := Color(0.78, 0.12, 0.17)
const CAPE := Color(0.46, 0.06, 0.11)
const GOLD := Color(1.0, 0.82, 0.3)
# Prenses
const DRESS := Color(0.9, 0.5, 0.66)
const DRESS_LIGHT := Color(1.0, 0.75, 0.85)
const SKIN := Color(1.0, 0.86, 0.75)
const HAIR := Color(0.98, 0.8, 0.38)
# Gölge Lordu
const CLOAK := Color(0.06, 0.03, 0.09)
const CLOAK_EDGE := Color(0.32, 0.12, 0.45)
const EYES := Color(1.0, 0.2, 0.28)


func _process(delta: float) -> void:
	_t += delta
	# Duruşlar arasında yumuşak geçiş
	var k := 1.0 - exp(-12.0 * delta)
	_run = lerpf(_run, 1.0 if walking else 0.0, k)
	_air = lerpf(_air, 1.0 if airborne else 0.0, k)
	_vert = lerpf(_vert, vertical if airborne else 0.0, k)
	_flow = lerpf(_flow, clampf(sway, -1.0, 1.0), k)
	_phase += delta * 13.0
	queue_redraw()


func _draw() -> void:
	var o := Vector2(0.0, -sin(_t * bob_speed) * bob_amount)
	match kind:
		Kind.KNIGHT:
			_draw_knight(o)
		Kind.PRINCESS:
			_draw_princess(o)
		Kind.VILLAIN:
			_draw_villain(o)


func _poly(o: Vector2, pts: PackedVector2Array, c: Color) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(o + p)
	draw_colored_polygon(arr, c)


# ------------------------------------------------------------------ Şövalye

func _draw_knight(o: Vector2) -> void:
	var ground_run := _run * (1.0 - _air)
	var breathe := sin(_t * 2.4) * 0.45 * (1.0 - _run) - absf(sin(_phase)) * 1.1 * ground_run
	var flow := _flow
	var wave := sin(_t * 7.0) * (0.6 + absf(flow) * 1.2)
	var lift := -2.0 * _air - maxf(_vert, 0.0) * 5.0 + maxf(-_vert, 0.0) * 2.0  # düşerken havalanır

	# Pelerin (arkada): omuzdan geriye doğru dalgalanır
	var tail := Vector2(-7.5 - flow * 4.0 + wave, -2.0 - absf(flow) * 3.0 + lift)
	# Omurgası eğri olan, uca doğru incelen bir şerit: her hızda geçerli bir çokgen kalır
	var spine := Art.bezier(Vector2(-1.5, -16.5 + breathe), Vector2(-6.0 + wave * 0.5, -10.0), tail, 10)
	draw_colored_polygon(Art.tapered(_offset(spine, o), 6.5, 3.0), CAPE)
	var fold := Art.bezier(Vector2(-2.5, -15.5 + breathe), Vector2(-6.5 + wave * 0.4, -9.5), tail + Vector2(0.5, -0.5), 8)
	draw_colored_polygon(Art.tapered(_offset(fold, o), 2.4, 0.8), CAPE.darkened(0.35))

	# Bacaklar (arkadaki daha koyu)
	var hip := Vector2(0, -7.6 + breathe)
	_leg(o + hip + Vector2(-1.1, 0), o + _foot(-1.6, PI, Vector2(-3.8, -1.6), Vector2(-2.6, -0.6)), STEEL_DARK.darkened(0.25))
	_leg(o + hip + Vector2(1.1, 0), o + _foot(1.8, 0.0, Vector2(2.8, -4.2), Vector2(3.2, -2.2)), STEEL_DARK)

	# Gövde zırhı
	_poly(o, Art.ellipse(Vector2(0, -11.6 + breathe), Vector2(4.7, 5.6), 18), STEEL)
	_poly(o, Art.ellipse(Vector2(1.2, -13.2 + breathe), Vector2(2.2, 2.8), 12), STEEL_LIGHT)
	draw_rect(Rect2(o + Vector2(-4.6, -8.2 + breathe), Vector2(9.2, 1.6)), LEATHER)
	draw_rect(Rect2(o + Vector2(0.4, -8.4 + breathe), Vector2(1.8, 2.0)), GOLD)
	draw_circle(o + Vector2(-1.2, -15.6 + breathe), 2.7, STEEL.lightened(0.12))  # omuzluk

	# Kol ve kılıç: omuzdan dönen bir kol, savururken yay çizer
	var shoulder := o + Vector2(1.5, -15 + breathe)
	var ang := _sword_angle()
	var sdir := Vector2.from_angle(ang)
	var hand := shoulder + sdir * 5.0
	var blade := 13.0 if is_swinging() else 11.0
	if is_swinging():  # savuruş izi
		var a0: float = SWING_ARCS[_swing_kind][0]
		draw_arc(shoulder, 5.0 + blade * 0.8, minf(a0, ang), maxf(a0, ang), 14, Color(0.85, 0.95, 1.0, 0.35), 3.0)
	draw_line(shoulder, hand, STEEL_DARK, 2.2)
	draw_line(hand, hand + sdir * blade, STEEL_LIGHT, 1.6)
	var perp := Vector2(-sdir.y, sdir.x)
	draw_line(hand - perp * 1.8, hand + perp * 1.8, GOLD.darkened(0.2), 1.4)
	draw_circle(hand - sdir * 1.4, 0.9, GOLD)

	# Miğfer, parlayan vizör
	var head := o + Vector2(0.4, -20.6 + breathe)
	draw_colored_polygon(Art.ellipse(head, Vector2(4.3, 4.7), 20), STEEL)
	draw_arc(head + Vector2(-0.6, -0.6), 3.2, PI * 1.1, PI * 1.6, 8, STEEL_LIGHT, 1.0)
	draw_circle(head + Vector2(3.0, 0.2), 3.0, Color(VISOR, 0.12))
	var blink := fmod(_t, 4.3) < 0.11 and _run < 0.5  # dururken ara sıra göz kırpar
	draw_line(head + Vector2(0.8, 0.2), head + Vector2(4.4, 0.2), VISOR.darkened(0.6) if blink else VISOR, 1.4)
	draw_line(head + Vector2(-3.5, 2.6), head + Vector2(4.2, 2.6), STEEL_DARK, 1.0)

	# Sorguç: miğferin tepesinden geriye kıvrılır
	var pw := sin(_t * 5.0) * 0.8 - flow * 1.5
	var plume := Art.bezier(head + Vector2(0, -4.2), head + Vector2(-3, -8 + pw * 0.3), head + Vector2(-8.5 + pw, -4.5), 10)
	draw_colored_polygon(Art.tapered(plume, 3.0, 0.6), PLUME)


## Ayağın yeri: dururken rest_x, koşarken adım döngüsü, havada yükselme / düşme duruşu.
func _foot(rest_x: float, phase_off: float, rise: Vector2, fall: Vector2) -> Vector2:
	var p := _phase + phase_off
	var stride := Vector2(sin(p) * 4.2, -maxf(cos(p), 0.0) * 3.2)
	var ground := Vector2(rest_x, 0).lerp(stride, _run)
	return ground.lerp(rise.lerp(fall, _vert * 0.5 + 0.5), _air)


## Dizden bükülen bacak ve çizme.
func _leg(hip: Vector2, foot: Vector2, c: Color) -> void:
	var ankle := foot + Vector2(0, -1.2)
	var bend := maxf(6.6 - hip.distance_to(ankle), 0.0) * 0.6 + 0.4
	var knee := (hip + ankle) * 0.5 + Vector2(bend, 0)
	draw_line(hip, knee, c, 2.8)
	draw_line(knee, ankle, c, 2.5)
	draw_circle(knee, 1.35, c.lightened(0.08))
	draw_colored_polygon(Art.ellipse(foot + Vector2(0.6, 0), Vector2(2.4, 1.8), 10, PI, TAU), c.darkened(0.2))


# ------------------------------------------------------------------ Prenses

func _draw_princess(o: Vector2) -> void:
	var hem := sin(_t * 3.0) * 0.6
	# Saç (arkada, uzun)
	var hair := Art.bezier(Vector2(-1, -20), Vector2(-4.5, -15), Vector2(-3.8 + hem, -8), 8)
	draw_colored_polygon(Art.tapered(_offset(hair, o), 5.0, 1.5), HAIR.darkened(0.1))
	# Etek: çan biçiminde, dalgalı etek ucu
	var dress := PackedVector2Array()
	dress.append_array(Art.bezier(Vector2(2.4, -12), Vector2(3.0, -5), Vector2(7.5 + hem, 0), 8))
	dress.append_array(PackedVector2Array([Vector2(5, 0.8), Vector2(2, 0), Vector2(-1, 0.8), Vector2(-4, 0)]))
	dress.append_array(Art.bezier(Vector2(-7.5 + hem, 0), Vector2(-3.0, -5), Vector2(-2.4, -12), 8))
	_poly(o, dress, DRESS)
	_poly(o, PackedVector2Array([Vector2(0.5, -11), Vector2(2.5, -6), Vector2(4.5 + hem, 0), Vector2(1.5, 0)]), DRESS_LIGHT)
	# Korse ve kollar
	_poly(o, Art.ellipse(Vector2(0, -14.5), Vector2(2.8, 3.2), 14), DRESS_LIGHT)
	draw_line(o + Vector2(2.2, -16), o + Vector2(3.6, -11.5), SKIN, 1.2)
	# Baş, saç, taç
	draw_circle(o + Vector2(0.3, -19.5), 3.4, SKIN)
	_poly(o, Art.ellipse(Vector2(-0.2, -20.3), Vector2(3.9, 3.0), 14, PI, TAU), HAIR)
	draw_circle(o + Vector2(1.8, -19.4), 0.55, Color(0.15, 0.1, 0.15))
	draw_circle(o + Vector2(2.2, -18.2), 0.8, Color(1.0, 0.6, 0.65, 0.5))
	if not crown:
		return
	_poly(o, PackedVector2Array([Vector2(-2.5, -22.8), Vector2(2.5, -22.8), Vector2(2.8, -25.6), Vector2(1.3, -24.2),
			Vector2(0, -26.2), Vector2(-1.3, -24.2), Vector2(-2.8, -25.6)]), GOLD)
	draw_circle(o + Vector2(0, -23.6), 0.7, Color(0.9, 0.15, 0.3))


func _offset(pts: PackedVector2Array, o: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + o)
	return out


# ------------------------------------------------------------------ Gölge Lordu

func _draw_villain(o: Vector2) -> void:
	Art.glow(self, o + Vector2(0, -20), 40.0, Color(0.5, 0.12, 0.75, 0.45))
	# Yırtık, dalgalanan pelerin
	var cloak := PackedVector2Array([Vector2(-9, -27), Vector2(9, -27)])
	cloak.append_array(Art.bezier(Vector2(10, -24), Vector2(13, -12), Vector2(14, -1), 6))
	for i in 9:
		var x := 14.0 - i * 3.5
		var y := (3.0 if i % 2 == 0 else -3.0) + sin(_t * 4.0 + i) * 1.5
		cloak.append(Vector2(x, y))
	cloak.append_array(Art.bezier(Vector2(-14, -1), Vector2(-13, -12), Vector2(-10, -24), 6))
	_poly(o, cloak, CLOAK)
	_poly(o, PackedVector2Array([Vector2(-2, -24), Vector2(2, -24), Vector2(4, -2), Vector2(-4, -2)]), CLOAK.lightened(0.05))
	# Pençeli kollar
	for s: float in [-1.0, 1.0]:
		var arm := Art.bezier(Vector2(8 * s, -23), Vector2(15 * s, -19), Vector2(17 * s, -12), 8)
		draw_colored_polygon(Art.tapered(_offset(arm, o), 4.0, 1.0), CLOAK)
		for c in 3:
			var base := o + Vector2(17 * s, -12)
			draw_line(base, base + Vector2((c - 1) * 1.6 * s + 1.0 * s, 3.5), CLOAK_EDGE, 1.0)
	# Kıvrık boynuzlar
	for s: float in [-1.0, 1.0]:
		var horn := Art.bezier(Vector2(4 * s, -34), Vector2(11 * s, -38), Vector2(9 * s, -46), 10)
		draw_colored_polygon(Art.tapered(_offset(horn, o), 3.4, 0.4), CLOAK_EDGE)
	# Başlık ve karanlık yüz
	draw_circle(o + Vector2(0, -30), 7.5, CLOAK)
	draw_colored_polygon(Art.ellipse(o + Vector2(0.8, -29), Vector2(4.5, 4.2), 16), Color.BLACK)
	for s: float in [-1.0, 1.0]:
		var e := o + Vector2(0.8 + 2.0 * s, -30)
		draw_circle(e, 2.6, Color(EYES, 0.25))
		draw_circle(e, 1.0, EYES)
	draw_arc(o + Vector2(0, -27), 9.5, PI * 1.15, PI * 1.85, 10, CLOAK_EDGE, 1.0)
