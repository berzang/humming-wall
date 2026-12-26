extends Interactable
## Runa için yapılan yüzük (Fırtına Terası): incelenince hikâye satırlarını gösterir.

const LINES := [
	"The ring you made for Runa. You hid it up here, for the spring.",
	"Two words are cut on the inside: 'Every time.'",
	"She always wanted to see the sky from here.",
]


func _ready() -> void:
	prompt_text = "Examine"
	super()
	add_child(Art.make_light(Color(1.0, 0.85, 0.5), 70.0, 1.0))


func _interact(_player: Player) -> void:
	Game.flags["runa_ring"] = true
	get_tree().call_group("hud", "show_lines", LINES)


func _draw() -> void:  # pixel ring on a small stone
	draw_rect(Rect2(-9, -4, 18, 4), Color(0.3, 0.32, 0.4))
	var o := Vector2(0, roundf(-13 + sin(_t * 2.0) * 1.5))
	Art.glow(self, o, 20.0, Color(1.0, 0.8, 0.4, 0.5))
	var rows := ["...c...", "..ccc..", ".gg.gg.", "gg...gg", "g.....g", "gg...gg", ".ggggg."]
	var colors := {"g": Color(1.0, 0.8, 0.35), "c": Color(0.65, 0.95, 1.0)}
	for y in rows.size():
		for x in rows[y].length():
			if colors.has(rows[y][x]):
				draw_rect(Rect2(o + Vector2(x * 2 - 7, y * 2 - 7), Vector2(2, 2)), colors[rows[y][x]])
