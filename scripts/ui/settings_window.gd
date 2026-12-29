class_name SettingsWindow
extends Control
## 설정 창 (2026-12-28~29): 화면 흔들림·번쩍임·대사 글자 속도·타이핑 소리를 고른다. 고르는 즉시 저장된다 (Settings).
## 여는 법: 오른쪽 위 톱니 버튼, 또는 Esc (창이 떠 있으면 그 창 닫기 → 대상이 있으면 대상 풀기 → 그다음에 설정).
## W/S로 줄, A/D로 값을 바꾸고 Esc·G로 닫는다. 떠 있는 동안 게임은 멈춘다.
## 소리 크기·언어·저장하고 끄기 같은 나머지 줄은 로드맵 2-8에서 ROWS에 더한다.

const GOLD := Color(0.95, 0.82, 0.5)
const CREAM := Color(1, 0.96, 0.9)
const GEAR_DIR := "res://assets/ui/hud_buttons/"
const GRAY := Color(0.62, 0.63, 0.7)
const LEVELS := [["SET_OFF", 0.0], ["SET_WEAK", 0.5], ["SET_NORMAL", 1.0]]
const SPEEDS := [["SET_SLOW", 0.5], ["SET_NORMAL", 1.0], ["SET_FAST", 2.0], ["SET_INSTANT", Typewriter.INSTANT]]
const VOLUMES := [["SET_OFF", 0.0], ["SET_QUIET", 0.5], ["SET_NORMAL", 1.0]]
## [글자 키, 설명 키, Settings의 변수, 고를 수 있는 값들]
const ROWS := [
	["SET_SHAKE", "SET_SHAKE_NOTE", "screen_shake", LEVELS],
	["SET_FLASH", "SET_FLASH_NOTE", "flash_strength", LEVELS],
	["SET_TEXT_SPEED", "SET_TEXT_SPEED_NOTE", "text_speed", SPEEDS],
	["SET_TYPE_VOLUME", "SET_TYPE_VOLUME_NOTE", "type_volume", VOLUMES],
]

@export var width: float = 1060.0
## 가방 버튼과 같은 크기 (21x21 그림의 3배)
@export var gear_px: float = 63.0

var _gear: TextureButton
var _window: Control
var _names: Array[Label] = []
var _levels: Array = []        # 줄마다 버튼들
var _resume: Button
var _row: int = 0              # ROWS.size() = 계속하기
var _opened_frame: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_gear()
	_make_window()


## 톱니 버튼: 가방 버튼 왼쪽 (TextureButton = 그림이 곧 버튼. 마우스를 올리면 hover 그림)
func _make_gear() -> void:
	_gear = TextureButton.new()
	_gear.texture_normal = load(GEAR_DIR + "btn_gear_normal.png")
	_gear.texture_hover = load(GEAR_DIR + "btn_gear_hover.png")
	_gear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gear.ignore_texture_size = true
	_gear.stretch_mode = TextureButton.STRETCH_SCALE
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.size = Vector2.ONE * gear_px
	var bag := get_parent().get_node_or_null("BagButton") as Control
	var right := bag.position.x if bag else get_viewport_rect().size.x - 24.0
	_gear.position = Vector2(right - 12.0 - gear_px, 24.0)
	_gear.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_gear.tooltip_text = "%s [%s]" % [tr("MENU_SETTINGS"), PlayerInteract.key_text("cancel")]
	_gear.pressed.connect(open)
	add_child(_gear)


func _make_window() -> void:
	_window = Control.new()
	_window.visible = false
	_window.set_anchors_preset(Control.PRESET_FULL_RECT)
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	_window.add_to_group("pause_window")
	add_child(_window)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(20, 24, 44, 245)
	style.border_color = Color(0.88, 0.75, 0.44)
	style.set_border_width_all(3)
	style.set_content_margin_all(44)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	panel.add_child(box)
	var title := _label("MENU_SETTINGS", 40, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for i in ROWS.size():
		box.add_child(_make_row(i))
	_resume = _button("SET_RESUME", close)
	_resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_resume.custom_minimum_size.x = 260
	_resume.mouse_entered.connect(_select.bind(ROWS.size()))
	box.add_child(_resume)
	UiSfx.watch(_window)


func _make_row(i: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := _label(str(ROWS[i][0]), 30, CREAM)
	_names.append(head)
	text.add_child(head)
	var note := _label(str(ROWS[i][1]), 20, GRAY)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(note)
	row.add_child(text)
	var buttons: Array[Button] = []
	for level: Array in ROWS[i][3]:
		var b := _button(str(level[0]), _set_level.bind(i, float(level[1])))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.mouse_entered.connect(_select.bind(i))
		row.add_child(b)
		buttons.append(b)
	_levels.append(buttons)
	return row


func _label(key: String, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = key  # Label은 글자를 번역 키로 보고 저절로 tr() 한다
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	return l


func _button(key: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = key
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(120, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(on_press)
	return b


# ---------------------------------------------------------------- 열고 닫기

func is_open() -> bool:
	return _window.visible


func open() -> void:
	if is_open() or get_tree().paused:
		return
	_opened_frame = Engine.get_process_frames()
	_row = 0
	_refresh()
	_window.visible = true
	get_tree().paused = true


func close() -> void:
	if not is_open():
		return
	_window.visible = false
	DialogBox.resume_when_released(get_tree())


## 게임이 안 멈춰 있고(= 다른 창이 없고) 지정한 대상도 없을 때의 Esc만 설정을 연다
func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("cancel") or event.is_echo() or get_tree().paused:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and player.targeting and player.targeting.target != null:
		return  # 이 Esc는 대상 풀기 (PlayerTarget)
	open()


func _process(_delta: float) -> void:
	if not is_open() or Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("interact"):
		close()
	elif Input.is_action_just_pressed("move_down"):
		_select(wrapi(_row + 1, 0, ROWS.size() + 1))
	elif Input.is_action_just_pressed("move_up"):
		_select(wrapi(_row - 1, 0, ROWS.size() + 1))
	elif _row < ROWS.size() and (Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right")):
		var i := clampi(_level_index(_row) + (1 if Input.is_action_just_pressed("move_right") else -1), 0, (ROWS[_row][3] as Array).size() - 1)
		if i != _level_index(_row):
			(_levels[_row][i] as Button).pressed.emit()
	elif _row == ROWS.size() and Input.is_action_just_pressed("ui_accept"):
		_resume.pressed.emit()


func _select(i: int) -> void:
	if i != _row:
		UiSfx.play("menu_move")
	_row = i
	_refresh()


func _set_level(row: int, value: float) -> void:
	Settings.set(str(ROWS[row][2]), value)
	Settings.save_settings()
	_row = row
	_refresh()


func _level_index(row: int) -> int:
	var now := float(Settings.get(str(ROWS[row][2])))
	var best := 0
	var values: Array = ROWS[row][3]
	for i in values.size():
		if absf(float(values[i][1]) - now) < absf(float(values[best][1]) - now):
			best = i
	return best


## 고른 값은 금색, 나머지는 흐리게. 지금 줄의 이름도 금색
func _refresh() -> void:
	for r in ROWS.size():
		_names[r].add_theme_color_override("font_color", GOLD if r == _row else CREAM)
		var on := _level_index(r)
		for i in (_levels[r] as Array).size():
			(_levels[r][i] as Button).modulate = Color(1.0, 0.85, 0.45) if i == on else Color(1, 1, 1, 0.5)
	_resume.modulate = Color(1.0, 0.88, 0.5) if _row == ROWS.size() else Color.WHITE
