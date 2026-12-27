extends Node
## Tuş ve kol (gamepad) atamaları (autoload "InputSetup").
## Varsayılanlar ACTIONS sözlüğünde. Oyuncu Esc menüsünden değiştirdiklerini user://controls.cfg
## dosyasına kaydeder; oyun açılınca bu dosya yüklenir.

## Son kullanılan cihaz değişti (klavye <-> kol): ekrandaki tuş adları yenilensin.
signal device_changed
## Oynanan kolun bağlantısı koptu.
signal pad_lost

const SAVE_PATH := "user://controls.cfg"

## Default keys: arrows walk, Z jumps, X strikes, C blocks (beside the sword, another finger), A bow, left Shift dashes.
## Gamepad (Xbox düzeni): sol analog / D-pad, A zıpla, X saldır, RT atıl, LB harita, Start duraklat.
## A: bow (RB). Free keys for later: D (Dream Nail), F (Quick Cast),
## S (Super Dash), I (Envanter) — o yetenekler eklenince buraya yazılacak.
const ACTIONS := {
	"move_left":  {"keys": [KEY_LEFT],  "buttons": [JOY_BUTTON_DPAD_LEFT],  "axis": [JOY_AXIS_LEFT_X, -1.0]},
	"move_right": {"keys": [KEY_RIGHT], "buttons": [JOY_BUTTON_DPAD_RIGHT], "axis": [JOY_AXIS_LEFT_X, 1.0]},
	"move_up":    {"keys": [KEY_UP],    "buttons": [JOY_BUTTON_DPAD_UP],    "axis": [JOY_AXIS_LEFT_Y, -1.0]},
	"move_down":  {"keys": [KEY_DOWN],  "buttons": [JOY_BUTTON_DPAD_DOWN],  "axis": [JOY_AXIS_LEFT_Y, 1.0]},
	"jump":       {"keys": [KEY_Z],     "buttons": [JOY_BUTTON_A]},
	"attack":     {"keys": [KEY_X],     "buttons": [JOY_BUTTON_X]},
	"bow":        {"keys": [KEY_A],     "buttons": [JOY_BUTTON_RIGHT_SHOULDER]},
	"block":      {"keys": [KEY_C],     "axis": [JOY_AXIS_TRIGGER_LEFT, 1.0]},
	"dash":       {"keys": [KEY_SHIFT],     "axis": [JOY_AXIS_TRIGGER_RIGHT, 1.0]},
	"potion":     {"keys": [KEY_V],     "buttons": [JOY_BUTTON_Y]},
	"interact":   {"keys": [KEY_UP],    "buttons": [JOY_BUTTON_DPAD_UP],    "axis": [JOY_AXIS_LEFT_Y, -1.0]},
	"map":        {"keys": [KEY_TAB],   "buttons": [JOY_BUTTON_LEFT_SHOULDER]},
	"quit":       {"keys": [KEY_ESCAPE], "buttons": [JOY_BUTTON_START]},
	"fullscreen": {"keys": [KEY_F11]},
}

## Two layouts for the keyboard. "keys": the keys above. "mouse": walk with WASD, fight and aim with the mouse.
const MOUSE := 1 << 26   ## Codes from here on are mouse buttons
const MOUSE_LAYOUT := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE], "attack": [MOUSE + MOUSE_BUTTON_LEFT], "bow": [MOUSE + MOUSE_BUTTON_RIGHT], "block": [KEY_Q],
	"dash": [KEY_SHIFT], "potion": [KEY_R], "interact": [KEY_E], "map": [KEY_TAB], "quit": [KEY_ESCAPE], "fullscreen": [KEY_F11],
}
const LAYOUT_NAMES := {"mouse": "Keyboard + mouse", "keys": "Keyboard only"}
const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Wheel click",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}

var layout := "keys"
var test_mouse := Vector2.INF  ## Tests: a place in the world the mouse points to
var _crosshair := false      ## Is the crosshair shown instead of the arrow?

## Ekranda gösterilen Türkçe tuş adları.
const KEY_NAMES := {
	KEY_UP: "Up", KEY_DOWN: "Down", KEY_LEFT: "Left", KEY_RIGHT: "Right",
	KEY_SPACE: "Space", KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_SHIFT: "Shift",
	KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_BACKSPACE: "Backspace",
}

## Esc menüsünde değiştirilebilen eylemler (sırasıyla) ve Türkçe adları.
const REBINDABLE := [
	["move_left", "Move left"],
	["move_right", "Move right"],
	["move_up", "Up (strike up)"],
	["move_down", "Down (strike down)"],
	["jump", "Jump"],
	["attack", "Sword (hold: strong strike)"],
	["bow", "Bow (hold: strong shot)"],
	["block", "Block (hold)"],
	["dash", "Shadow Dash"],
	["potion", "Drink potion"],
	["interact", "Interact"],
	["map", "Map"],
]

## Kolda değiştirilebilen eylemler. Hareket hep sol çubuk + yön tuşlarındadır, Start hep menüdür.
const PAD_REBINDABLE := ["jump", "attack", "bow", "block", "dash", "potion", "interact", "map"]

## Kol atamaları tek sayıyla tutulur: düğme = düğme numarası, tetik = PAD_AXIS + eksen numarası.
const PAD_AXIS := 100
const PAD_DPAD := {
	JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_DOWN: "Down",
	JOY_BUTTON_DPAD_LEFT: "Left", JOY_BUTTON_DPAD_RIGHT: "Right",
}
## Düğme adları: [Xbox, PlayStation, Nintendo]
const PAD_NAMES := {
	JOY_BUTTON_A: ["A", "Cross", "B"],
	JOY_BUTTON_B: ["B", "Circle", "A"],
	JOY_BUTTON_X: ["X", "Square", "Y"],
	JOY_BUTTON_Y: ["Y", "Triangle", "X"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1", "L"],
	JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1", "R"],
	JOY_BUTTON_LEFT_STICK: ["LS", "L3", "LS"],
	JOY_BUTTON_RIGHT_STICK: ["RS", "R3", "RS"],
	JOY_BUTTON_BACK: ["View", "Create", "-"],
	JOY_BUTTON_START: ["Start", "Options", "+"],
	PAD_AXIS + JOY_AXIS_TRIGGER_LEFT: ["LT", "L2", "ZL"],
	PAD_AXIS + JOY_AXIS_TRIGGER_RIGHT: ["RT", "R2", "ZR"],
}
## Atama yer değiştirirken boşta kalan eyleme verilecek düğmeler (sırayla denenir).
const PAD_SPARE := [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER, PAD_AXIS + JOY_AXIS_TRIGGER_LEFT,
	JOY_BUTTON_BACK, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK,
	JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, PAD_AXIS + JOY_AXIS_TRIGGER_RIGHT]

var using_pad := false       ## Son basılan tuş koldan mı geldi?
var _pad_device := -1
var _axis_dir := {}          ## Çubuk/tetik şu an hangi yönde basılı (eksen -> -1, 0, 1)
var _axis_edge := false      ## Şu anki olay çubuğun/tetiğin yeni basıldığı an mı?

## Aynı tuşu paylaşabilen eylemler (yukarı ok hem yukarı bakar hem etkileşir).
const SHAREABLE := [["move_up", "interact"]]


func _enter_tree() -> void:
	_apply_defaults()
	_load_saved()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# window_input bütün _input fonksiyonlarından önce gelir; menüler olayı tüketse de cihazı görürüz.
	get_tree().root.window_input.connect(_watch_device)
	Input.joy_connection_changed.connect(_on_joy_connection)


func _apply_defaults() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		# Çubukta yukarı/aşağı daha kararlı itme ister: koşarken yanlışlıkla yukarı vurulmasın.
		InputMap.add_action(action, 0.5 if action in ["move_up", "move_down", "interact"] else 0.3)
		var def: Dictionary = ACTIONS[action]
		for key: int in (MOUSE_LAYOUT[action] if layout == "mouse" else def.get("keys", [])):
			_add_key(action, key)
		for button: JoyButton in def.get("buttons", []):
			var jb := InputEventJoypadButton.new()
			jb.device = -1  # bağlı bütün kollar
			jb.button_index = button
			InputMap.action_add_event(action, jb)
		if def.has("axis"):
			var jm := InputEventJoypadMotion.new()
			jm.device = -1
			jm.axis = def["axis"][0]
			jm.axis_value = def["axis"][1]
			InputMap.action_add_event(action, jm)


func _add_key(action: String, key: int) -> void:
	if key >= MOUSE:
		var click := InputEventMouseButton.new()
		click.button_index = (key - MOUSE) as MouseButton
		InputMap.action_add_event(action, click)
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = key as Key
	InputMap.action_add_event(action, ev)


func _clear_keys(action: String) -> void:
	for ev in InputMap.action_get_events(action):
		if code_of(ev) > 0:
			InputMap.action_erase_event(action, ev)


## The code of a key or a mouse button (0: something else).
static func code_of(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode != 0 else event.keycode
	return MOUSE + event.button_index if event is InputEventMouseButton else 0


## Does the bow aim at the mouse?
func mouse_aim() -> bool:
	return layout == "mouse" and not using_pad


func set_layout(new_layout: String) -> void:
	layout = new_layout
	_apply_defaults()
	save()


## A crosshair while playing with the mouse, the normal arrow in menus.
func _process(_delta: float) -> void:
	var playing := mouse_aim() and not get_tree().paused and get_tree().get_first_node_in_group("player") != null
	if playing == _crosshair or DisplayServer.get_name() == "headless":
		return
	_crosshair = playing
	if not playing:
		Input.set_custom_mouse_cursor(null)
		return
	var im := Image.create(33, 33, false, Image.FORMAT_RGBA8)
	for part: Array in [[Rect2i(13, 0, 7, 12), Color(0.09, 0.05, 0.08)], [Rect2i(13, 21, 7, 12), Color(0.09, 0.05, 0.08)], [Rect2i(0, 13, 12, 7), Color(0.09, 0.05, 0.08)],
			[Rect2i(21, 13, 12, 7), Color(0.09, 0.05, 0.08)], [Rect2i(15, 2, 3, 8), UiStyle.LAMP], [Rect2i(15, 23, 3, 8), UiStyle.LAMP],
			[Rect2i(2, 15, 8, 3), UiStyle.LAMP], [Rect2i(23, 15, 8, 3), UiStyle.LAMP], [Rect2i(15, 15, 3, 3), Color.WHITE]]:
		im.fill_rect(part[0], part[1])
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(im), Input.CURSOR_ARROW, Vector2(16, 16))


func label(action: String) -> String:
	for pair: Array in REBINDABLE:
		if pair[0] == action:
			return Lang.t(pair[1])
	return action


## Tuş kodunun ekranda görünen adı ("Yukarı", "Z", "Tab").
static func pretty(code: int) -> String:
	if code >= MOUSE:
		return Lang.t(MOUSE_NAMES.get(code - MOUSE, Lang.t("Mouse %d") % (code - MOUSE)))
	return Lang.t(KEY_NAMES.get(code, OS.get_keycode_string(code)))


## Eylemin ilk klavye tuşunun adı (ipuçlarında gösterilir).
func key_name(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if code_of(ev) > 0:
			return pretty(code_of(ev))
	return "?"


## Eylemin bütün klavye tuşları ("Sol / A").
func keys_text(action: String) -> String:
	var names := []
	for ev in InputMap.action_get_events(action):
		if code_of(ev) > 0:
			names.append(pretty(code_of(ev)))
	return " / ".join(names) if names.size() > 0 else Lang.t("(none)")


func _can_share(a: String, b: String) -> bool:
	for pair: Array in SHAREABLE:
		if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
			return true
	return false


## Eylemin klavye tuşunu değiştirir. Tuş başka bir eylemdeyse oradan alınır;
## alındığı eylemin adını döndürür (yoksa "").
func rebind(action: String, physical_key: int) -> String:
	var taken := ""
	for other: String in ACTIONS:
		if other == action or _can_share(action, other):
			continue
		for ev in InputMap.action_get_events(other):
			if code_of(ev) == physical_key:
				InputMap.action_erase_event(other, ev)
				taken = other
	_clear_keys(action)
	_add_key(action, physical_key)
	save()
	return taken


func reset_defaults() -> void:
	_apply_defaults()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if layout != "keys":
		save()  # the chosen layout stays


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("layout", "name", layout)
	for pair: Array in REBINDABLE:
		var codes := []
		for ev in InputMap.action_get_events(pair[0]):
			if code_of(ev) > 0:
				codes.append(code_of(ev))
		cfg.set_value("keys", pair[0], codes)
	for action: String in PAD_REBINDABLE:
		cfg.set_value("pad", action, pad_code(action))
	cfg.save(SAVE_PATH)


func _load_saved() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	layout = cfg.get_value("layout", "name", "keys")  # settings from before the mouse layout
	_apply_defaults()
	for pair: Array in REBINDABLE:
		var action: String = pair[0]
		if cfg.has_section_key("keys", action):
			var codes: Array = cfg.get_value("keys", action, [])
			if codes.is_empty():
				continue
			_clear_keys(action)
			for code in codes:
				_add_key(action, int(code))
	for action: String in PAD_REBINDABLE:
		var pad: int = cfg.get_value("pad", action, -1)
		if pad >= 0:
			_set_pad(action, pad)
	for action: String in ["bow", "block"]:
		if not cfg.has_section_key("keys", action):
			_find_place(action)


## Settings saved before this action existed may already use its key or button.
func _find_place(new_action: String) -> void:
	var used := []
	for action: String in ACTIONS:
		if action != new_action:
			for ev in InputMap.action_get_events(action):
				used.append(code_of(ev))
	for key: int in [KEY_A, KEY_S, KEY_D, KEY_F, KEY_Q, KEY_G]:
		if not used.has(key):
			_clear_keys(new_action)
			_add_key(new_action, key)
			break
	if PAD_REBINDABLE.any(func(a: String) -> bool: return a != new_action and pad_code(a) == pad_code(new_action)):
		_set_pad(new_action, _spare_pad())


# ------------------------------------------------------------------ Kol (gamepad)

func _is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


func _watch_device(event: InputEvent) -> void:
	_axis_edge = false
	if event is InputEventJoypadMotion:
		var old: int = _axis_dir.get(event.axis, 0)
		var now := old
		if absf(event.axis_value) >= 0.55:
			now = int(signf(event.axis_value))
		elif absf(event.axis_value) < 0.35:
			now = 0
		_axis_dir[event.axis] = now
		_axis_edge = now != old and now != 0
		if _axis_edge:
			_set_device(true, event.device)
	elif event is InputEventJoypadButton:
		if event.pressed:
			_set_device(true, event.device)
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_set_device(false, _pad_device)


func _set_device(pad: bool, device: int) -> void:
	if pad == using_pad and device == _pad_device:
		return
	using_pad = pad
	_pad_device = device
	device_changed.emit()


func _on_joy_connection(device: int, connected: bool) -> void:
	if not connected:
		_axis_dir.clear()
		if using_pad and device == _pad_device:
			using_pad = false
			_pad_device = -1
			pad_lost.emit()
	device_changed.emit()


## Bağlı kolun adı (yoksa "").
func pad_label() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return ""
	return Input.get_joy_name(_pad_device if _pad_device in pads else pads[0])


## Düğme adlarının düzeni: 0 = Xbox, 1 = PlayStation, 2 = Nintendo
static func pad_style(joy_name: String) -> int:
	var n := joy_name.to_lower()
	if n.contains("xbox") or n.contains("xinput"):
		return 0
	for word in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"]:
		if n.contains(word):
			return 1
	if n == "wireless controller":  # PS4 kolunun kendi bildirdiği ad
		return 1
	for word in ["nintendo", "switch", "joy-con"]:
		if n.contains(word):
			return 2
	return 0


func pad_pretty(code: int) -> String:
	if PAD_DPAD.has(code):
		return "D-pad " + Lang.t(PAD_DPAD[code])
	if PAD_NAMES.has(code):
		return Lang.t(PAD_NAMES[code][pad_style(pad_label())])
	return Lang.t("Button %d") % code if code >= 0 else Lang.t("(none)")


## Eylemin koldaki ataması (-1: yok).
func pad_code(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton:
			return ev.button_index
		if ev is InputEventJoypadMotion and ev.axis >= JOY_AXIS_TRIGGER_LEFT:
			return PAD_AXIS + ev.axis
	return -1


## Olaydaki kol düğmesinin ya da yeni çekilen tetiğin kodu (-1: hiçbiri).
func pad_code_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index
	if event is InputEventJoypadMotion and _axis_edge and event.axis >= JOY_AXIS_TRIGGER_LEFT:
		return PAD_AXIS + event.axis
	return -1


func _set_pad(action: String, code: int) -> void:
	for ev in InputMap.action_get_events(action):
		if _is_pad(ev):
			InputMap.action_erase_event(action, ev)
	if code < PAD_AXIS:
		var jb := InputEventJoypadButton.new()
		jb.device = -1
		jb.button_index = code as JoyButton
		InputMap.action_add_event(action, jb)
	if code >= PAD_AXIS or code == JOY_BUTTON_DPAD_UP:  # D-pad yukarı, sol çubuk yukarıyla birlikte gelir
		var jm := InputEventJoypadMotion.new()
		jm.device = -1
		jm.axis = (code - PAD_AXIS if code >= PAD_AXIS else int(JOY_AXIS_LEFT_Y)) as JoyAxis
		jm.axis_value = 1.0 if code >= PAD_AXIS else -1.0
		InputMap.action_add_event(action, jm)


## Yön tuşları harekete ayrılmıştır; sadece "Etkileşim" D-pad yukarıya dönebilir.
func pad_allowed(action: String, code: int) -> bool:
	return not PAD_DPAD.has(code) or (action == "interact" and code == JOY_BUTTON_DPAD_UP)


## Eylemin kol düğmesini değiştirir. Düğme başka eylemdeyse ikisi yer değiştirir
## (hiçbir eylem düğmesiz kalmaz); etkilenen eylemin adını döndürür (yoksa "").
func rebind_pad(action: String, code: int) -> String:
	var old := pad_code(action)
	var swapped := ""
	for other: String in PAD_REBINDABLE:
		if other != action and pad_code(other) == code:
			swapped = other
	_set_pad(action, code)
	if swapped != "":
		_set_pad(swapped, old if old >= 0 and pad_allowed(swapped, old) else _spare_pad())
	save()
	return swapped


func _spare_pad() -> int:
	var used := PAD_REBINDABLE.map(func(a: String) -> int: return pad_code(a))
	for code: int in PAD_SPARE:
		if not used.has(code):
			return code
	return JOY_BUTTON_B


# ------------------------------------------------------------------ Menüler ve ekrandaki tuş adları

## event.is_action_pressed gibi, ama çubuk/tetik basılı tutulurken her titreşimde yeniden tetiklenmez.
func pressed(event: InputEvent, action: String, echo := false) -> bool:
	if event is InputEventJoypadMotion and not _axis_edge:
		return false
	return event.is_action_pressed(action, echo)


## Menülerde kol düğmeleri sabittir (oyundaki atamalar değişse de): A onay, B geri.
func _pad_button(event: InputEvent, button: JoyButton) -> bool:
	return event is InputEventJoypadButton and event.pressed and event.button_index == button


func menu_dir(event: InputEvent) -> int:
	if pressed(event, "move_up", true) or pressed(event, "ui_up", true):
		return -1
	if pressed(event, "move_down", true) or pressed(event, "ui_down", true):
		return 1
	return 0


## Kolda şu an basılı tutulan dikey yön (uzun listelerde kaymaya devam etmek için).
func pad_held_dir() -> int:
	if not using_pad:
		return 0
	if Input.is_joy_button_pressed(_pad_device, JOY_BUTTON_DPAD_UP):
		return -1
	if Input.is_joy_button_pressed(_pad_device, JOY_BUTTON_DPAD_DOWN):
		return 1
	return _axis_dir.get(JOY_AXIS_LEFT_Y, 0)


## A left click: goes on in talks and stories. Menus look at the row under the mouse themselves.
func click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


func menu_accept(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return false
	if _is_pad(event):
		return _pad_button(event, JOY_BUTTON_A)
	return event.is_action_pressed("jump") or event.is_action_pressed("ui_accept") or event.is_action_pressed("attack")


func menu_cancel(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if _is_pad(event):
		return _pad_button(event, JOY_BUTTON_B) or _pad_button(event, JOY_BUTTON_START)
	return event.is_action_pressed("quit") or event.is_action_pressed("ui_cancel")


## Eylemin ipuçlarında gösterilecek adı: son kullanılan cihaza göre klavye tuşu ya da kol düğmesi.
func prompt(action: String) -> String:
	if not using_pad:
		return key_name(action)
	var code := pad_code(action)
	return Lang.t(PAD_DPAD[code]) if PAD_DPAD.has(code) else pad_pretty(code)


## Metindeki {ok}, {geri}, {menu} ve {eylem_adı} yerlerine o anki cihazın tuş adlarını koyar.
func fmt(text: String) -> String:
	var names := {
		"ok": pad_pretty(JOY_BUTTON_A) if using_pad else key_name("jump") + "/Enter",
		"geri": pad_pretty(JOY_BUTTON_B) if using_pad else "Esc",
		"menu": pad_pretty(JOY_BUTTON_START) if using_pad else "Esc",
		"buyut": pad_pretty(JOY_BUTTON_A) if using_pad else (Lang.t("Wheel up") if layout == "mouse" else key_name("jump")),
		"kucult": pad_pretty(JOY_BUTTON_X) if using_pad else (Lang.t("Wheel down") if layout == "mouse" else key_name("attack")),
		"next": pad_pretty(JOY_BUTTON_A) if using_pad else (Lang.t("Click") if layout == "mouse" else key_name("jump")),
	}
	for action: String in ACTIONS:
		names[action] = prompt(action)
	return Lang.t(text).format(names)


## F11: tam ekran <-> pencere
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		var full := DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
