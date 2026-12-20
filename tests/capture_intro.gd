extends SceneTree
## Giriş sahnesini oynatır ve belirli anlarda ekran görüntüsü kaydeder (görsel kontrol için).
## Çalıştırma: Godot.exe --path <proje> -s res://tests/capture_intro.gd -- <çıktı_klasörü>

const SPEED := 2.0
const SHOTS := [2.5, 7.5, 11.5, 14.5, 16.8, 18.6, 21.5, 27.0, 32.5, 35.5]
const PRESS_AT := 33.0

var _t := 0.0
var _next := 0
var _pressed := false
var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	Engine.time_scale = SPEED
	if not InputMap.has_action("jump"):
		root.add_child(load("res://scripts/input_setup.gd").new())
	change_scene_to_file("res://scenes/intro.tscn")


func _process(delta: float) -> bool:
	_t += delta
	if not _pressed and _t >= PRESS_AT:
		_pressed = true
		var ev := InputEventAction.new()
		ev.action = "jump"
		ev.pressed = true
		Input.parse_input_event(ev)
	if _next < SHOTS.size() and _t >= SHOTS[_next]:
		var img := root.get_texture().get_image()
		var path := "%s/intro_%02d_%04.1fs.png" % [_out, _next, SHOTS[_next]]
		img.save_png(path)
		print("kaydedildi: ", path)
		_next += 1
	return _next >= SHOTS.size()
