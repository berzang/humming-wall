class_name Lang
extends RefCounted
## The two languages of the game. Every text is written in English in the code; Lang.t() gives the text in the
## chosen language. The Turkish texts are in turkish.gd. Sentences with a value: Lang.t("%d gold") % gold

const SAVE_PATH := "user://language.cfg"
const NAMES := {"en": "English", "tr": "Türkçe"}

static var language := _load()


static func t(text: String) -> String:
	if language == "en" or text == "":
		return text
	return Turkish.TEXT.get(text, text)


static func switch() -> void:
	language = "tr" if language == "en" else "en"
	var cfg := ConfigFile.new()
	cfg.set_value("language", "name", language)
	cfg.save(SAVE_PATH)


static func _load() -> String:
	var cfg := ConfigFile.new()
	var saved: String = cfg.get_value("language", "name", "en") if cfg.load(SAVE_PATH) == OK else "en"
	return saved if NAMES.has(saved) else "en"
