extends Area2D
## Gölge topu: düz gider; oyuncuya değerse hasar verir, duvara değerse söner.
## Kılıçla vurulursa yok olur (player.gd "projectile" grubunu kontrol eder).

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_HAZARD := 16  ## Kılıcın algılayabilmesi için
const LIFETIME := 4.0

var velocity := Vector2.ZERO
var tint := Color(0.7, 1.0, 0.4)  ## Parlaklık rengi (buz mermileri mavi)
var follow: Node2D = null  ## Turns towards this for the first 1.4 seconds (cultist.gd)
var _age := 0.0


func _ready() -> void:
	add_to_group("projectile")
	collision_layer = LAYER_HAZARD
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 4.0
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body_entered)
	add_child(Art.make_light(tint, 45.0, 1.0))


func _physics_process(delta: float) -> void:
	_age += delta
	if follow and is_instance_valid(follow) and _age < 1.4:
		var wanted := (follow.global_position - global_position).angle()
		velocity = Vector2.from_angle(rotate_toward(velocity.angle(), wanted, 1.5 * delta)) * velocity.length()
	position += velocity * delta
	if _age > LIFETIME:
		pop()
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		body.call("take_damage", 1, global_position)
		pop()
	elif body is StaticBody2D or body is TileMapLayer:
		pop()


## Söner (duvar, oyuncu ya da kılıç).
func pop() -> void:
	if is_queued_for_deletion():
		return
	var p := CPUParticles2D.new()
	p.position = position
	p.one_shot = true
	p.amount = 8
	p.lifetime = 0.3
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2.ZERO
	p.color = Color(tint, 0.8)
	p.emitting = true
	p.finished.connect(p.queue_free)
	get_parent().call_deferred("add_child", p)
	queue_free()


func _draw() -> void:
	var pulse := 1.0 + sin(_age * 18.0) * 0.15
	draw_circle(Vector2.ZERO, 6.5 * pulse, Color(tint, 0.18))
	draw_circle(Vector2.ZERO, 4.0, Color(0.25, 0.08, 0.25))
	draw_circle(Vector2.ZERO, 2.4 * pulse, tint)
