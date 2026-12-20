extends Node
## Tuş atamaları (autoload "InputSetup").
## Varsayılanlar ACTIONS sözlüğünde. Oyuncu Esc menüsünden değiştirdiklerini user://controls.cfg
## dosyasına kaydeder; oyun açılınca bu dosya yüklenir.

const SAVE_PATH := "user://controls.cfg"

## Varsayılan düzen (Hollow Knight tarzı): ok tuşları hareket, Z zıpla, X saldır, C atıl, Tab harita.
## Gamepad (Xbox düzeni): sol analog / D-pad, A zıpla, X saldır, RT atıl, LB harita, Start duraklat.
## Henüz olmayan yetenekler için ayrılan tuşlar: A (Focus/Cast), D (Dream Nail), F (Quick Cast),
## S (Super Dash), I (Envanter) — o yetenekler eklenince buraya yazılacak.
const ACTIONS := {
	"move_left":  {"keys": [KEY_LEFT],  "buttons": [JOY_BUTTON_DPAD_LEFT],  "axis": [JOY_AXIS_LEFT_X, -1.0]},
	"move_right": {"keys": [KEY_RIGHT], "buttons": [JOY_BUTTON_DPAD_RIGHT], "axis": [JOY_AXIS_LEFT_X, 1.0]},
	"move_up":    {"keys": [KEY_UP],    "buttons": [JOY_BUTTON_DPAD_UP],    "axis": [JOY_AXIS_LEFT_Y, -1.0]},
	"move_down":  {"keys": [KEY_DOWN],  "buttons": [JOY_BUTTON_DPAD_DOWN],  "axis": [JOY_AXIS_LEFT_Y, 1.0]},
	"jump":       {"keys": [KEY_Z],     "buttons": [JOY_BUTTON_A]},
	"attack":     {"keys": [KEY_X],     "buttons": [JOY_BUTTON_X]},
	"dash":       {"keys": [KEY_C],     "axis": [JOY_AXIS_TRIGGER_RIGHT, 1.0]},
	"potion":     {"keys": [KEY_V],     "buttons": [JOY_BUTTON_Y]},
	"interact":   {"keys": [KEY_UP],    "buttons": [JOY_BUTTON_DPAD_UP],    "axis": [JOY_AXIS_LEFT_Y, -1.0]},
	"map":        {"keys": [KEY_TAB],   "buttons": [JOY_BUTTON_LEFT_SHOULDER]},
	"quit":       {"keys": [KEY_ESCAPE], "buttons": [JOY_BUTTON_START]},
	"fullscreen": {"keys": [KEY_F11]},
}

## Ekranda gösterilen Türkçe tuş adları.
const KEY_NAMES := {
	KEY_UP: "Yukarı", KEY_DOWN: "Aşağı", KEY_LEFT: "Sol", KEY_RIGHT: "Sağ",
	KEY_SPACE: "Boşluk", KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_SHIFT: "Shift",
	KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_BACKSPACE: "Geri Silme",
}

## Esc menüsünde değiştirilebilen eylemler (sırasıyla) ve Türkçe adları.
const REBINDABLE := [
	["move_left", "Sola git"],
	["move_right", "Sağa git"],
	["move_up", "Yukarı (yukarı vuruş)"],
	["move_down", "Aşağı (aşağı vuruş)"],
	["jump", "Zıpla"],
	["attack", "Saldır"],
	["dash", "Gölge Atılımı"],
	["potion", "İksir iç"],
	["interact", "Etkileşim"],
	["map", "Harita"],
]

## Aynı tuşu paylaşabilen eylemler (yukarı ok hem yukarı bakar hem etkileşir).
const SHAREABLE := [["move_up", "interact"]]


func _enter_tree() -> void:
	_apply_defaults()
	_load_saved()


func _apply_defaults() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, 0.3)
		var def: Dictionary = ACTIONS[action]
		for key: Key in def.get("keys", []):
			_add_key(action, key)
		for button: JoyButton in def.get("buttons", []):
			var jb := InputEventJoypadButton.new()
			jb.button_index = button
			InputMap.action_add_event(action, jb)
		if def.has("axis"):
			var jm := InputEventJoypadMotion.new()
			jm.axis = def["axis"][0]
			jm.axis_value = def["axis"][1]
			InputMap.action_add_event(action, jm)


func _add_key(action: String, key: int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key as Key
	InputMap.action_add_event(action, ev)


func _clear_keys(action: String) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)


func label(action: String) -> String:
	for pair: Array in REBINDABLE:
		if pair[0] == action:
			return pair[1]
	return action


## Tuş kodunun ekranda görünen adı ("Yukarı", "Z", "Tab").
static func pretty(code: int) -> String:
	return KEY_NAMES.get(code, OS.get_keycode_string(code))


## Eylemin ilk klavye tuşunun adı (ipuçlarında gösterilir).
func key_name(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return pretty(ev.physical_keycode)
	return "?"


## Eylemin bütün klavye tuşları ("Sol / A").
func keys_text(action: String) -> String:
	var names := []
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			names.append(pretty(ev.physical_keycode))
	return " / ".join(names) if names.size() > 0 else "(yok)"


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
			if ev is InputEventKey and ev.physical_keycode == physical_key:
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


func save() -> void:
	var cfg := ConfigFile.new()
	for pair: Array in REBINDABLE:
		var codes := []
		for ev in InputMap.action_get_events(pair[0]):
			if ev is InputEventKey:
				codes.append(int(ev.physical_keycode))
		cfg.set_value("keys", pair[0], codes)
	cfg.save(SAVE_PATH)


func _load_saved() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for pair: Array in REBINDABLE:
		var action: String = pair[0]
		if cfg.has_section_key("keys", action):
			var codes: Array = cfg.get_value("keys", action, [])
			if codes.is_empty():
				continue
			_clear_keys(action)
			for code in codes:
				_add_key(action, int(code))


## F11: tam ekran <-> pencere
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		var full := DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
