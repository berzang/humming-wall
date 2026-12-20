extends Interactable
## Vagon Durağı: hızlı seyahat noktası ve kayıt yeri.
## Etkileşince: ölünce dönülecek yer burası olur, oyun kaydedilir, seyahat menüsü açılır. Can DOLMAZ.

var room_id := ""


func _ready() -> void:
	prompt_text = "Vagon Durağı"
	zone_size = Vector2(56, 32)
	super()
	var lamp := Art.make_light(Color(1.0, 0.78, 0.45), 120.0, 1.0)
	lamp.position = Vector2(21, -35)
	add_child(lamp)


func _interact(_player: Player) -> void:
	Game.stations[room_id] = true
	Game.respawn_room = room_id
	Game.save_game()
	get_tree().call_group("world", "open_travel_menu", room_id)


func _draw() -> void:
	var rail := Color(0.35, 0.32, 0.3)
	var iron := Color(0.3, 0.3, 0.36)
	var wood := Color(0.42, 0.28, 0.16)
	var glow := Color(1.0, 0.8, 0.4)
	# Raylar
	draw_rect(Rect2(-30, -2, 60, 2), rail)
	for i in 7:
		draw_rect(Rect2(-28 + i * 9, -1, 4, 1), wood.darkened(0.3))
	# Vagon
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -16), Vector2(14, -16), Vector2(11, -5), Vector2(-11, -5)]), iron)
	draw_rect(Rect2(-14, -17, 28, 2), iron.lightened(0.25))
	draw_rect(Rect2(-10, -13, 20, 2), wood)
	draw_circle(Vector2(-7, -4), 3.0, Color(0.15, 0.15, 0.18))
	draw_circle(Vector2(7, -4), 3.0, Color(0.15, 0.15, 0.18))
	# Fener direği
	draw_rect(Rect2(20, -34, 2, 34), wood.darkened(0.2))
	draw_rect(Rect2(17, -38, 8, 6), iron)
	var flicker := 0.8 + sin(_t * 7.0) * 0.1 + sin(_t * 13.0) * 0.05
	draw_circle(Vector2(21, -35), 2.2, Color(glow, flicker))
	draw_circle(Vector2(21, -35), 9.0, Color(glow, 0.12 * flicker))
	# Bulunmuş durak işareti
	if Game.stations.has(room_id):
		draw_circle(Vector2(0, -24), 2.0, Color(glow, 0.7))
