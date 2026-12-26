extends CanvasLayer
## Konuşma kutusu: ekranın ortasında (konuşanı kapatmadan) isim ve harf harf yazılan metin. Açıkken oyun durur.
## Zıpla / Enter / etkileşim: yazıyı tamamla, sonra sıradaki satıra geç. Esc: konuşmayı geç.

signal finished

const PANEL := Rect2(84, 134, 472, 84)
const LETTERS_PER_SEC := 85.0

const NAME_SIZE := 23

var _lines: Array = []
var _index := 0
var _shown := 0.0
var _t := 0.0
var _name: RichTextLabel
var _text: Label
var _canvas: Control


func _init() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_box)
	add_child(_canvas)
	_name = UiStyle.rich_title(NAME_SIZE, 6)
	_name.position = PANEL.position + Vector2(18, 5)
	add_child(_name)
	_text = Label.new()
	_text.position = PANEL.position + Vector2(18, 33)
	_text.size = Vector2(PANEL.size.x - 36, 40)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 15)
	_text.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	add_child(_text)


## Satırlar yazı ya da [konuşan, yazı] olabilir (birden fazla kişi konuşuyorsa).
func open(speaker: String, lines: Array) -> void:
	_lines = lines
	_index = 0
	_show_name(speaker)
	_show_line()
	visible = true
	get_tree().paused = true


func _show_line() -> void:
	var line: Variant = _lines[_index]
	if line is Array:
		_show_name(line[0])
		_text.text = Lang.t(line[1])
	else:
		_text.text = Lang.t(line)
	_text.visible_characters = 0
	_shown = 0.0


func _close() -> void:
	visible = false
	get_tree().paused = false
	finished.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_shown += delta * LETTERS_PER_SEC
	_text.visible_characters = int(_shown) if _shown < _text.text.length() else -1
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if InputSetup.menu_cancel(event):
		_close()
	elif InputSetup.menu_accept(event) or InputSetup.click(event) or InputSetup.pressed(event, "interact"):
		if _shown < _text.text.length():
			_shown = 9999.0
		elif _index + 1 < _lines.size():
			_index += 1
			_show_line()
		else:
			_close()
	else:
		return
	get_viewport().set_input_as_handled()


func _draw_box() -> void:
	_canvas.draw_style_box(UiStyle.box(), PANEL)
	if _shown >= _text.text.length():
		_canvas.draw_string(ThemeDB.fallback_font, PANEL.end - Vector2(102, 11), InputSetup.fmt("{next}: next"),
				HORIZONTAL_ALIGNMENT_RIGHT, 84, 12, Color(1, 0.85, 0.6, 0.45 + 0.25 * sin(_t * 5.0)))


func _show_name(speaker: String) -> void:
	speaker = Lang.t(speaker)
	_name.text = UiStyle.title_text(speaker, NAME_SIZE)
	_name.position.y = PANEL.position.y + 5 - UiStyle.title_drop(speaker, NAME_SIZE)
