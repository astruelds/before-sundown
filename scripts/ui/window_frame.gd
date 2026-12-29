class_name WindowFrame
extends Control
## 모든 창이 함께 쓰는 틀 (2026-12-29): 어두운 뒷배경 + 짙은 남색 상자 + 오른쪽 위 [닫기 Tab] 버튼 + 닫는 키.
## 새 창(장비·상태·기술·수첩·도감·지도 …)을 만들 때는 이것을 물려받고(extends WindowFrame) 네 가지만 정한다:
##   ① _init에서 close_actions = 그 창을 닫는 키들 (첫째가 버튼에 작게 적힌다. Esc는 늘 된다)
##   ② _ready에서 super() 뒤에 _panel 안을 채운다   ③ 열 때 show_frame()   ④ 열려 있을 때의 다른 키는 _keys()
## 닫는 길은 모두 close() 하나로 모인다. 창이 겹치면 맨 위 창만 키를 받는다 (is_top): Esc는 위에서부터 하나씩.

const CLOSE_SIZE := Vector2(132, 46)
const CLOSE_COLOR := Color(0.8, 0.78, 0.74)
const CLOSE_HOVER := Color(1.0, 0.92, 0.6)

## 어느 창이든 마지막으로 닫힌 프레임: 키 한 번에 창 두 개가 함께 닫히지 않게 (팝업도 적는다)
static var closed_frame: int = -1

@export var window_size: Vector2 = Vector2(1100, 760)

## 닫는 키들 (Input Map 이름)
var close_actions: Array[String] = ["cancel"]
## true면 창 높이를 content_box 안의 내용에 맞춘다
var fit_height: bool = false
var _panel: Panel
var _margin: MarginContainer
var _close_buttons: Array[Button] = []
var _opened_frame: int = -1


func _ready() -> void:
	add_to_group("pause_window")
	UiSfx.watch(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # 화면 전체를 덮는다 (뒤의 버튼이 눌리지 않게)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_panel = Panel.new()
	var box := StyleBoxFlat.new()  # UI 공통 모양: 짙은 남색 + 얇은 금빛 테두리
	box.bg_color = Color8(20, 24, 44, 245)
	box.border_color = Color(0.88, 0.75, 0.44)
	box.set_border_width_all(3)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.size = window_size
	add_child(_panel)
	var b := make_close_button()
	b.name = "CloseTop"
	b.position = Vector2(window_size.x - CLOSE_SIZE.x - 22, 20)
	_panel.add_child(b)


## 창 안을 위에서 아래로 채우는 상자 (줄마다 자리를 손으로 정하지 않는 창)
func content_box(margin: int, gap: int) -> VBoxContainer:
	_margin = MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, margin)
	_margin.size = window_size
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_margin)
	_panel.move_child(_margin, 0)
	_margin.minimum_size_changed.connect(_place)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	_margin.add_child(v)
	return v


## [닫기 Tab] 버튼. 큰 글자 = 닫기, 작은 글자 = 닫는 키. 마우스를 올리면 밝아지고, 누르면 UiSfx가 '톡' 소리를 낸다
func make_close_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CLOSE_SIZE
	b.size = CLOSE_SIZE
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {"normal": Color(1, 1, 1, 0.05), "hover": Color(1.0, 0.85, 0.45, 0.22), "pressed": Color(1.0, 0.85, 0.45, 0.36)}[state]
		box.border_color = Color(0.88, 0.75, 0.44, 0.45 if state == "normal" else 1.0)
		box.set_border_width_all(2)
		b.add_theme_stylebox_override(state, box)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.modulate = CLOSE_COLOR
	b.add_child(row)
	for part: Array in [["Word", 25], ["Key", 16]]:
		var l := Label.new()
		l.name = part[0]
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_theme_font_size_override("font_size", part[1])
		if part[0] == "Key":
			l.modulate.a = 0.7
		row.add_child(l)
	b.mouse_entered.connect(func() -> void: row.modulate = CLOSE_HOVER)
	b.mouse_exited.connect(func() -> void: row.modulate = CLOSE_COLOR)
	b.pressed.connect(close)
	_close_buttons.append(b)
	return b


func is_open() -> bool:
	return visible


## 창을 가운데에 띄우고 게임을 멈춘다. 언어나 키를 바꿨을 수 있으니 버튼 글자도 다시 적는다
func show_frame() -> void:
	_opened_frame = Engine.get_process_frames()
	for b in _close_buttons:
		(b.get_child(0).get_node("Word") as Label).text = tr("WINDOW_CLOSE")
		(b.get_child(0).get_node("Key") as Label).text = PlayerInteract.key_text(close_actions[0])
		(b.get_child(0) as Control).modulate = CLOSE_COLOR
	_panel.get_node("CloseTop").move_to_front()  # 나중에 넣은 내용보다 위에
	_place()
	visible = true
	get_tree().paused = true


func _place() -> void:
	var h := window_size.y
	if fit_height and _margin:
		h = _margin.get_combined_minimum_size().y
	_panel.size = Vector2(window_size.x, h)
	if _margin:
		_margin.size = _panel.size
	_panel.position = ((get_viewport_rect().size - _panel.size) / 2.0).round()


func close() -> void:
	if not visible:
		return
	visible = false
	closed_frame = Engine.get_process_frames()
	DialogBox.resume_when_released(get_tree())


## 떠 있는 창 가운데 맨 위인가 (CanvasLayer가 높을수록, 같으면 HUD에서 아래에 놓인 것일수록 위)
func is_top() -> bool:
	var top: Control = null
	var top_layer := -999
	for n in get_tree().get_nodes_in_group("pause_window"):
		var w := n as Control
		if w == null or not w.is_visible_in_tree():
			continue
		var c := w.get_canvas_layer_node()
		var layer := c.layer if c else 0
		if layer >= top_layer:
			top = w
			top_layer = layer
	return top == self


func _process(_delta: float) -> void:
	if not visible:
		_keys_closed()
		return
	var now := Engine.get_process_frames()
	if now == _opened_frame or now == closed_frame or not is_top():
		return
	if Input.is_action_just_pressed("cancel"):
		_back()
		return
	for a in close_actions:
		if Input.is_action_just_pressed(a):
			close()
			return
	_keys()


## Esc: 보통은 창 닫기. 창 안에 겹친 화면이 있으면 그것부터 덮는다 (퀘스트 목록)
func _back() -> void:
	close()


## 열려 있을 때의 다른 키 (탭 바꾸기 등)
func _keys() -> void:
	pass


## 닫혀 있을 때의 키 (여는 키)
func _keys_closed() -> void:
	pass
