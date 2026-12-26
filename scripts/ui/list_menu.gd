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
const COLOR_GOLD := UiStyle.LAMP
const COLOR_TEXT := UiStyle.PARCHMENT
const COLOR_DISABLED := UiStyle.ASH

var _person: AnimatedSprite2D
var _rows: Array[Control] = []   ## The lines on the screen, for the mouse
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
	dim.color = Color(0.05, 0.01, 0.05, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.box(13))
	panel.custom_minimum_size = Vector2(320, 0)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)

	_title = _label(18, COLOR_GOLD)
	UiStyle.make_title(_title, 32)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title)
	_subtitle = _label(13, UiStyle.FADED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_subtitle)
	vb.add_child(_line())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	vb.add_child(_list)
	vb.add_child(_line())
	_note = _label(13, UiStyle.PARCHMENT.darkened(0.15))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(290, 14)
	vb.add_child(_note)
	_message = _label(13, Color.WHITE)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.modulate.a = 0.0
	_message.visible = false  # takes no space until there is something to say
	vb.add_child(_message)
	_footer = _label(12, UiStyle.FADED)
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
	_title.text = Lang.t(title)
	_subtitle.text = Lang.t(subtitle)
	_footer_text = footer
	_footer.text = InputSetup.fmt(footer)
	_message.modulate.a = 0.0
	_message.hide()
	_index = 0
	set_items(items)
	for i in _items.size():
		if _items[i]["enabled"]:
			_index = i
			break
	_refresh()
	visible = true
	get_tree().paused = true


## Somebody stands beside the menu, for example the trader.
func show_person(who: String) -> void:
	if _person == null:
		_person = AnimatedSprite2D.new()
		_person.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_person.scale = Vector2(4, 4)
		_person.position = Vector2(84, 268)
		add_child(_person)
	_person.sprite_frames = load("res://resources/anim/%s.tres" % who)
	_person.play("idle")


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


## Puts the mark on a line.
func select(index: int) -> void:
	_index = index
	_refresh()


func set_subtitle(text: String) -> void:
	_subtitle.text = Lang.t(text)


func show_message(text: String, color: Color, hold := 1.4) -> void:
	_message.text = Lang.t(text)
	_message.add_theme_color_override("font_color", color)
	if _msg_tween:
		_msg_tween.kill()
	_message.modulate.a = 1.0
	_message.visible = true
	_msg_tween = create_tween()
	_msg_tween.tween_interval(hold)
	_msg_tween.tween_property(_message, "modulate:a", 0.0, 0.5)
	_msg_tween.tween_callback(_message.hide)


func _refresh() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		child.queue_free()
	_rows.clear()
	# Sütunlu liste (Kontroller) uzundur: ekrana sığsın diye satırlar sıkı
	var compact := not header.is_empty()
	var font_size := 11 if compact else 15
	_list.add_theme_constant_override("separation", 1 if compact else 3)
	if compact:
		var head := HBoxContainer.new()
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(gap)
		for text: String in header:
			head.add_child(_column(text, UiStyle.FADED))
		_list.add_child(head)
	for i in _items.size():
		var item: Dictionary = _items[i]
		var row := HBoxContainer.new()
		var selected := i == _index
		var color := COLOR_DISABLED
		if item["enabled"]:
			color = COLOR_GOLD if selected else COLOR_TEXT
		var left := _label(font_size, color)
		left.text = Lang.t(str(item["text"]))
		var mark := _label(font_size, color)
		mark.text = "›" if selected else ""
		mark.custom_minimum_size = Vector2(8, 0)
		row.add_child(mark)
		if item.has("icon"):
			var icon := Control.new()
			icon.custom_minimum_size = Vector2(24, 20)
			icon.draw.connect(func() -> void:
				Icons.item(icon, item["icon"], Vector2(10, icon.size.y * 0.5))
				if item.get("owned", false):
					Icons.check(icon, Vector2(3, icon.size.y * 0.5 + 5))
			)
			row.add_child(icon)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(left)
		var right := _label(font_size - 1, color.darkened(0.1) if item["enabled"] else COLOR_DISABLED)
		right.text = Lang.t(str(item.get("right", "")))
		row.add_child(right)
		for text: String in item.get("cols", []):
			row.add_child(_column(text, right.get_theme_color("font_color")))
		_list.add_child(row)
		_rows.append(row)
	_note.text = Lang.t(str(_items[_index].get("note", ""))) if _items.size() > 0 else ""


func _column(text: String, color: Color) -> Label:
	var c := _label(11, color)
	c.text = Lang.t(text)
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
		var key: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)
		var pad: int = InputSetup.pad_code_of(event)
		if key or pad >= 0:
			var cb := _capture
			_capture = Callable()
			var cancelled: bool = pad == JOY_BUTTON_START or (event is InputEventKey and KEY_ESCAPE in [event.physical_keycode, event.keycode])
			cb.call(null if cancelled else event)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var row := _row_at(event.position)
		if row >= 0 and row != _index:
			_index = row
			_refresh()
		return
	if InputSetup.click(event):
		var row := _row_at(event.position)
		if row >= 0:
			_index = row
			var from_right: float = _list.get_global_rect().end.x - event.position.x
			if str(_items[row].get("right", "")).begins_with("‹") and from_right < 70.0:
				adjusted.emit(row, 1 if from_right < 35.0 else -1)
			else:
				_choose()
		if is_inside_tree():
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
		_choose()
	elif InputSetup.menu_cancel(event) or InputSetup.pressed(event, "map"):
		close()
	else:
		return
	if is_inside_tree():  # seçim sahneyi değiştirdiyse menü artık ağaçta değildir
		get_viewport().set_input_as_handled()


func _choose() -> void:
	Sound.play("menu")
	if _items.is_empty():
		return
	if _items[_index]["enabled"]:
		chosen.emit(_index)
	else:
		show_message("This cannot be selected.", Color(1, 0.5, 0.5))


## The row under the mouse (-1: none).
func _row_at(at: Vector2) -> int:
	for i in _rows.size():
		if is_instance_valid(_rows[i]) and _rows[i].get_global_rect().grow_individual(4, 1, 4, 2).has_point(at):
			return i
	return -1


func _move(step: int) -> void:
	if _items.is_empty():
		return
	_index = wrapi(_index + step, 0, _items.size())
	Sound.play("menu")
	_refresh()


## Thin bronze line between the parts of the menu.
func _line() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.57, 0.38, 0.24, 0.7)
	line.custom_minimum_size = Vector2(0, 1)
	return line


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
