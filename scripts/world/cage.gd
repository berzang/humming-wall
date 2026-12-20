extends Node2D
## Taht odasındaki asılı kafes. İçinde Prenses Elara var.
## shine(): Elara ışığıyla şövalyeye yardım eder.   break_open(): Morvath ölünce kafes kırılır, Elara yere iner.

const FLOOR_Y := 22 * 16.0
const ELARA_COLOR := Color(1.0, 0.85, 0.9)

var elara: Figure
var _bars := 1.0    ## 1 = kafes sağlam, 0 = kırılıp kayboldu
var _beam := 0.0    ## Işığın parlaklığı
var _beam_to := Vector2.ZERO
var _light: PointLight2D


func _ready() -> void:
	add_to_group("cage")
	z_index = -3  # dövüşün arkasında dursun
	if Game.bosses.has("morvath"):
		_bars = 0.0
		return  # Elara kurtarıldı, kafes boş
	_light = Art.make_light(Color(1.0, 0.8, 0.9), 90.0, 0.9)
	add_child(_light)
	elara = Figure.new()
	elara.kind = Figure.Kind.PRINCESS
	elara.crown = false  # tacını terasta bırakmıştı
	elara.bob_amount = 0.6
	elara.position = Vector2(0, 14)
	add_child(elara)


func _process(delta: float) -> void:
	_beam = maxf(_beam - delta * 0.5, 0.0)
	queue_redraw()


func speak(text: String) -> void:
	Art.speech(self, Vector2(0, -40), text, ELARA_COLOR)


func shine(target: Vector2) -> void:
	_beam = 1.0
	_beam_to = to_local(target)
	speak("Işığım seninle, Şövalye!")


func break_open() -> Tween:
	Sound.play("door")
	var t := create_tween()
	t.tween_property(_light, "energy", 0.0, 0.5)
	t.tween_property(self, "_bars", 0.0, 0.8)
	t.tween_property(elara, "position:y", FLOOR_Y - global_position.y, 1.2)
	return t


func _draw() -> void:
	if _beam > 0.0:
		draw_line(Vector2.ZERO, _beam_to, Color(1.0, 0.9, 0.6, _beam * 0.5), 14.0)
		draw_line(Vector2.ZERO, _beam_to, Color(1, 1, 0.9, _beam), 5.0)
	if _bars <= 0.0:
		return
	var iron := Color(0.38, 0.34, 0.45, _bars)
	var drop := (1.0 - _bars) * 30.0  # kırılırken parmaklıklar aşağı düşer
	draw_line(Vector2(0, -260), Vector2(0, -26), iron, 2.0)
	draw_rect(Rect2(-20, -26 + drop, 40, 4), iron)
	draw_rect(Rect2(-20, 14 + drop, 40, 4), iron)
	for i in 6:
		draw_line(Vector2(-18 + i * 7.2, -22 + drop), Vector2(-18 + i * 7.2, 14 + drop), iron, 1.6)
