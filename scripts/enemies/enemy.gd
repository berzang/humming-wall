class_name Enemy
extends CharacterBody2D
## Tüm düşmanların ortak kodu: can, vurulunca beyaz parlama ve geri itilme,
## ölünce altın düşürme. Hareket ve çizim alt sınıflarda (crawler.gd, flyer.gd).

const GoldCoinScript := preload("res://scripts/pickups/gold_coin.gd")

const BOSS_SHADER := preload("res://shaders/boss.gdshader")

const LAYER_WORLD := 1
const LAYER_ENEMY := 4
const LAYER_CAGE := 32         ## Cages with people in them: only monsters are stopped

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
var _anim: AnimatedSprite2D      ## Pixel art animation (set up by use_sprite)
var _anim_scale := 1.0


func _ready() -> void:
	if Game.easy() and max_hp > 2:
		max_hp = ceili(max_hp * 0.7)
	hp = max_hp
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_WORLD | LAYER_CAGE
	add_to_group("enemy")
	_t = randf() * 10.0
	# Karanlıkta parlayan gözler etrafını hafifçe aydınlatır
	var glow := Art.make_light(eye_color, 34.0, 0.9)
	add_child(glow)


## Gives the enemy an animated sprite. feet: where the feet are inside one frame. ground: the feet of the
## collision shape, relative to this node. outline: glowing edge colour (transparent = none).
func use_sprite(file: String, feet: Vector2, ground: float, size := 1.0, outline := Color.TRANSPARENT) -> void:
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = load("res://resources/anim/%s.tres" % file)
	_anim.centered = false
	_anim.offset = -feet
	_anim.position = Vector2(0, ground)
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim_scale = size
	var mat := ShaderMaterial.new()
	mat.shader = BOSS_SHADER
	mat.set_shader_parameter("outline", outline)
	mat.set_shader_parameter("lift", 0.12 if outline.a > 0.0 else 0.0)
	_anim.material = mat
	add_child(_anim)
	_anim.play(_anim.sprite_frames.get_animation_names()[0])


## Plays an animation unless it is already the current one.
func play_anim(anim: String) -> void:
	if _anim.animation != anim:
		_anim.play(anim)


## Turns the sprite and shows the white hit flash. warning: 0..1, blinks before an attack.
func _update_anim(face: float, warning := 0.0) -> void:
	_anim.scale = Vector2(face * _anim_scale, _anim_scale)
	var blink := warning * (0.2 + 0.25 * sin(_t * 40.0))
	(_anim.material as ShaderMaterial).set_shader_parameter("flash", 1.0 if _flash > 0.0 else blink)


## Is there floor in front of the feet? Walking enemies use it so they do not fall.
func ground_ahead(dir: float, reach := 12.0, down := 18.0) -> bool:
	var from := global_position + Vector2(dir * reach, 0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, down), LAYER_WORLD)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Hurts the player if they are inside the area. The area is written for facing right and mirrored for left.
func hurt_in_area(player: Player, area: Rect2, face: float) -> bool:
	if face < 0.0:
		area.position.x = -area.end.x
	var body := Rect2(player.global_position - Vector2(5, 11), Vector2(10, 22))
	if not Rect2(global_position + area.position, area.size).intersects(body):
		return false
	player.take_damage(1, global_position)
	return true


## Görüş kontrolü: menzilde mi ve araya duvar giriyor mu? (RayCast)
func can_see(target: Node2D, sight_range: float) -> bool:
	if global_position.distance_to(target.global_position) > sight_range:
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position, target.global_position, LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func is_alive() -> bool:
	return _alive


## Can the player not walk through it now? Fast attacks of bosses pass through him (see player.gd, _keep_apart).
func is_solid() -> bool:
	return _alive and collision_layer & LAYER_ENEMY != 0


## The body in room coordinates.
func body_box() -> Rect2:
	for child in get_children():
		if child is CollisionShape2D and child.shape:
			var box: Rect2 = child.shape.get_rect()
			return Rect2(child.global_position + box.position, box.size)
	return Rect2(global_position, Vector2.ZERO)


## A heavy lamp fell on it (chandelier.gd). Some enemies are dazed by that.
func crushed() -> void:
	pass


func take_hit(damage: int, dir: Vector2) -> void:
	if not _alive:
		return
	hp -= damage
	_flash = 0.12
	_on_hurt()
	_knock = dir.normalized() * knockback_strength
	if hp <= 0:
		_die()


## The strong strike of the player (player.gd, _update_power): it throws the enemy further back.
func power_hit(damage: int, dir: Vector2) -> void:
	take_hit(damage, dir)
	_knock *= 1.6


## A perfect block: the attack is broken and the enemy stands stunned. Bosses only lose a step.
func stun(seconds: float, dir: float) -> void:
	_flash = 0.12
	_knock = Vector2(dir * knockback_strength, 0)
	_on_hurt()
	if is_in_group("boss") or not is_physics_processing():
		return
	set_physics_process(false)
	if _anim:
		_anim.pause()
	var stars := Node2D.new()
	stars.position = Vector2(0, -30)
	stars.draw.connect(func() -> void:
		var t := Time.get_ticks_msec() / 160.0
		for i in 3:
			var at := Vector2(cos(t + i * TAU / 3.0) * 12.0, sin(t + i * TAU / 3.0) * 4.0).round()
			stars.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.86, 0.45)))
	add_child(stars)
	var t := create_tween()
	t.tween_method(func(_v: float) -> void: stars.queue_redraw(), 0.0, 1.0, seconds)
	t.tween_callback(func() -> void:
		stars.queue_free()
		if _anim:
			_anim.play()
		set_physics_process(true))


## Called every time a hit lands; some enemies react to it.
func _on_hurt() -> void:
	pass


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
	if _anim and _anim.sprite_frames.has_animation("death"):
		_leave_body(parent)
	queue_free()


## The death animation is played by a copy, so the enemy itself can be removed at once.
func _leave_body(parent: Node) -> void:
	var body := AnimatedSprite2D.new()
	body.sprite_frames = _anim.sprite_frames
	body.centered = false
	body.offset = _anim.offset
	body.position = position + _anim.position
	body.scale = _anim.scale
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.z_index = -1
	body.ready.connect(func() -> void:
		body.play("death")
		var t := body.create_tween()
		t.tween_interval(0.9)
		t.tween_property(body, "modulate:a", 0.0, 0.5)
		t.tween_callback(body.queue_free))
	parent.call_deferred("add_child", body)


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
