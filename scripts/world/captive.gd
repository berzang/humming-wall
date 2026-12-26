extends CharacterBody2D  # does not move; the sword finds bodies on the enemy layer
## Somebody from the town in a cell. Three strokes break the lock. Freed people go home (People, "freed:<id>").

const LAYER_ENEMY := 4
const HITS_NEEDED := 3

var who := ""
var _hits := 0
var _shake := 0.0
var _open := 0.0
var _sprite: AnimatedSprite2D


func _ready() -> void:
	collision_layer = LAYER_ENEMY
	collision_mask = 0
	z_index = -1
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(46, 44)
	cs.shape = shape
	cs.position = Vector2(0, -22)
	add_child(cs)
	var bars := StaticBody2D.new()  # monsters walk around the cage, not through it
	bars.collision_layer = Enemy.LAYER_CAGE
	bars.collision_mask = 0
	bars.add_child(cs.duplicate())
	add_child(bars)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://resources/anim/%s.tres" % People.picture(who))
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0, -_sprite.sprite_frames.get_frame_texture("idle", 0).get_height() * 0.5)
	_sprite.show_behind_parent = true
	add_child(_sprite)
	_sprite.play("idle")
	var light := Art.make_light(Color(1.0, 0.76, 0.45), 110.0, 1.0)
	light.position = Vector2(-6, -30)
	add_child(light)


func take_hit(_damage: int, _dir: Vector2) -> void:
	if _hits >= HITS_NEEDED:
		return
	_hits += 1
	_shake = 0.15
	Sound.play("block")
	if _hits < HITS_NEEDED:
		return
	collision_layer = 0
	Sound.play("door")
	Game.flags["freed:" + who] = true
	if who == "smith":  # his pick holds in the rock and breaks crystal
		Game.flags["pick"] = true
		Game.abilities["wall_grip"] = true
	if who == "archer":
		Game.refill_arrows()
	Game.save_game()
	create_tween().tween_property(self, "_open", 1.0, 0.5)
	await get_tree().create_timer(0.8).timeout
	get_tree().call_group("world", "say", People.freed_lines(who))
	await get_tree().create_timer(0.2, false).timeout  # goes on after the talk
	if who == "smith":
		get_tree().call_group("hud", "show_lines", ["Hob's Pick  -  it breaks crystal", Lang.t("Hold towards a wall to hang on it, press %s to jump off") % InputSetup.prompt("jump")])
	else:
		get_tree().call_group("hud", "show_toast", Lang.t("%s goes home. A lamp burns in the street again.") % People.speaker(who), 4.0)
	Sound.play("heal")
	_sprite.play("walk")
	_sprite.flip_h = true
	var t := create_tween().set_parallel()
	t.tween_property(_sprite, "position:x", -70.0, 1.8)
	t.tween_property(_sprite, "modulate:a", 0.0, 1.8)


func _process(delta: float) -> void:
	_shake = maxf(_shake - delta, 0.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and _hits < HITS_NEEDED:
		_sprite.flip_h = player.global_position.x < global_position.x
	queue_redraw()


func _draw() -> void:
	var iron := Color(0.38, 0.36, 0.43)
	var edge := Color(0.09, 0.07, 0.1)
	var o := Vector2(roundf(randf_range(-1.5, 1.5)), 0) if _shake > 0.0 else Vector2.ZERO
	draw_rect(Rect2(o + Vector2(-27, -58), Vector2(54, 5)), edge)
	draw_rect(Rect2(o + Vector2(-26, -57), Vector2(52, 3)), iron)
	draw_rect(Rect2(o + Vector2(-27, -3), Vector2(54, 3)), edge)
	for i in 7:  # the bars go up when the lock is broken
		var x := -25.0 + i * 8.0
		var height := 52.0 * (1.0 - _open)
		draw_rect(Rect2(o + Vector2(x - 1, -54), Vector2(4, height)), edge)
		draw_rect(Rect2(o + Vector2(x, -54), Vector2(2, height)), iron)
		draw_rect(Rect2(o + Vector2(x, -54), Vector2(1, height)), iron.lightened(0.35))
	if _hits < HITS_NEEDED:
		draw_rect(Rect2(o + Vector2(12, -32), Vector2(12, 12)), edge)
		draw_rect(Rect2(o + Vector2(13, -31), Vector2(10, 10)), Color(0.78, 0.57, 0.27))
		draw_rect(Rect2(o + Vector2(13, -31), Vector2(10, 2)), Color(0.95, 0.78, 0.45))
		draw_rect(Rect2(o + Vector2(17, -28), Vector2(2, 4)), edge)
		for i in _hits:
			draw_rect(Rect2(o + Vector2(14 + i * 5, -30), Vector2(1, 8)), edge)
