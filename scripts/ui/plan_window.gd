class_name PlanWindow
extends Control
## 작전 회의 창 (4장, quests.json M04 planning). 화면이 뜬 동안 게임은 멈춘다.
##   질문 → 답 고르기 → 핍의 대답 + [← 뒤로] [계속 →]
##   - ← 뒤로: 같은 질문에 다시 답한다
##   - 계속 →: 그 답으로 정하고 다음 질문. 틀린 답인데 wrong_can_continue가 false면 잠긴다
## 다 고르면 답이 GameState.quests[퀘스트 id]["plan"]에 남고(질문 id → 답 id), 닫힌 뒤 on_done을 부른다.
## 키: W/S 답 고르기, A/D 뒤로·계속, G·Enter 정하기, Esc 뒤로. 마우스로도 된다.
## 부르는 법: PlanWindow.find(get_tree()).open("M04", func(answers): …)

const GROUP := "plan_window"
const GOLD := Color(0.95, 0.82, 0.5)
const TEXT := Color(1, 0.96, 0.9)

@export var width: float = 980.0
@export var font_size: int = 28

var _box: VBoxContainer
var _buttons: Array[Button] = []
var _selected: int = 0
var _quest_id: String = ""
var _choices: Array = []
var _step: int = 0
var _picked: Dictionary = {}     # 지금 질문에 고른 답 (비어 있으면 질문 화면)
var _answers: Dictionary = {}
var _on_done: Callable
var _opened_frame: int = -1


static func find(tree: SceneTree) -> PlanWindow:
	return tree.get_first_node_in_group(GROUP) as PlanWindow


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("pause_window")
	UiSfx.watch(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 470)  # 질문·대답 화면이 바뀌어도 창 크기가 출렁이지 않게
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(20, 24, 44, 245)
	style.border_color = Color(0.88, 0.75, 0.44)
	style.set_border_width_all(3)
	style.set_content_margin_all(44)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 16)
	panel.add_child(_box)


func is_open() -> bool:
	return visible


func open(quest_id: String, on_done: Callable = Callable()) -> void:
	var planning: Dictionary = GameData.get_quest(quest_id).get("planning", {})
	_choices = planning.get("choices", [])
	if _choices.is_empty():
		push_warning("작전 회의: 고를 것이 없다 " + quest_id)
		return
	_quest_id = quest_id
	_on_done = on_done
	_step = 0
	_answers = {}
	_opened_frame = Engine.get_process_frames()
	visible = true
	get_tree().paused = true
	_show_question()


# ---------------------------------------------------------------- 화면

func _show_question() -> void:
	_picked = {}
	var c: Dictionary = _choices[_step]
	_clear()
	for a: Dictionary in c.get("answers", []):
		var b := _button(_box, _words(a), _pick.bind(a))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_select(0)


## 고른 답과 핍의 대답
func _pick(answer: Dictionary) -> void:
	_picked = answer
	var c: Dictionary = _choices[_step]
	_clear()
	_text("“%s”" % _words(answer), TEXT)
	_text(tr("NAME_PIP"), GOLD, 24)
	_text(TextUtil.fill(GameData.localized(answer, "pip")), Color(0.8, 0.9, 1.0))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_box.add_child(row)
	_button(row, tr("PLAN_BACK"), _show_question)
	var next := _button(row, tr("PLAN_NEXT"), _confirm)
	next.disabled = not bool(answer.get("right", false)) and not bool(c.get("wrong_can_continue", true))
	_select(0 if next.disabled else 1)


func _confirm() -> void:
	_answers[str(_choices[_step].get("id", ""))] = str(_picked.get("id", ""))
	_step += 1
	if _step < _choices.size():
		_show_question()
		return
	GameState.quests[_quest_id] = {"plan": _answers.duplicate(), "goal": 0}
	print("작전 정함: ", _answers)
	visible = false
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call(_answers.duplicate())
	DialogBox.resume_when_released(get_tree())


func _words(answer: Dictionary) -> String:
	var en := str(answer.get("en", ""))
	return TextUtil.fill(en if en != "" and TranslationServer.get_locale().begins_with("en") else str(answer.get("ko", "")))


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_buttons.clear()
	_text("%s  %d / %d" % [tr("PLAN_TITLE"), _step + 1, _choices.size()], GOLD, 24)
	_text(TextUtil.fill(GameData.localized(_choices[_step], "ask")), TEXT, 38)


func _text(text: String, col: Color, size_px: int = 0) -> void:
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px if size_px > 0 else font_size)
	l.add_theme_color_override("font_color", col)
	_box.add_child(l)


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(220, 60)
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(on_press)
	var i := _buttons.size()
	b.mouse_entered.connect(func(): _select(i))
	parent.add_child(b)
	_buttons.append(b)
	return b


func _select(i: int) -> void:
	i = wrapi(i, 0, _buttons.size())
	if _buttons[i].disabled:
		return  # 잠긴 '계속'은 고를 수 없다
	if i != _selected and Engine.get_process_frames() != _opened_frame:
		UiSfx.play("menu_move")
	_selected = i
	for j in _buttons.size():
		_buttons[j].modulate = Color(1.0, 0.88, 0.5) if j == _selected else Color.WHITE


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_right"):
		_select(_selected + 1)
	elif Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_left"):
		_select(_selected - 1)
	elif Input.is_action_just_pressed("cancel"):
		if not _picked.is_empty():
			_show_question()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		_buttons[_selected].pressed.emit()
