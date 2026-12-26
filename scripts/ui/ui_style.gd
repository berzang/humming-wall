class_name UiStyle
extends RefCounted
## One look for every menu, box and sign: gothic pixel letters for titles, a wooden frame with metal corners,
## and the warm colours of Runa's lamps. The normal text font is set in the project settings (gui/theme/custom_font).

const TITLE_FONT := preload("res://assets/fonts/Jacquard12-Regular.ttf")
const FRAME := preload("res://assets/ui/frame.png")
const FRAME_SMALL := preload("res://assets/ui/frame_small.png")

const LAMP := Color(1.0, 0.8, 0.45)         ## Titles and the chosen line
const PARCHMENT := Color(0.93, 0.86, 0.75)  ## Normal text
const FADED := Color(0.64, 0.55, 0.5)       ## Hints and less important text
const ASH := Color(0.42, 0.36, 0.38)        ## Things that cannot be chosen
const INK := Color(0.09, 0.05, 0.08)        ## Outline


## Frame of the menus and the dialogue box.
static func box(margin := 14) -> StyleBoxTexture:
	return _frame(FRAME, 9, margin)


## Frame of small boxes (quest, tasks).
static func small_box(margin := 5) -> StyleBoxTexture:
	return _frame(FRAME_SMALL, 5, margin)


static func _frame(texture: Texture2D, border: int, margin: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = texture
	sb.set_texture_margin_all(border)
	sb.set_content_margin_all(margin)
	return sb


## The gothic capitals O and E look like V and C, so a large small letter takes their place: "Runa", not "Clara".
static func title_text(text: String, size: int) -> String:
	for letter: String in ["O", "E", "Ö"]:
		text = text.replace(letter, "[font_size=%d]%s[/font_size]" % [int(size * 1.45), letter.to_lower()])
	return text


## The large letters push the line down. Move the label up by this much, so every title stands on the same line.
static func title_drop(text: String, size: int) -> float:
	return TITLE_FONT.get_ascent(int(size * 1.45)) - TITLE_FONT.get_ascent(size) if text.contains("O") or text.contains("E") or text.contains("Ö") else 0.0


## A title that uses title_text().
static func rich_title(size: int, outline := 8) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("normal_font", TITLE_FONT)
	label.add_theme_font_size_override("normal_font_size", size)
	label.add_theme_color_override("default_color", LAMP)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", INK)
	return label


static func game_title(size: int) -> RichTextLabel:
	var label := rich_title(size)
	label.text = "[center]%s[/center]" % title_text(Lang.t("The Humming Wall"), size)
	return label


## Gothic letters with a dark edge. They are small for their size, so sizes are larger than for normal text.
static func make_title(label: Label, size: int, color := LAMP) -> void:
	label.add_theme_font_override("font", TITLE_FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", INK)
