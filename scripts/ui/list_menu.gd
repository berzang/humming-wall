class_name ListMenu
extends CanvasLayer
## Dikey liste menüsü (market ve vagon durağı kullanır). Açıkken oyun durur.
## Öğeler: {"text": String, "right": String, "enabled": bool, "note": String}
## İsteğe bağlı: "cols": [String...] sağda eşit genişlikte sütunlar (başlıkları: header).
## İsteğe bağlı: "icon": eşya kimliği (Icons.item), "owned": true ise ikonun üstüne yeşil tik konur.

signal chosen(index: int)
signal closed
signal adjusted(index: int, step: int)  ## Sağ / sol basıldı (ses ayarı)

const Icons := preload("res://scripts/art/icons.gd")
const COLOR_GOLD := Color(0.96, 0.84, 0.5)
const COLOR_TEXT := Color(0.9, 0.9, 0.94)
const COLOR_DISABLED := Color(0.45, 0.45, 0.5)

var _items: Array = []
var _index := 0
var _title: Label
var _subtitle: Label
var _list: VBoxContainer
var _note: Label
var _message: Label
var _footer: Label
var _msg_tween: Tween
var _capture := Callable()  ## Doluysa bir sonraki tuş/düğme basışı buna gönderilir (tuş atama)
var _footer_text := ""      ## InputSetup.fmt şablonu
var _held := 0.0            ## Kolda yön basılı tutulma süresi
var header: Array = []      ## Sütun başlıkları (boşsa gösterilmez)


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.09, 0.96)
	sb.border_color = COLOR_GOLD.darkened(0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(320, 0)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	_title = _label(18, COLOR_GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title)
	_subtitle = _label(10, Color(0.7, 0.7, 0.76))
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_subtitle)
	vb.add_child(HSeparator.new())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	vb.add_child(_list)
	vb.add_child(HSeparator.new())
	_note = _label(10, Color(0.75, 0.78, 0.85))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(290, 14)
	vb.add_child(_note)
	_message = _label(10, Color.WHITE)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.modulate.a = 0.0
	vb.add_child(_message)
	_footer = _label(8, Color(0.55, 0.55, 0.6))
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_footer)
	InputSetup.device_changed.connect(func() -> void: _footer.text = InputSetup.fmt(_footer_text))


## Kolda yön basılı tutulunca liste kaymaya devam etsin (klavyede bunu tuş tekrarı yapar).
func _process(delta: float) -> void:
	var dir: int = InputSetup.pad_held_dir() if visible and not _capture.is_valid() else 0
	if dir == 0:
		_held = 0.0
		return
	_held += delta
	if _held >= 0.45:
		_held -= 0.11
		_move(dir)


func open(title: String, subtitle: String, items: Array, footer: String) -> void:
	_title.text = title
	_subtitle.text = subtitle
	_footer_text = footer
	_footer.text = InputSetup.fmt(footer)
	_message.modulate.a = 0.0
	_index = 0
	set_items(items)
	for i in _items.size():
		if _items[i]["enabled"]:
			_index = i
			break
	_refresh()
	visible = true
	get_tree().paused = true


func close() -> void:
	if not visible:
		return
	_capture = Callable()
	visible = false
	get_tree().paused = false
	closed.emit()


func set_items(items: Array) -> void:
	_items = items
	_index = clampi(_index, 0, maxi(_items.size() - 1, 0))
	_refresh()


func set_subtitle(text: String) -> void:
	_subtitle.text = text


func show_message(text: String, color: Color, hold := 1.4) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	if _msg_tween:
		_msg_tween.kill()
	_message.modulate.a = 1.0
	_msg_tween = create_tween()
	_msg_tween.tween_interval(hold)
	_msg_tween.tween_property(_message, "modulate:a", 0.0, 0.5)


func _refresh() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		child.queue_free()
	# Sütunlu liste (Kontroller) uzundur: ekrana sığsın diye satırlar sıkı
	var compact := not header.is_empty()
	var font_size := 10 if compact else 12
	_list.add_theme_constant_override("separation", 1 if compact else 3)
	if compact:
		var head := HBoxContainer.new()
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(gap)
		for text: String in header:
			head.add_child(_column(text, Color(0.6, 0.62, 0.7)))
		_list.add_child(head)
	for i in _items.size():
		var item: Dictionary = _items[i]
		var row := HBoxContainer.new()
		var selected := i == _index
		var color := COLOR_DISABLED
		if item["enabled"]:
			color = COLOR_GOLD if selected else COLOR_TEXT
		var left := _label(font_size, color)
		left.text = str(item["text"])
		var mark := _label(font_size, color)
		mark.text = "›" if selected else ""
		mark.custom_minimum_size = Vector2(8, 0)
		row.add_child(mark)
		if item.has("icon"):
			var icon := Control.new()
			icon.custom_minimum_size = Vector2(22, 20)
			icon.draw.connect(func() -> void:
				Icons.item(icon, item["icon"], Vector2(9, icon.size.y * 0.5))
				if item.get("owned", false):
					Icons.check(icon, Vector2(3, icon.size.y * 0.5 + 5))
			)
			row.add_child(icon)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(left)
		var right := _label(font_size - 1, color.darkened(0.1) if item["enabled"] else COLOR_DISABLED)
		right.text = str(item.get("right", ""))
		row.add_child(right)
		for text: String in item.get("cols", []):
			row.add_child(_column(text, right.get_theme_color("font_color")))
		_list.add_child(row)
	_note.text = str(_items[_index].get("note", "")) if _items.size() > 0 else ""


func _column(text: String, color: Color) -> Label:
	var c := _label(10, color)
	c.text = text
	c.custom_minimum_size = Vector2(92, 0)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return c


## Bir sonraki klavye tuşunu ya da kol düğmesini yakalar ve callback(olay) çağırır.
## Esc / Start ile iptal edilirse callback(null).
func capture_input(callback: Callable) -> void:
	_capture = callback


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _capture.is_valid():
		var key: bool = event is InputEventKey and event.pressed and not event.echo
		var pad: int = InputSetup.pad_code_of(event)
		if key or pad >= 0:
			var cb := _capture
			_capture = Callable()
			var cancelled: bool = pad == JOY_BUTTON_START or (key and KEY_ESCAPE in [event.physical_keycode, event.keycode])
			cb.call(null if cancelled else event)
		get_viewport().set_input_as_handled()
		return
	var dir: int = InputSetup.menu_dir(event)
	if dir != 0:
		_move(dir)
	elif InputSetup.pressed(event, "move_left", true):
		adjusted.emit(_index, -1)
	elif InputSetup.pressed(event, "move_right", true):
		adjusted.emit(_index, 1)
	elif InputSetup.menu_accept(event):
		Sound.play("menu")
		if _items.size() > 0:
			if _items[_index]["enabled"]:
				chosen.emit(_index)
			else:
				show_message("Bu seçilemez.", Color(1, 0.5, 0.5))
	elif InputSetup.menu_cancel(event) or InputSetup.pressed(event, "map"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _move(step: int) -> void:
	if _items.is_empty():
		return
	_index = wrapi(_index + step, 0, _items.size())
	Sound.play("menu")
	_refresh()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
