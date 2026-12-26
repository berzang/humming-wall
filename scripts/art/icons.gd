extends RefCounted
## Small pictures of the HUD and the shop (drawn by tools/ui_art.py). p: the middle of the picture.

const GREEN := Color(0.35, 0.95, 0.45)
const HEART := preload("res://assets/ui/icon_heart.png")
const HEART_EMPTY := preload("res://assets/ui/icon_heart_empty.png")
const COIN := preload("res://assets/ui/icon_coin.png")
const ARROW := preload("res://assets/ui/icon_arrow.png")
const ARROW_EMPTY := preload("res://assets/ui/icon_arrow_empty.png")
const MEDALLION := preload("res://assets/ui/icon_medallion.png")
const ITEMS := {
	"potion": preload("res://assets/ui/icon_potion.png"), "sharp_sword": preload("res://assets/ui/icon_sharp_sword.png"),
	"long_sword": preload("res://assets/ui/icon_long_sword.png"), "heart_1": preload("res://assets/ui/icon_heart_1.png"),
	"heart_2": preload("res://assets/ui/icon_heart_2.png"), "crystal_sword": preload("res://assets/ui/icon_crystal_sword.png"),
}


static func put(c: CanvasItem, picture: Texture2D, p: Vector2, color := Color.WHITE) -> void:
	c.draw_texture(picture, (p - picture.get_size() * 0.5).round(), color)


## Something Lenny sells.
static func item(c: CanvasItem, id: String, p: Vector2) -> void:
	put(c, ITEMS[id], p)


static func check(c: CanvasItem, p: Vector2, s := 1.0) -> void:
	var pts := PackedVector2Array([p + Vector2(-3, 0) * s, p + Vector2(-0.8, 2.4) * s, p + Vector2(3.4, -2.8) * s])
	c.draw_polyline(pts, Color(0.02, 0.1, 0.04), 3.4 * s)
	c.draw_polyline(pts, GREEN, 1.7 * s)
