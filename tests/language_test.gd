extends SceneTree
## Both languages: every text of the rooms and the people has a Turkish line, the values fit, and nothing is too long
## for the dialogue box. Usage: godot --headless --path <project> -s res://tests/language_test.gd

const FLAGS := ["tobin_crystal", "freed:mila", "wall:graveyard", "talked:marta", "talked:bram"]

var _failed := false
var _seen := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := root.get_node("Game")
	var lang: GDScript = load("res://scripts/story/lang.gd")
	var turkish: Dictionary = load("res://scripts/story/turkish.gd").TEXT
	var people: GDScript = load("res://scripts/story/people.gd")
	var rooms: Dictionary = load("res://scripts/world/rooms.gd").WORLD

	# --- the same number of values and keys in both languages ---
	var marks := RegEx.create_from_string("%0?\\d*[sd]|\\{[a-z_]+\\}")
	var bad := []
	for text: String in turkish:
		var a := marks.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string())
		var b := marks.search_all(turkish[text]).map(func(m: RegExMatch) -> String: return m.get_string())
		if "{" in text:
			a.sort()
			b.sort()
		if a != b:
			bad.append(text)
	_check(bad.is_empty(), "values fit in both languages %s" % [bad])

	# --- everything that is written in the rooms ---
	for id: String in rooms:
		var d: Dictionary = rooms[id]
		_need(d["name"])
		_need(d.get("gate_text", ""))
		for line: String in d.get("story", []):
			_need(line)
		for entry: Array in d.get("thoughts", []) + d.get("hints", []) + d.get("signs", []):
			_need(entry[2])
		for note: Array in d.get("notes", []):
			for line: String in note[3]:
				_need(line, true)
		for door: String in d.get("closed", {}):
			_need(d["closed"][door][1])

	# --- everything people say, whatever has happened ---
	for mask in 1 << FLAGS.size():
		for who in ["marta", "healer", "mila", "smith", "fiddler", "archer", "bram"]:
			for i in FLAGS.size():
				if mask & (1 << i):
					game.flags[FLAGS[i]] = true
				else:
					game.flags.erase(FLAGS[i])
			for line: Variant in people.lines(who) + people.freed_lines(who):
				_need(line[1] if line is Array else line, true)
	for all in [false, true]:
		for who: String in people.TAKEN:
			_need(people.TAKEN[who])
			if all:
				game.flags["freed:" + who] = true
		for line: Array in people.last_words():
			_need(line[1], true)
	for line: String in people.LENNY_FIRST:
		_need(line, true)
	for item: Dictionary in game.SHOP_ITEMS:
		_need(item["name"])
		_need(item["desc"])

	# --- the long talks and the cutscenes ---
	var world_script: GDScript = load("res://scripts/world/world.gd")
	for line: Array in world_script.ESCAPE_TALK + world_script.FREE_TALK + load("res://scripts/enemies/god_king.gd").FIRST_WORDS + people.vows():
		_need(line[1], true)
	for entry: Array in [["world/tobin.gd", "\\[\"\\w*\", \"(.*)\"\\]", true], ["cutscene/intro.gd", "_say\\(\"(.*?)\"", false],
			["cutscene/intro.gd", "_speech\\(\\w+, \"(.*?)\"", false], ["enemies/god_king.gd", "_say\\(\"(.*?)\"", false], ["world/cage.gd", "\"scene_line\", \"(.*?)\"", false]]:
		var found := RegEx.create_from_string(entry[1]).search_all(FileAccess.get_file_as_string("res://scripts/" + entry[0]))
		_check(not found.is_empty(), "talks in %s" % entry[0])
		for m in found:
			_need(m.get_string(1), entry[2])

	# --- every text that the code asks for ---
	var call := RegEx.create_from_string("Lang\\.t\\(\"((?:[^\"\\\\]|\\\\.)*)\"")
	for file in _files("res://scripts"):
		for m in call.search_all(FileAccess.get_file_as_string(file)):
			_need(m.get_string(1).c_unescape())
	var missing := _seen.keys().filter(func(t: String) -> bool: return not turkish.has(t))
	for t: String in missing:
		print("  no Turkish: ", t)
	_check(missing.is_empty(), "%d texts have a Turkish line" % _seen.size())

	# --- length: two lines of the dialogue box ---
	var font: Font = ThemeDB.fallback_font
	var long := []
	for text: String in _seen:
		if _seen[text]:
			for words: String in [text, turkish.get(text, text)]:
				if font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, 436, 15).y > font.get_height(15) * 2.0 + 2.0:
					long.append(words)
	_check(long.is_empty(), "nothing is longer than two lines %s" % [long])

	# --- switching ---
	_check(lang.t("Go home") == "Go home", "English first")
	lang.switch()
	_check(lang.t("Go home") == "Eve dön" and lang._load() == "tr", "Turkish is chosen and remembered")
	lang.switch()
	_check(lang._load() == "en", "and back")
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _need(text: String, spoken := false) -> void:
	if text != "":
		_seen[text] = spoken or _seen.get(text, false)


func _files(folder: String) -> Array:
	var all := []
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			all.append(folder + "/" + f)
	for d in DirAccess.get_directories_at(folder):
		all += _files(folder + "/" + d)
	return all


func _check(ok: bool, msg: String) -> void:
	print("  [%s] %s" % ["OK" if ok else "HATA", msg])
	if not ok:
		_failed = true
