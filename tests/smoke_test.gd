extends SceneTree
## Hızlı duman testi: sahneyi yükler, oyuncuyu sanal tuşlarla oynatır ve sonuçları yazdırır.
## Çalıştırma: Godot_console.exe --headless --path <proje> -s res://tests/smoke_test.gd

const LEDGE_TOP := Vector2(262, 293)  ## Yüksek platformun sağ ucu (oyuncu merkezi)

var _frame := 0
var _player: CharacterBody2D
var _start: Vector2
var _min_y := INF
var _failed := false
var _left_ledge_frame := -1
var _vy_before := 0.0


func _initialize() -> void:
	root.get_node("Game").start_room = "playground"
	var level: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)


func _physics_process(_delta: float) -> bool:
	_frame += 1
	if _player == null:
		_player = get_first_node_in_group("player") as CharacterBody2D
		return false

	var f := _frame
	if f >= 31 and f <= 100:
		_min_y = minf(_min_y, _player.global_position.y)

	# --- 1) Tam zıplama ---
	if f == 30:
		_check(_player.is_on_floor(), "oyuncu yere oturdu")
		_start = _player.global_position
		Input.action_press("jump")
	elif f == 61:
		Input.action_release("jump")
	# --- 2) Yerden zıpladıktan sonra havada tekrar basmak işe yaramamalı ---
	elif f == 62:
		Input.action_press("jump")
	elif f == 64:
		_check(_player.velocity.y > 0.0, "yerden zıpladıktan sonra havada ikinci zıplama YOK")
		Input.action_release("jump")
	elif f == 101:
		var h := _start.y - _min_y
		_check(h > 55.0 and h < 75.0, "tam zıplama yüksekliği %.1f px (hedef ~66)" % h)
	elif f == 120:
		_check(_player.is_on_floor(), "geri yere indi")
		_start = _player.global_position
		_min_y = INF
		Input.action_press("jump")
	elif f == 123:
		Input.action_release("jump")
	elif f > 123 and f < 141:
		_min_y = minf(_min_y, _player.global_position.y)
	elif f == 141:
		var h := _start.y - _min_y
		_check(h > 5.0 and h < 30.0, "kısa zıplama yüksekliği %.1f px (değişken zıplama)" % h)

	# --- 3) Kenardan zıplamadan düş, havada zıpla ---
	elif f == 170:
		_player.global_position = LEDGE_TOP
		_player.velocity = Vector2.ZERO
	elif f == 190:
		_check(_player.is_on_floor(), "yüksek platformun kenarına yerleşti")
		Input.action_press("move_right")
	elif f > 190 and f < 260:
		if _left_ledge_frame < 0 and not _player.is_on_floor():
			_left_ledge_frame = f
			Input.action_release("move_right")
		elif _left_ledge_frame > 0 and f == _left_ledge_frame + 10:
			# 10 kare = coyote süresinden (6 kare) sonra, hâlâ havada
			_check(not _player.is_on_floor(), "kenardan düşüyor (coyote süresi geçti)")
			Input.action_press("jump")
		elif _left_ledge_frame > 0 and f == _left_ledge_frame + 12:
			_check(_player.velocity.y < 0.0, "düşerken zıplama hakkını kullandı (vy=%.0f)" % _player.velocity.y)
			Input.action_release("jump")
		elif _left_ledge_frame > 0 and f == _left_ledge_frame + 30:
			_vy_before = _player.velocity.y
			Input.action_press("jump")
		elif _left_ledge_frame > 0 and f == _left_ledge_frame + 32:
			_check(_player.velocity.y > _vy_before, "hakkı bitti, ikinci kez zıplayamadı")
			Input.action_release("jump")

	# --- 4) Koşu ---
	elif f == 300:
		_check(_player.is_on_floor(), "yere indi")
		_player.global_position = Vector2(56, 389)
	elif f == 320:
		_start = _player.global_position
		Input.action_press("move_right")
	elif f == 360:
		_check(_player.global_position.x > _start.x + 40.0, "sağa koşuyor (x: %.0f -> %.0f)" % [_start.x, _player.global_position.x])
		Input.action_release("move_right")
	elif f == 400:
		_check(_player.is_on_floor(), "yerde duruyor")
		print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
		return true
	return false


func _check(ok: bool, msg: String) -> void:
	print(("  [OK]   " if ok else "  [HATA] ") + msg)
	if not ok:
		_failed = true
