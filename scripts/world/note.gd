extends Interactable
## Something to look at. kind: "table", "picture", "dress", "bed" (also heals), "fire", "shoe", "glove", "arch", "tracks", "grave", "coffin".

const Brazier := preload("res://scripts/world/brazier.gd")

const PICTURES := {
	"table": preload("res://assets/props/table.png"), "ledger": preload("res://assets/props/ledger.png"), "shoe": preload("res://assets/props/shoe.png"),
	"glove": preload("res://assets/props/glove.png"), "arch": preload("res://assets/props/wedding_arch.png"), "grave": preload("res://assets/props/grave.png"), "coffin": preload("res://assets/props/coffin.png"),
}
const FIRE := preload("res://assets/props/campfire.png")
const HARES := preload("res://assets/props/hares.png")

var kind := "table"
var lines: Array = []


func _ready() -> void:
	prompt_text = "Rest" if kind == "bed" else "Look"
	super()
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "fire":
		light_mask = 2  # its own light would bleach the flame
		var light := Art.make_light(Color(1.0, 0.7, 0.36), 130.0, 1.1)
		light.position = Vector2(0, -12)
		add_child(light)


func _interact(_player: Player) -> void:
	if kind == "bed":
		Game.heal_full()
		Sound.play("heal")
	get_tree().call_group("world", "listen", "" if RoomDB.WORLD.has((get_parent() as Room).id) else "Runa's house", lines)


func _draw() -> void:
	if PICTURES.has(kind):
		var picture: Texture2D = PICTURES[kind]
		draw_texture(picture, Vector2(-int(picture.get_width() * 0.5), 1 - picture.get_height()))
		if kind in ["table", "ledger"]:
			Art.glow(self, {"table": Vector2(14, -29), "ledger": Vector2(-19, -29)}[kind], 30.0, Color(1.0, 0.7, 0.35, 0.45 + 0.05 * sin(_t * 9.0)))
		return
	if kind == "fire":
		draw_texture_rect_region(FIRE, Rect2(-24, -42, 48, 44), Rect2(int(_t * 9.0) % 4 * 48, 0, 48, 44))
		draw_texture(HARES, Vector2(20, -33))
		return
	var wood := Color(0.42, 0.28, 0.18)
	match kind:
		"picture":
			draw_rect(Rect2(-12, -52, 24, 28), wood)
			draw_rect(Rect2(-10, -50, 20, 24), Color(0.3, 0.36, 0.42))
			draw_rect(Rect2(-4, -46, 8, 8), Color(0.9, 0.76, 0.66))
			draw_rect(Rect2(-5, -48, 10, 4), Color(0.72, 0.62, 0.56))
			draw_rect(Rect2(-7, -38, 14, 12), Color(0.48, 0.3, 0.36))
		"dress":
			var cloth := Color(0.95, 0.93, 0.98)
			draw_rect(Rect2(-1, -44, 2, 44), wood)
			draw_rect(Rect2(-6, -40, 12, 14), cloth)
			for i in 6:
				draw_rect(Rect2(-7 - i, -26 + i * 4, 14 + i * 2, 4), cloth.darkened(0.03 * i))
			draw_rect(Rect2(-6, -28, 12, 2), Color(0.78, 0.3, 0.28))
		"bed":
			draw_rect(Rect2(-30, -20, 4, 20), wood)
			draw_rect(Rect2(26, -14, 4, 14), wood)
			draw_rect(Rect2(-27, -11, 54, 7), Color(0.32, 0.5, 0.5))
			draw_rect(Rect2(-27, -14, 14, 5), Color(0.94, 0.92, 0.86))
			draw_rect(Rect2(-13, -12, 40, 3), Color(0.42, 0.62, 0.6))
		"tracks":
			for i in 11:
				draw_rect(Rect2(-60 + i * 11, 1 + i % 2, 8, 2), Color(0.1, 0.06, 0.08, 0.85))
				draw_rect(Rect2(-56 + i * 11, 6 - i % 2, 8, 2), Color(0.1, 0.06, 0.08, 0.7))
		"scratches":
			for i in 9:
				draw_rect(Rect2(-14 + i * 3 + (i / 5) * 3, -34 + i % 2, 1, 9), Color(0.66, 0.62, 0.6, 0.8))
			for i in 3:
				draw_rect(Rect2(-14, -21 + i * 4, 28 - i * 5, 1), Color(0.6, 0.56, 0.55, 0.7))
