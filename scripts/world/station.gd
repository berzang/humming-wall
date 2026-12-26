extends Interactable
## Vagon Durağı: hızlı seyahat noktası ve kayıt yeri.
## Etkileşince: ölünce dönülecek yer burası olur, oyun kaydedilir, seyahat menüsü açılır. Can DOLMAZ.

const WAGON := preload("res://assets/props/mine_wagon.png")

var room_id := ""


func _ready() -> void:
	prompt_text = "Wagon Station"
	zone_size = Vector2(56, 32)
	super()
	var lamp := Art.make_light(Color(1.0, 0.74, 0.42), 120.0, 0.5)
	lamp.position = Vector2(34, -38)
	add_child(lamp)


func _interact(_player: Player) -> void:
	Game.stations[room_id] = true
	Game.respawn_room = room_id
	Game.refill_arrows()
	Game.save_game()
	get_tree().call_group("world", "open_travel_menu", room_id)


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture(WAGON, Vector2(-42, -51))
	var flicker := 0.85 + sin(_t * 7.0) * 0.08 + sin(_t * 13.0) * 0.05
	Art.glow(self, Vector2(34, -38), 26.0 * flicker, Color(1.0, 0.72, 0.36, 0.5))
	Art.glow(self, Vector2(-8, -34), 16.0, Color(0.45, 0.8, 1.0, 0.18 + 0.06 * sin(_t * 1.7)))  # the crystal splinters
