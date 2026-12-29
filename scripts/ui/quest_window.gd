class_name QuestWindow
extends Control
## 퀘스트 목록 (L 키, Input Map open_quests). docs/script_review.md "공통 규칙 — 퀘스트 목록". 떠 있는 동안 게임은 멈춘다.
##   목록: [진행 중][끝남] 두 칸. 이야기 퀘스트 = 금빛 ★, 부 퀘스트 = 회색 !, 이야기가 위. 한 줄 = 제목 · 몇 장 · 지금 할 일
##   클릭(또는 W·S로 고르고 G): 팝업 — 맡긴 사람, 줄거리, 목표 체크, 읽을거리, 보상, [따라가기]
##   Esc = 팝업 닫기 → 목록 닫기. L = 닫기

const GOLD := Color(0.95, 0.82, 0.5)
const CREAM := Color(1, 0.96, 0.9)
const GRAY := Color(0.62, 0.63, 0.7)
const TABS := ["QUEST_TAB_NOW", "QUEST_TAB_DONE"]

@export var width: float = 1080.0
@export var height: float = 760.0

var tab: int = 0
var detail: String = ""      # 팝업에 떠 있는 퀘스트 id
var _box: VBoxContainer
var _rows: Array[Button] = []
var _ids: Array[String] = []
var _row: int = 0
var _opened_frame: int = -1


func _ready() -> void:
	add_to_group("pause_window")
	UiSfx.watch(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, height)
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(20, 24, 44, 245)
	style.border_color = Color(0.88, 0.75, 0.44)
	style.set_border_width_all(3)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	panel.add_child(_box)


func open() -> void:
	if visible or get_tree().paused:
		return
	_opened_frame = Engine.get_process_frames()
	tab = 0
	visible = true
	get_tree().paused = true
	_show_list()


func close() -> void:
	visible = false
	DialogBox.resume_when_released(get_tree())


func _process(_delta: float) -> void:
	if not visible:
		if Input.is_action_just_pressed("open_quests"):
			open()
		return
	var popup := ReadablePopup.find(get_tree())
	if Engine.get_process_frames() == _opened_frame or popup.is_open() or popup.closed_frame == Engine.get_process_frames():
		return
	if Input.is_action_just_pressed("open_quests"):
		close()
	elif Input.is_action_just_pressed("cancel"):
		if detail != "":
			_show_list()
		else:
			close()
	elif detail != "":
		if Input.is_action_just_pressed("interact"):
			_show_list()
	elif Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
		_set_tab(1 - tab)
	elif Input.is_action_just_pressed("move_down"):
		_select(_row + 1)
	elif Input.is_action_just_pressed("move_up"):
		_select(_row - 1)
	elif Input.is_action_just_pressed("interact") and not _ids.is_empty():
		_show_detail(_ids[_row])


# ---------------------------------------------------------------- 목록

## 이 탭에 보일 퀘스트: 이야기가 위, 같은 종류끼리는 새것이 위
func quests_in(which: int) -> Array[String]:
	var main: Array[String] = []
	var subs: Array[String] = []
	for id: String in GameState.quest_log:
		if QuestBook.is_active(id) == (which == 0):
			(subs if QuestBook.is_sub(id) else main).push_front(id)
	main.append_array(subs)
	return main


func _set_tab(t: int) -> void:
	tab = t
	_show_list()


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_rows.clear()


func _show_list() -> void:
	detail = ""
	_clear()
	_ids = quests_in(tab)
	_label(_box, tr("QUEST_WINDOW"), 38, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 16)
	_box.add_child(tabs)
	for t in TABS.size():
		var b := _button(tabs, tr(TABS[t]), _set_tab.bind(t))
		b.modulate = Color(1.0, 0.85, 0.45) if t == tab else Color(1, 1, 1, 0.5)
	var errand := QuestTracker.find(get_tree()).errand()
	if tab == 0 and errand != "":
		_label(_box, tr("QUEST_NOW_GOAL").replace("{t}", errand), 24, CREAM)
	var list := _scroll()
	if _ids.is_empty():
		_label(list, tr("QUEST_NONE"), 26, GRAY).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in _ids.size():
		list.add_child(_make_row(i))
	_label(_box, tr("QUEST_HINT").replace("{key}", PlayerInteract.key_text("open_quests")), 20, GRAY).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_row = 0
	_paint()


func _make_row(i: int) -> Button:
	var id := _ids[i]
	var sub := QuestBook.is_sub(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 84
	b.pressed.connect(_show_detail.bind(id))
	b.mouse_entered.connect(_select.bind(i))
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var head := "%s %s  ·  %s" % ["!" if sub else "★", QuestBook.title(id), tr("QUEST_CHAPTER").replace("{n}", str(QuestBook.chapter(id)))]
	if id == QuestTracker.find(get_tree()).followed():
		head += "  ·  " + tr("QUEST_FOLLOWING")
	_label(col, head, 27, GRAY.lightened(0.35) if sub else GOLD, false)
	var second := QuestBook.now_text(id)
	if tab == 1:
		var e := QuestBook.entry(id)
		second = tr("QUEST_CLOSED") if e.get("closed", false) else "★".repeat(int(e.get("stars", 0)))
		if second == "":
			second = "✓"
	_label(col, second, 21, CREAM if tab == 0 else GRAY, false)
	_rows.append(b)
	return b


func _select(i: int) -> void:
	if _ids.is_empty():
		return
	i = wrapi(i, 0, _ids.size())
	if i != _row:
		UiSfx.play("menu_move")
	_row = i
	_paint()


func _paint() -> void:
	for j in _rows.size():
		_rows[j].self_modulate = Color(1.6, 1.4, 0.9) if j == _row else Color.WHITE


# ---------------------------------------------------------------- 팝업 (퀘스트 하나의 내용)

func _show_detail(id: String) -> void:
	detail = id
	_clear()
	var e := QuestBook.entry(id)
	var done: bool = e.get("done", false)
	_label(_box, QuestBook.title(id), 38, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var giver := QuestBook.text(id, "giver")
	_label(_box, "%s   ·   %s" % [tr("QUEST_CHAPTER").replace("{n}", str(QuestBook.chapter(id))), tr("QUEST_GIVER").replace("{t}", giver)], 23, GRAY).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var list := _scroll()
	_label(list, QuestBook.text(id, "story"), 25, CREAM)
	_label(list, tr("QUEST_GOALS"), 23, GOLD)
	var goals: Array = e.get("goals", [])
	for i in goals.size():
		var now: bool = i == goals.size() - 1 and not done and not e.get("closed", false)
		var l := _label(list, ("▶ " if now else "✓ ") + QuestBook.goal_text(id, goals[i]), 27 if now else 23, Color.WHITE if now else GRAY)
		if now:  # 굵게: 같은 색 테두리를 얇게 두른다
			l.add_theme_constant_override("outline_size", 2)
			l.add_theme_color_override("font_outline_color", Color.WHITE)
	if not e.get("notes", []).is_empty():  # 알아낸 것 (9장 북쪽 길 찾기)
		_label(list, tr("QUEST_NOTES"), 23, GOLD)
		for key: String in e["notes"]:
			_label(list, "· " + tr(key), 23, CREAM)
	var ids: Array = QuestBook.info(id).get("readables", [])
	if QuestBook.info(id).has("readable"):
		ids = ids + [QuestBook.info(id)["readable"]]
	var papers: Array = ids.filter(func(r: String) -> bool: return r in GameState.readables)
	if not papers.is_empty():
		_label(list, tr("QUEST_READ"), 23, GOLD)
		for r: String in papers:
			var b := _button(list, TextUtil.fill(GameData.localized(GameData.get_readable(r), "title")), _read.bind(r))
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_label(list, tr("QUEST_REWARD"), 23, GOLD)
	_label(list, _reward(id, e, done), 24, CREAM)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_box.add_child(row)
	if QuestBook.is_active(id):
		var on := id == QuestTracker.find(get_tree()).followed()
		_button(row, tr("QUEST_FOLLOWING" if on else "QUEST_FOLLOW"), _follow.bind(id)).disabled = on
	_button(row, tr("QUEST_BACK"), _show_list)


## 하는 중에는 미리 알려 준 것만 (부 퀘스트), 끝난 뒤에는 받은 별과 보상
func _reward(id: String, e: Dictionary, done: bool) -> String:
	if QuestBook.is_sub(id):
		return QuestBook.reward_text(id)
	if not done:
		return tr("QUEST_REWARD_UNKNOWN")
	var out := PackedStringArray()
	if int(e.get("stars", 0)) > 0:
		out.append("★".repeat(int(e["stars"])))
	out.append(QuestBook.text(id, "gain"))
	if int(e.get("xp", 0)) > 0:
		out.append(tr("QUEST_XP").replace("{n}", str(e["xp"])))
	if int(e.get("silver", 0)) > 0:
		out.append(tr("QUEST_SILVER").replace("{n}", str(e["silver"])))
	return "\n".join(out)


func _follow(id: String) -> void:
	GameState.followed_quest = id if QuestBook.is_sub(id) else ""
	QuestTracker.find(get_tree()).refresh_line()
	_show_detail(id)


func _read(r: String) -> void:
	ReadablePopup.find(get_tree()).open(r)


# ---------------------------------------------------------------- 조각들

func _scroll() -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	s.add_child(v)
	return v


func _label(to: Control, text: String, size_px: int, col: Color, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	to.add_child(l)
	return l


func _button(to: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 52)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(on_press)
	to.add_child(b)
	return b
