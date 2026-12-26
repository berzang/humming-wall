extends Interactable
## The archery game in the old town: thirty seconds, straw targets, as many arrows as you like.
## Eight hits win a bigger quiver. After that every hit is worth a gold coin.

const TIME := 30.0
const SHOW := 2.6          ## Seconds a target stays
const TO_WIN := 8

var spots: Array = []      ## Places of the targets (pixels)

var _left := 0.0
var _score := 0
var _target: Node2D
var _last := -1


class Target:
	extends Node2D
	signal struck
	var age := 0.0

	func _ready() -> void:
		add_to_group("arrow_target")

	func arrow_area() -> Rect2:
		return Rect2(global_position - Vector2(11, 11), Vector2(22, 22))

	func arrow_hit(_arrow: Node2D) -> bool:
		remove_from_group("arrow_target")
		struck.emit()
		return true

	func _process(delta: float) -> void:
		age += delta
		scale = Vector2.ONE * minf(age * 7.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-1, -18, 2, 10), Color(0.5, 0.38, 0.26))
		for ring: Array in [[11, Color(0.45, 0.3, 0.2)], [10, Color(0.88, 0.8, 0.6)], [7, Color(0.75, 0.25, 0.22)], [4, Color(0.92, 0.86, 0.7)], [2, Color(0.75, 0.25, 0.22)]]:
			draw_colored_polygon(Art.ellipse(Vector2.ZERO, Vector2(ring[0], ring[0]), 10), ring[1])


func _ready() -> void:
	prompt_text = "Shoot at the targets"
	super()


func running() -> bool:
	return _left > 0.0


func _interact(_player: Player) -> void:
	if running():
		return
	_left = TIME
	_score = 0
	Game.endless_arrows = true
	get_tree().call_group("hud", "show_toast", "Thirty seconds. Hit %d targets!" % TO_WIN, 2.0)
	_next()


func _next() -> void:
	if is_instance_valid(_target):
		_target.queue_free()
	var i := randi() % spots.size()
	if i == _last:
		i = (i + 1) % spots.size()
	_last = i
	_target = Target.new()
	_target.position = spots[i] - position
	_target.struck.connect(_on_struck, CONNECT_ONE_SHOT)
	add_child(_target)


func _on_struck() -> void:
	_score += 1
	Sound.play("hit")
	_next.call_deferred()


func _process(delta: float) -> void:
	super(delta)
	if not running():
		return
	_prompt.modulate.a = 0.0
	_left -= delta
	if _left <= 0.0:
		_finish()
	elif is_instance_valid(_target) and _target.age > SHOW:
		_next()


func _exit_tree() -> void:
	Game.endless_arrows = false


func _finish() -> void:
	Game.endless_arrows = false
	if is_instance_valid(_target):
		_target.queue_free()
	var text := "%d hits. The old man laughs: 'Again, lad!'" % _score
	if _score >= TO_WIN and not Game.flags.has("big_quiver"):
		Game.flags["big_quiver"] = true
		Game.refill_arrows()
		text = "%d hits! You win a bigger quiver: %d arrows." % [_score, Game.max_arrows()]
		Sound.play("heal")
	elif _score > 0:
		Game.add_gold(_score)
		text = "%d hits. The town pays %d gold." % [_score, _score]
		Sound.play("coin")
	get_tree().call_group("hud", "show_toast", text, 3.5)


func _draw() -> void:
	var wood := Color(0.45, 0.31, 0.2)
	draw_rect(Rect2(-8, -26, 2, 26), wood)
	draw_rect(Rect2(7, -26, 2, 26), wood)
	draw_colored_polygon(Art.ellipse(Vector2(0, -20), Vector2(11, 11), 10), Color(0.88, 0.8, 0.6))
	draw_colored_polygon(Art.ellipse(Vector2(0, -20), Vector2(7, 7), 10), Color(0.75, 0.25, 0.22))
	draw_colored_polygon(Art.ellipse(Vector2(0, -20), Vector2(3, 3), 8), Color(0.92, 0.86, 0.7))
	if running():
		var font := ThemeDB.fallback_font
		var text := "%d   %d s" % [_score, ceili(_left)]
		draw_string_outline(font, Vector2(-60, -72), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 17, 5, UiStyle.INK)
		draw_string(font, Vector2(-60, -72), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 17, UiStyle.LAMP)
