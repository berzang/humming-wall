class_name Ride
extends Node2D
## The ride to the sea. Lives inside the "ride" room and runs it:
##   - the player is on the horse: she runs by herself, the player only jumps and strikes (player.gd, "riding")
##   - a wall of darkness follows. It is a little slower than the horse, but it does not stop at obstacles.
##   - falling or being caught costs one heart and goes back to the last checkpoint
##   - the ride ends at the sea

const SPEED := 255.0           ## Speed of the horse
const DARK_SPEED := 226.0      ## Speed of the darkness
const DARK_START := 172.0      ## How far behind it starts: its edge is visible on the left
const CHECKPOINT_GAP := 55     ## Tiles between two checkpoints
const TILE := 16

var mine := false     ## The escape out of the falling mine (new story): rocks follow instead of the darkness
var _player: Player
var _room: Room
var _dark_x := -400.0
var _checkpoint := Vector2.ZERO
var _next_check := 0
var _busy := false
var _t := 0.0


func _ready() -> void:
	z_index = 8
	_room = get_parent() as Room


func begin(player: Player) -> void:
	_player = player
	_checkpoint = player.global_position
	_next_check = CHECKPOINT_GAP
	_dark_x = player.global_position.x - DARK_START
	player.start_riding(SPEED)
	Sound.music("ride")


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _player == null or _busy or _player.is_dead() or not _player.is_physics_processing():
		return
	_dark_x += DARK_SPEED * delta
	_dark_x = maxf(_dark_x, _player.global_position.x - DARK_START)  # never too far away to be felt
	var x := _player.global_position.x
	if x > _next_check * TILE and _player.is_on_floor() and _road_is_clear():
		_checkpoint = _player.global_position
		_next_check += CHECKPOINT_GAP
	if x > (_room.w - 14) * TILE:
		_busy = true
		get_tree().call_group("world", "finish_ride")
	elif _player.global_position.y > _room.h * TILE + 8 or _dark_x > x - 14.0:
		_go_back()


## A checkpoint needs flat road in front of it, so the horse can get going again.
func _road_is_clear() -> bool:
	var at := Vector2i((_player.global_position + Vector2(0, 8)) / TILE)
	for i in range(-1, 11):
		if not Room.is_solid(_room.cell(at.x + i, at.y + 1)) or Room.is_solid(_room.cell(at.x + i, at.y)) \
				or _room.cell(at.x + i, at.y) == "^":
			return false
	return true


## Lost the race: one heart less, back to the last checkpoint.
func _go_back() -> void:
	_busy = true
	_player.global_position.y = minf(_player.global_position.y, _room.h * TILE)
	_player.ride_hit()
	if _player.is_dead():
		return
	await get_tree().create_timer(0.25).timeout
	if not is_instance_valid(_player) or _player.is_dead():
		return
	_player.velocity = Vector2.ZERO
	_player.global_position = _checkpoint
	_player.reset_physics_interpolation()
	_player.camera.reset_smoothing()
	_dark_x = _checkpoint.x - DARK_START
	_busy = false


## The darkness: a black wall with a blocky, moving edge.
func _draw() -> void:
	var height := _room.h * TILE
	if mine:
		_draw_mine(height)
		return
	var shore := (_room.w - 12) * TILE
	for i in 12:  # the sea, with the light of the moon on it
		var y := 20 * TILE + i * 8
		draw_rect(Rect2(shore, y, 900, 8), Color(0.07, 0.1, 0.26).lerp(Color(0.02, 0.02, 0.1), i / 12.0))
		draw_rect(Rect2(shore + 30 + roundf(sin(_t * 1.5 + i) * 8.0), y + 2, 60 - i * 3, 2), Color(1.0, 0.6, 0.85, 0.5))
	draw_rect(Rect2(_dark_x - 900.0, -100, 880, height + 200), Color(0.02, 0.0, 0.04))
	for i in int(height / 8.0) + 1:
		var reach := roundf((sin(_t * 5.0 + i * 0.7) + sin(_t * 3.1 + i * 1.9)) * 5.0) * 2.0
		draw_rect(Rect2(_dark_x - 24.0, i * 8, 18 + reach, 8), Color(0.02, 0.0, 0.04))
		draw_rect(Rect2(_dark_x - 6.0 + reach, i * 8, 6, 8), Color(0.42, 0.14, 0.62, 0.85))
		draw_rect(Rect2(_dark_x + reach, i * 8, 4, 8), Color(0.8, 0.4, 1.0, 0.45))


## The mine falls in: rocks and splinters of crystal, and at the end of the road the light of the moon.
func _draw_mine(height: float) -> void:
	var out := (_room.w - 30) * TILE
	for i in 10:
		draw_rect(Rect2(out + i * 48, -20, 900, height + 40), Color(0.62, 0.72, 0.95, 0.045))
	for x in range(maxi(int(_dark_x / TILE), 0), mini(int(_dark_x / TILE) + 60, _room.w)):  # the pits are deep and black
		if not Room.is_solid(_room.cell(x, 20)):
			for k in 4:
				draw_rect(Rect2(x * TILE, (20 + k) * TILE, TILE, TILE), Color(0.0, 0.0, 0.02, 0.55 + k * 0.15))
	for i in 26:  # stones that fall from the roof in front of him
		var fall := fmod(_t * (0.55 + Art.hash01(i, 1, 3) * 0.4) + Art.hash01(i, 2, 3), 1.0)
		var x := _player.global_position.x - 260.0 + fmod(Art.hash01(i, 3, 3) * 900.0 - _t * 90.0 + 9000.0, 900.0) if _player else 0.0
		var size := roundf(2.0 + Art.hash01(i, 4, 3) * 4.0) * 2.0
		if x < out:
			draw_rect(Rect2(roundf(x), 96.0 + fall * 230.0, size, size), Color(0.36, 0.62, 0.84, 0.8) if i % 4 == 0 else Color(0.16, 0.18, 0.26, 0.9))
	draw_rect(Rect2(_dark_x - 900.0, -100, 886, height + 200), Color(0.05, 0.06, 0.1))
	for i in int(height / 14.0) + 1:
		var beat := floorf(_t * 9.0 + i * 0.37)
		var reach := Art.hash01(i, int(beat) % 97, 5) * 20.0
		var size := 16.0 + Art.hash01(i, 7, 5) * 12.0
		var at := Vector2(roundf(_dark_x - 24.0 + reach), i * 14.0 - 6.0)
		draw_rect(Rect2(at, Vector2(size, size)), Color(0.13, 0.15, 0.22))
		draw_rect(Rect2(at, Vector2(size, 3)), Color(0.28, 0.32, 0.44))
		if i % 3 == 0:
			draw_rect(Rect2(at + Vector2(size - 5, 4), Vector2(6, 9)), Color(0.42, 0.78, 1.0))
