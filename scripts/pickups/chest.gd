extends CharacterBody2D  # hareket etmez; CharacterBody olması kılıcın algılaması için
## Hazine sandığı: kılıçla 3 kez vurunca açılır ve altın saçar. Bir kez açılır (Game'de saklanır).
## Oyuncu içinden geçebilir; sadece kılıç onu "görür" (düşman katmanında).

const GoldCoinScript := preload("res://scripts/pickups/gold_coin.gd")
const CLOSED := preload("res://assets/props/chest.png")
const OPEN := preload("res://assets/props/chest_open.png")
const LAYER_ENEMY := 4
const HITS_NEEDED := 3

var key := ""
var gold_inside := 15
var opened := false
var _hits := 0
var _shake := 0.0
var _glow: PointLight2D


func _ready() -> void:
	collision_layer = LAYER_ENEMY
	collision_mask = 0
	opened = Game.opened_chests.has(key)
	if opened:
		collision_layer = 0
	if not opened:
		_glow = Art.make_light(Color(1.0, 0.85, 0.4), 60.0, 0.45)
		add_child(_glow)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 12)
	cs.shape = shape
	add_child(cs)


func take_hit(_damage: int, _dir: Vector2) -> void:
	if opened:
		return
	_hits += 1
	_shake = 0.15
	Sound.play("hit")
	if _hits >= HITS_NEEDED:
		_open()


func _open() -> void:
	opened = true
	Sound.play("door")
	Game.opened_chests[key] = true
	if _glow:
		create_tween().tween_property(_glow, "energy", 0.0, 0.6)
	collision_layer = 0
	for i in gold_inside:
		var coin: RigidBody2D = GoldCoinScript.new()
		coin.position = position + Vector2(randf_range(-5, 5), -8)
		coin.linear_velocity = Vector2(randf_range(-110, 110), randf_range(-300, -170))
		get_parent().call_deferred("add_child", coin)


func _process(delta: float) -> void:
	_shake = maxf(_shake - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var off := Vector2(roundf(randf_range(-1.5, 1.5)), 0) if _shake > 0.0 else Vector2.ZERO
	draw_texture(OPEN if opened else CLOSED, Vector2(-16, -21) + off)
