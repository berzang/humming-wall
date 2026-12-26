extends Enemy
## Kırağı Tazısı: bekler, oyuncu yaklaşınca çömelip üstüne atlar.
## Isırık boşa giderse hemen bir kez daha atlar; canı azalınca dinlenmesi kısalır.

const GRAVITY := 900.0
const SIGHT := 165.0
const LEAP_UP := 300.0

enum S { WAIT, CROUCH, LEAP, REST }

var _state := S.WAIT
var _timer := 0.5
var _face := -1.0
var _leaps := 0      ## Üst üste kaç kez atladı


func _init() -> void:
	max_hp = 5
	gold_drop = 5
	contact_damage = 1
	knockback_strength = 150.0
	body_color = Color(0.2, 0.36, 0.46)
	eye_color = Color(1.0, 0.75, 0.35)


func _ready() -> void:
	super()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 15)
	cs.shape = shape
	add_child(cs)
	use_sprite("hound", Vector2(34, 47), 7.5, 1.0, Color(0.5, 0.85, 1.0, 0.55))


func _physics_process(delta: float) -> void:
	_tick(delta)
	if not _alive:
		return
	_timer -= delta
	velocity.y = minf(velocity.y + GRAVITY * delta, 420.0)
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	match _state:
		S.WAIT:
			velocity.x = _knock.x
			if absf(to.x) > 3.0:
				_face = signf(to.x)
			if _timer <= 0.0 and is_on_floor() and absf(to.x) < SIGHT and absf(to.y) < 70.0:
				_state = S.CROUCH
				_timer = 0.38
		S.CROUCH:
			velocity.x = _knock.x
			if _timer <= 0.0:
				_state = S.LEAP
				_timer = 0.12
				velocity = Vector2(clampf(to.x / (2.0 * LEAP_UP / GRAVITY), -230.0, 230.0), -LEAP_UP)
		S.LEAP:
			if _timer <= 0.0 and is_on_floor():
				_leaps += 1
				if _leaps < 2 and absf(to.x) < SIGHT:  # hemen ikinci atlayış
					_state = S.CROUCH
					_timer = 0.24
					_face = signf(to.x) if to.x != 0.0 else _face
				else:
					_leaps = 0
					_state = S.REST
					_timer = 0.75 if hp > 2 else 0.4
		S.REST:
			velocity.x = move_toward(velocity.x, _knock.x, 900.0 * delta)
			if _timer <= 0.0:
				_state = S.WAIT
				_timer = randf_range(0.1, 0.5)
	move_and_slide()
	play_anim({S.CROUCH: "crouch", S.LEAP: "leap", S.REST: "land"}.get(_state, "walk"))
	if _state == S.WAIT:
		_anim.speed_scale = 0.35  # yerinde ağır ağır soluklanır
	else:
		_anim.speed_scale = 1.0
	_update_anim(_face, 1.0 if _state == S.CROUCH else 0.0)
