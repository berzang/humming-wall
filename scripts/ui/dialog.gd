extends CanvasLayer
## Konuşma kutusu: ekranın ortasında (konuşanı kapatmadan) isim ve harf harf yazılan metin. Açıkken oyun durur.
## Zıpla / Enter / etkileşim: yazıyı tamamla, sonra sıradaki satıra geç. Esc: konuşmayı geç.

signal finished

const PANEL := Rect2(90, 140, 460, 74)
const LETTERS_PER_SEC := 48.0

var _lines: Array = []
var _index := 0
var _shown := 0.0
var _t := 0.0
var _name: Label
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
	_name = Label.new()
	_name.position = PANEL.position + Vector2(16, 6)
	_name.add_theme_font_size_override("font_size", 13)
	_name.add_theme_color_override("font_color", Color(0.96, 0.84, 0.5))
	add_child(_name)
	_text = Label.new()
	_text.position = PANEL.position + Vector2(16, 26)
	_text.size = Vector2(PANEL.size.x - 32, 40)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 11)
	add_child(_text)


## Satırlar yazı ya da [konuşan, yazı] olabilir (birden fazla kişi konuşuyorsa).
func open(speaker: String, lines: Array) -> void:
	_lines = lines
	_index = 0
	_name.text = speaker
	_show_line()
	visible = true
	get_tree().paused = true


func _show_line() -> void:
	var line: Variant = _lines[_index]
	if line is Array:
		_name.text = line[0]
		_text.text = line[1]
	else:
		_text.text = line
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
	elif InputSetup.menu_accept(event) or InputSetup.pressed(event, "interact"):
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
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.05, 0.08, 0.94)
	box.border_color = Color(0.72, 0.63, 0.38)
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	_canvas.draw_style_box(box, PANEL)
	if _shown >= _text.text.length():
		_canvas.draw_string(ThemeDB.fallback_font, PANEL.end - Vector2(96, 7), InputSetup.fmt("{buyut}: devam"),
				HORIZONTAL_ALIGNMENT_RIGHT, 84, 8, Color(1, 1, 1, 0.45 + 0.25 * sin(_t * 5.0)))
