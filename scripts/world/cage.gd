extends Node2D
## Taht odasında Runa'nın tutulduğu yer: yeni hikâyede büyük fenerin yanındaki balkon, eskisinde asılı kafes.
## shine(): Runa ışığıyla şövalyeye yardım eder.   break_open(): Morvath ölünce kafes kırılır, Runa yere iner.

const LIGHT_TIME := 3.6      ## Seconds the light stays on the floor
const LIGHT_WIDTH := 58.0
const MIDDLE := 384.0
const LAMP_DARK := preload("res://assets/props/great_lamp_dark.png")
const LAMP := preload("res://assets/props/great_lamp.png")
const RAIL := preload("res://assets/props/balcony_rail.png")
const LAMP_AT := Vector2(8, -90)   ## The upper left corner of the lamp
const FLOOR_Y := 22 * 16.0
const RUNA_COLOR := Color(1.0, 0.85, 0.9)

var runa: Figure
var _swinging := false
var _swing := 0.0
var _light_x := 520.0
var _told := false
var _lit := false    ## New story: the great lamp burns
var _lamp_light: PointLight2D
var _bars := 1.0    ## 1 = kafes sağlam, 0 = kırılıp kayboldu
var _beam := 0.0    ## Işığın parlaklığı
var _beam_to := Vector2.ZERO
var _light: PointLight2D


func _ready() -> void:
	add_to_group("cage")
	z_index = -3  # dövüşün arkasında dursun
	if Game.bosses.has("morvath"):
		_bars = 0.0
		if _crystal():
			_make_balcony()
			_lit = true
			_lamp_light.energy = 1.4
		return  # Runa kurtarıldı, kafes boş
	_light = Art.make_light(Color(1.0, 0.8, 0.9), 90.0, 0.9)
	add_child(_light)
	runa = Figure.new()
	runa.kind = Figure.Kind.RUNA
	runa.bob_amount = 0.6
	runa.z_as_relative = false
	runa.z_index = 1  # in front of the floor, so her boots can be seen
	runa.position = Vector2(0, 14)
	add_child(runa)
	if _crystal():
		runa.z_as_relative = true
		runa.z_index = 0  # behind the rail
		runa.scale.x = -1.0  # she looks into the hall
		runa.look = "blue_"
		runa.position.x = -14.0
		_make_balcony()


func _process(delta: float) -> void:
	_beam = maxf(_beam - delta * 0.5, 0.0)
	_update_lamp(delta)
	queue_redraw()


func speak(text: String) -> void:
	Art.speech(self, Vector2(0, -40), text, RUNA_COLOR)


func shine(target: Vector2) -> void:
	_beam = 1.0
	_beam_to = to_local(target)
	if _crystal():
		_light_the_lamp()
		return
	speak("He cannot stand the light! Now, Aren!" if _crystal() else "That is not him! He never steps on my foot!")


func break_open() -> Tween:
	Sound.play("door")
	var t := create_tween()
	if _crystal():
		t.tween_property(self, "_bars", 0.0, 1.2)
		return t
	t.tween_property(_light, "energy", 0.0, 0.5)
	t.tween_property(self, "_bars", 0.0, 0.8)
	t.tween_property(runa, "position:y", FLOOR_Y - global_position.y, 1.2)
	return t


func _make_balcony() -> void:
	_lamp_light = Art.make_light(Color(1.0, 0.82, 0.5), 300.0, 0.0)
	_lamp_light.position = LAMP_AT + Vector2(22, 44)
	add_child(_lamp_light)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rail := Sprite2D.new()
	rail.texture = RAIL
	rail.centered = false
	rail.position = Vector2(-70, -11)
	rail.z_index = 1
	rail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(rail)


## Phase 3: the crystal on her arm is loose enough, she reaches the lamp. Its light eats the crystal, his and hers.
func _light_the_lamp() -> void:
	_lit = true
	runa.scale.x = 1.0
	get_tree().call_group("hud", "scene_line", "Do you remember this light, you old horror?", RUNA_COLOR, 1.6)
	var t := create_tween()
	t.tween_property(_lamp_light, "energy", 2.6, 0.15)
	t.parallel().tween_property(self, "_bars", 0.45, 1.6).set_delay(0.3)  # the crystal around her shrinks
	t.tween_property(_lamp_light, "energy", 1.4, 2.5)
	t.tween_callback(func() -> void: runa.scale.x = -1.0)


## Phase 3: she swings the lamp. The light falls on the floor for a while, now here, now there.
func start_swinging() -> void:
	_swinging = true
	_swing = LIGHT_TIME + 5.0


func stop_swinging() -> void:
	_swinging = false


## Does the light of the lamp fall on this place?
func lights(x: float) -> bool:
	return _swinging and _swing < LIGHT_TIME and _swing > 0.0 and absf(x - _light_x) < LIGHT_WIDTH


func _update_lamp(delta: float) -> void:
	if not _swinging:
		return
	_swing -= delta
	if _swing <= 0.0:  # dark again: the next place is on the other side
		_swing = LIGHT_TIME + 6.5
		_light_x = 230.0 if _light_x > MIDDLE else 520.0
	if _swing < LIGHT_TIME + 1.2 and _swing + delta >= LIGHT_TIME + 1.2:
		Sound.play("heal")
		if not _told:
			_told = true
			Art.speech(self, Vector2(-64, -112), "Lure him into the light!", RUNA_COLOR, 2.6)


## After the fight she stands in the hall (the screen is black meanwhile).
func come_down(x: float) -> void:
	runa.global_position = Vector2(x, FLOOR_Y)
	runa.z_as_relative = false
	runa.z_index = 1
	runa.scale.x = 1.0
	runa.look = "bare_"


func _draw() -> void:
	if _crystal():
		_draw_balcony()
		return
	if _beam > 0.0:
		draw_line(Vector2.ZERO, _beam_to, Color(1.0, 0.9, 0.6, _beam * 0.5), 14.0)
		draw_line(Vector2.ZERO, _beam_to, Color(1, 1, 0.9, _beam), 5.0)
	if _bars <= 0.0:
		return
	var iron := Color(0.38, 0.34, 0.45, _bars)
	var drop := (1.0 - _bars) * 30.0  # kırılırken parmaklıklar aşağı düşer
	draw_line(Vector2(0, -260), Vector2(0, -34), iron, 2.0)
	draw_rect(Rect2(-22, -34 + drop, 44, 4), iron)
	draw_rect(Rect2(-22, 14 + drop, 44, 4), iron)
	for i in 6:
		draw_line(Vector2(-20 + i * 8, -30 + drop), Vector2(-20 + i * 8, 14 + drop), iron, 1.6)


func _crystal() -> bool:
	return get_parent() is Room and RoomDB.WORLD.has(get_parent().id)


## New story: she is held on the balcony beside the great lamp. The crystal grows out of her arm: it never goes dark, so he needs her alive.
func _draw_balcony() -> void:
	draw_texture(LAMP if _lit else LAMP_DARK, LAMP_AT)
	var flame := LAMP_AT + Vector2(22, 44)
	if _lit:
		Art.glow(self, flame, 90.0, Color(1.0, 0.8, 0.45, 0.5))
	if _beam > 0.0:  # a cone of light down to him
		var side := (_beam_to - flame).orthogonal().normalized()
		for i in 3:
			var wide := 62.0 - i * 18.0
			draw_colored_polygon(PackedVector2Array([flame + side * 4.0, _beam_to + side * wide, _beam_to - side * wide, flame - side * 4.0]), Color(1.0, 0.92, 0.66, minf(_beam, 1.0) * 0.22))
	if _swinging and _swing < LIGHT_TIME + 1.2:
		var on := _swing < LIGHT_TIME
		var strength := 1.0 if on else (0.25 + 0.25 * sin(_swing * 30.0))  # it flickers before it is there
		var floor_at := Vector2(to_local(Vector2(_light_x, FLOOR_Y)))
		for i in 3:
			var wide := LIGHT_WIDTH - i * 13.0
			draw_colored_polygon(PackedVector2Array([flame + Vector2(-5, 0), flame + Vector2(5, 0), floor_at + Vector2(wide, 0), floor_at + Vector2(-wide, 0)]), Color(1.0, 0.9, 0.6, 0.13 * strength))
		draw_rect(Rect2(floor_at + Vector2(-LIGHT_WIDTH, -2), Vector2(LIGHT_WIDTH * 2.0, 3)), Color(1.0, 0.92, 0.65, 0.8 * strength))
	if runa and runa.look == "blue_":  # the crystal on her arm shines
		Art.glow(self, Vector2(-26, -16), 20.0 + 2.0 * sin(Time.get_ticks_msec() * 0.003), Color(0.4, 0.8, 1.0, 0.55))
	for i in 9:
		var x := -40.0 + i * 6.0
		var tall := (14.0 + Art.hash01(i, 4, 8) * 22.0) * (0.35 + 0.65 * _bars)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 14), Vector2(x + (i - 4) * 1.5, 14 - tall), Vector2(x + 5, 14)]), Color(0.1, 0.28, 0.5, _bars))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 14), Vector2(x + (i - 4) * 1.5, 14 - tall), Vector2(x - 1, 14)]), Color(0.36, 0.68, 0.92, _bars))
