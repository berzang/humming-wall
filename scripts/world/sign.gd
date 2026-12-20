extends Node2D
## Tahta tabela: üstünde yer adı, altında yönü gösteren ok.
## Oda verisindeki "signs" listesinden kurulur: [x, y, yazı, yön (Vector2), isteğe bağlı boss kimliği].

var text := ""
var direction := Vector2.ZERO   ## ZERO ise ok çizilmez (sadece isim)
var needs_boss := ""            ## Doluysa tabela ancak bu boss yenilince görünür


func _ready() -> void:
	z_index = -1
	modulate.a = 1.0 if _unlocked() else 0.0
	var l := Art.make_light(Color(1.0, 0.85, 0.6), 60.0, 0.8)
	l.position = Vector2(0, -30)
	add_child(l)


func _process(delta: float) -> void:
	var goal := 1.0 if _unlocked() else 0.0
	modulate.a = move_toward(modulate.a, goal, delta)
	visible = modulate.a > 0.01


func _unlocked() -> bool:
	return needs_boss == "" or Game.bosses.has(needs_boss)


func _draw() -> void:
	var wood := Color(0.5, 0.34, 0.2)
	var dark := wood.darkened(0.5)
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 14.0
	draw_rect(Rect2(-1.5, -42, 3, 42), dark.lightened(0.1))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(0, -3), Vector2(4, 0)]), dark)
	# Ok tahtası
	if direction != Vector2.ZERO:
		draw_set_transform(Vector2(0, -20), direction.angle())
		var arrow := PackedVector2Array([Vector2(-14, -3.5), Vector2(8, -3.5), Vector2(8, -7), Vector2(18, 0),
				Vector2(8, 7), Vector2(8, 3.5), Vector2(-14, 3.5)])
		draw_colored_polygon(arrow, wood.lightened(0.15))
		arrow.append(arrow[0])
		draw_polyline(arrow, dark, 1.2, true)
		draw_set_transform(Vector2.ZERO)
	# İsim tahtası
	var board := Rect2(-w * 0.5, -47, w, 14)
	draw_rect(board, wood)
	draw_line(board.position + Vector2(3, 10.5), board.position + Vector2(w - 3, 10.5), wood.darkened(0.2), 1.0)
	draw_rect(board, dark, false, 1.2)
	for x: float in [board.position.x + 3.0, board.end.x - 3.0]:
		draw_circle(Vector2(x, -40), 0.9, Color(0.75, 0.75, 0.8))
	draw_string(font, Vector2(board.position.x, -36.6), text, HORIZONTAL_ALIGNMENT_CENTER, w, 9, Color(1.0, 0.94, 0.8))
