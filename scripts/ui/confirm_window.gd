class_name ConfirmWindow
extends Control
## 정말 할지 묻는 작은 창. 떠 있는 동안 게임은 멈춘다. 처음 고른 것은 늘 [취소]라 G·Enter를 빨리 눌러도 바로 넘어가지 않고, Esc = 취소.
## 부르는 법: ConfirmWindow.ask(get_tree(), ["큰 글자", "작은 글자"], tr("CONFIRM_GO"), 예_함수, 취소_함수)

const GOLD := Color(0.95, 0.82, 0.5)

var _buttons: Array[Button] = []
var _selected: int = 0
var _opened_frame: int = -1
var _on_yes: Callable
var _on_no: Callable


static func ask(tree: SceneTree, lines: Array[String], yes_text: String, on_yes: Callable, on_no: Callable = Callable()) -> ConfirmWindow:
	var layer := CanvasLayer.new()
	layer.layer = 40  # HUD 위, 화면 전환 막(50) 아래
	var win := ConfirmWindow.new()
	win._on_yes = on_yes
	win._on_no = on_no
	layer.add_child(win)
	tree.current_scene.add_child(layer)
	win._fill(lines, yes_text)
	return win


func _init() -> void:
	add_to_group("pause_window")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _fill(lines: Array[String], yes_text: String) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 820
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(20, 24, 44, 245)
	style.border_color = Color(0.88, 0.75, 0.44)
	style.set_border_width_all(3)
	style.set_content_margin_all(44)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	for i in lines.size():
		var l := Label.new()
		l.text = lines[i]
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 32 if i == 0 else 26)
		l.add_theme_color_override("font_color", Color(1, 0.96, 0.9) if i == 0 else GOLD)
		box.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	_button(row, tr("CONFIRM_CANCEL"), _close.bind(false))
	_button(row, yes_text, _close.bind(true))
	_select(0)
	_opened_frame = Engine.get_process_frames()
	UiSfx.play("menu_open")
	UiSfx.watch(self)
	get_tree().paused = true


func _button(row: Control, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(220, 60)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(on_press)
	var i := _buttons.size()
	b.mouse_entered.connect(func(): _select(i))
	row.add_child(b)
	_buttons.append(b)


func _select(i: int) -> void:
	if _selected != wrapi(i, 0, _buttons.size()) and Engine.get_process_frames() != _opened_frame:
		UiSfx.play("menu_move")
	_selected = wrapi(i, 0, _buttons.size())
	for j in _buttons.size():
		_buttons[j].modulate = Color(1.0, 0.88, 0.5) if j == _selected else Color.WHITE


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_left"):
		_select(_selected + 1)
	elif Input.is_action_just_pressed("cancel"):
		_close(false)
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		_buttons[_selected].pressed.emit()


func _close(yes: bool) -> void:
	if not visible:
		return
	visible = false
	WindowFrame.closed_frame = Engine.get_process_frames()
	var tree := get_tree()
	await DialogBox.resume_when_released(tree)
	var cb := _on_yes if yes else _on_no
	get_parent().queue_free()
	if cb.is_valid():
		cb.call()
