class_name Enemy
extends CharacterBody2D
## Tüm düşmanların ortak kodu: can, vurulunca beyaz parlama ve geri itilme,
## ölünce altın düşürme. Hareket ve çizim alt sınıflarda (crawler.gd, flyer.gd).

const GoldCoinScript := preload("res://scripts/pickups/gold_coin.gd")

const LAYER_WORLD := 1
const LAYER_ENEMY := 4

var max_hp := 3
var contact_damage := 1
var gold_drop := 3
var knockback_strength := 160.0
var body_color := Color(0.17, 0.12, 0.24)
var eye_color := Color(1.0, 0.45, 0.2)

var hp := 0
var _knock := Vector2.ZERO
var _flash := 0.0
var _t := 0.0
var _alive := true


func _ready() -> void:
	hp = max_hp
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_WORLD
	add_to_group("enemy")
	_t = randf() * 10.0
	# Karanlıkta parlayan gözler etrafını hafifçe aydınlatır
	var glow := Art.make_light(eye_color, 34.0, 0.9)
	add_child(glow)


## Görüş kontrolü: menzilde mi ve araya duvar giriyor mu? (RayCast)
func can_see(target: Node2D, sight_range: float) -> bool:
	if global_position.distance_to(target.global_position) > sight_range:
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position, target.global_position, LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func is_alive() -> bool:
	return _alive


func take_hit(damage: int, dir: Vector2) -> void:
	if not _alive:
		return
	hp -= damage
	_flash = 0.12
	_knock = dir.normalized() * knockback_strength
	if hp <= 0:
		_die()


## Alt sınıflar _physics_process başında çağırır.
func _tick(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _color(c: Color) -> Color:
	return Color(1, 1, 1, c.a) if _flash > 0.0 else c


func _die() -> void:
	_alive = false
	collision_layer = 0
	var parent := get_parent()
	for i in gold_drop:
		var coin: RigidBody2D = GoldCoinScript.new()
		coin.position = position + Vector2(randf_range(-4, 4), -6)
		coin.linear_velocity = Vector2(randf_range(-90, 90), randf_range(-230, -140))
		parent.call_deferred("add_child", coin)
	parent.call_deferred("add_child", _death_burst())
	queue_free()


func _death_burst() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = position
	p.one_shot = true
	p.amount = 16
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, -40)
	p.damping_min = 60.0
	p.damping_max = 100.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = body_color.lightened(0.3)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p
