extends Interactable
## Elara'nın tacı (Fırtına Terası): incelenince hikâye satırlarını gösterir.

const LINES := [
	"Elara'nın tacı... Kırılmamış. Bilerek bırakılmış.",
	"İçine kazınmış: 'Fırtına her şeyin başladığı yere dönüyor. Yeminini unutma.'",
	"Dayan Elara. Geliyorum.",
]


func _ready() -> void:
	prompt_text = "İncele"
	super()
	add_child(Art.make_light(Color(1.0, 0.85, 0.5), 70.0, 1.0))


func _interact(_player: Player) -> void:
	Game.flags["elara_crown"] = true
	get_tree().call_group("hud", "show_lines", LINES)


func _draw() -> void:
	var o := Vector2(0, -12 + sin(_t * 2.0) * 1.5)
	var gold := Color(1.0, 0.82, 0.35)
	draw_rect(Rect2(-9, -4, 18, 4), Color(0.3, 0.32, 0.4))
	Art.glow(self, o, 20.0, Color(1.0, 0.8, 0.4, 0.5))
	draw_colored_polygon(PackedVector2Array([o + Vector2(-6, 3), o + Vector2(-7, -4), o + Vector2(-3, -0.5), o + Vector2(0, -6),
			o + Vector2(3, -0.5), o + Vector2(7, -4), o + Vector2(6, 3)]), gold)
	draw_circle(o + Vector2(0, 0.5), 1.2, Color(0.9, 0.2, 0.35))
