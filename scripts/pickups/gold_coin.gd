extends RigidBody2D
## Altın parası: sekerek yere düşer, oyuncu dokununca toplanır.

const COIN := preload("res://assets/ui/icon_coin.png")
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_COIN := 8
const PICKUP_DELAY := 0.35  ## Fırladıktan hemen sonra toplanmasın

var value := 1
var _age := 0.0
var _pickup: Area2D


func _ready() -> void:
	add_to_group("coin")
	collision_layer = LAYER_COIN
	collision_mask = LAYER_WORLD
	lock_rotation = true
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.45
	mat.friction = 0.9
	physics_material_override = mat

	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 3.5
	cs.shape = shape
	add_child(cs)

	_pickup = Area2D.new()
	_pickup.collision_layer = 0
	_pickup.collision_mask = LAYER_PLAYER
	_pickup.monitorable = false
	var ps := CollisionShape2D.new()
	var pshape := CircleShape2D.new()
	pshape.radius = 10.0
	ps.shape = pshape
	_pickup.add_child(ps)
	add_child(_pickup)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if _age < PICKUP_DELAY:
		return
	for body in _pickup.get_overlapping_bodies():
		if body is Player:
			_collect()
			return


func _collect() -> void:
	Game.add_gold(value)
	Sound.coin()
	var spark := CPUParticles2D.new()
	spark.position = position
	spark.one_shot = true
	spark.amount = 6
	spark.lifetime = 0.3
	spark.explosiveness = 1.0
	spark.spread = 180.0
	spark.initial_velocity_min = 20.0
	spark.initial_velocity_max = 50.0
	spark.gravity = Vector2.ZERO
	spark.color = Color(1.0, 0.9, 0.4)
	spark.emitting = true
	spark.finished.connect(spark.queue_free)
	get_parent().add_child(spark)
	queue_free()


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_circle(Vector2.ZERO, 7.0, Color(1.0, 0.8, 0.3, 0.1))
	var wide := maxf(roundf(absf(cos(_age * 5.0)) * 9.0), 3.0)  # it turns: wide, narrow, wide
	draw_texture_rect(COIN, Rect2(-wide * 0.5, -4.5, wide, 9.0), false)
