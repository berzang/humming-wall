extends Interactable
## Tüccar Lenny: ilk seferde kendini tanıtır, sonra market menüsünü açar.


func _ready() -> void:
	prompt_text = "Lenny ile konuş"
	zone_size = Vector2(64, 32)
	super()
	var lamp := Art.make_light(Color(1.0, 0.82, 0.5), 110.0, 1.0)
	lamp.position = Vector2(28, -22)
	add_child(lamp)


func _interact(_player: Player) -> void:
	get_tree().call_group("world", "talk_to_merchant")


func _draw() -> void:
	var cloth := Color(0.36, 0.22, 0.4)
	var wood := Color(0.42, 0.28, 0.16)
	var gold := Color(1.0, 0.82, 0.3)
	# Tezgâh
	draw_rect(Rect2(-30, -12, 26, 12), wood)
	draw_rect(Rect2(-31, -13, 28, 2), wood.lightened(0.2))
	draw_circle(Vector2(-24, -15), 2.5, Color(0.8, 0.2, 0.25))   # iksir
	draw_rect(Rect2(-17, -17, 5, 4), gold.darkened(0.2))         # kese
	draw_circle(Vector2(-9, -15), 2.0, Color(0.3, 0.6, 0.9))
	# Tüccar (kukuletalı, hafif sallanır)
	var sway := sin(_t * 1.6) * 0.8
	draw_colored_polygon(PackedVector2Array([Vector2(2, 0), Vector2(20, 0), Vector2(16 + sway, -20), Vector2(6 + sway, -20)]), cloth)
	draw_circle(Vector2(11 + sway, -22), 6.0, cloth)
	draw_circle(Vector2(10 + sway, -21), 3.5, Color(0.05, 0.03, 0.06))
	draw_circle(Vector2(9 + sway, -21.5), 0.9, gold)
	draw_circle(Vector2(11.5 + sway, -21.5), 0.9, gold)
	# Fener
	var flicker := 0.85 + sin(_t * 6.0) * 0.1
	draw_line(Vector2(22, -14), Vector2(28, -24), wood, 1.5)
	draw_circle(Vector2(28, -22), 2.2, Color(1.0, 0.85, 0.45, flicker))
	draw_circle(Vector2(28, -22), 10.0, Color(1.0, 0.85, 0.45, 0.1 * flicker))
