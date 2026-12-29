class_name MissionResult
extends Control
## 미션 별 평가 화면 (4장부터, quests.json mission_rating). 화면이 뜬 동안 게임은 멈춘다.
##   - 별이 하나씩 채워지고, 별마다 조건과 보상이 옆에 보인다. 못 받은 별의 조건은 회색
##   - 그 아래에 받은 보상과 경험치. ★ 보상에 "하나 고르기"가 있으면 고른 뒤에 닫을 수 있다
##   - 한 갈래 이야기(rating이 없는 미션, 6장)는 별 없이 "미션 완료"만
##   - 실패 화면: 다시 시작하기 / 계속하기. 계속하기로 끝낸 미션은 별 하나까지
## 보상은 여기서 준다 (경험치·은화·물건 묶음·고른 장비). 미정(TODO)이라 비어 있는 값은 주지도, 숫자로 적지도 않는다.
## 부르는 법:
##   MissionResult.find(get_tree()).show_result("M04", 2, {"bonus": true}, 끝나면_부를_함수)
##   MissionResult.find(get_tree()).show_fail("M04", func(choice): …)   choice = "restart" / "continue"

const GROUP := "mission_result"
const GOLD := Color(0.95, 0.82, 0.5)
const GRAY := Color(0.52, 0.53, 0.58)

@export var width: float = 980.0
@export var font_size: int = 28

var _panel: PanelContainer
var _box: VBoxContainer
var _star_labels: Array[Label] = []
var _rows: Array[Control] = []
var _buttons: Array[Button] = []
var _selected: int = 0
var _on_done: Callable
var _stars: int = 0
var _shown: int = 0
var _reveal_left: float = 0.0
var _need_choice: bool = false
var _opened_frame: int = -1


static func find(tree: SceneTree) -> MissionResult:
	return tree.get_first_node_in_group(GROUP) as MissionResult


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("pause_window")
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
	_panel = PanelContainer.new()
	_panel.custom_minimum_size.x = width
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(20, 24, 44, 245)
	style.border_color = Color(0.88, 0.75, 0.44)
	style.set_border_width_all(3)
	style.set_content_margin_all(44)
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	_panel.add_child(_box)


func is_open() -> bool:
	return visible


func _rules() -> Dictionary:
	return GameData.quests_all.get("mission_rating", {})


## stars = 1~3 (별 없는 미션이면 무시). opts: bonus(안 들킴 덤), continued(실패 뒤 계속하기), extra_xp(잡은 수만큼)
func show_result(quest_id: String, stars: int, opts: Dictionary = {}, on_done: Callable = Callable()) -> void:
	var quest := GameData.get_quest(quest_id)
	if quest.is_empty():
		push_warning("미션 결과: 퀘스트가 없다 " + quest_id)
		return
	QuestBook.finish(quest_id)
	var rating: Array = quest.get("rating") if quest.get("rating") is Array else []
	_on_done = on_done
	_begin(str(quest.get("title_ko", "")) if TranslationServer.get_locale().begins_with("ko") else str(quest.get("title_en", quest.get("title_ko", ""))),
		tr("MISSION_DONE"), GOLD)
	_stars = 0
	var xp := 0
	var silver := 0
	var choices: Array = []
	var items: Array = []        # 별 보상의 물건 묶음 [{"id", "count"}]
	var names: Dictionary = {}   # 이 장면에서만 쓰는 이름 (강철 방패 …)
	if rating.is_empty():
		var reward: Dictionary = quest.get("reward") if quest.get("reward") is Dictionary else {}
		xp = int(reward.get("xp", 0))
		silver = int(reward.get("silver", 0))
	else:
		if bool(opts.get("continued", false)):
			stars = mini(stars, int(_rules().get("continue_after_fail_max_stars", 1)))
		_stars = clampi(stars, 1, rating.size())
		for r: Dictionary in rating:
			_add_star_row(r)
		for i in _stars:
			var r: Dictionary = rating[i]
			if r.get("xp") != null:
				xp = int(r["xp"])  # 별마다 적힌 값은 그 별까지의 합
			if r.get("silver") != null:
				silver += int(r["silver"])
			choices.append_array(r.get("choose_one", []))
			items.append_array(r.get("items", []))
			names.merge(r.get("choose_names_ko", {}))
	xp += int(opts.get("extra_xp", 0))
	var bonus := int((quest.get("bonus", {}) as Dictionary).get("xp", 0)) if bool(opts.get("bonus", false)) and quest.get("bonus") is Dictionary else 0
	_box.add_child(HSeparator.new())
	_text(tr("MISSION_REWARD"), GOLD, 24)
	if rating.is_empty() and quest.has("reward_en"):
		_text(GameData.localized(quest, "reward"), Color.WHITE)
	if xp > 0 or not rating.is_empty():
		_text(tr("MISSION_XP").replace("{n}", str(xp)), Color.WHITE)
	if bonus > 0:
		_text(tr("MISSION_BONUS").replace("{n}", str(bonus)), Color(0.75, 0.85, 1.0))
	if silver > 0:
		_text(tr("MISSION_SILVER").replace("{n}", str(silver)), Color(0.9, 0.92, 0.98))
	var got := PackedStringArray()
	for it: Dictionary in items:
		GameState.bag_add(str(it["id"]), int(it["count"]))
		got.append("%s %d" % [GameData.item_name(str(it["id"])), int(it["count"])])
	if not got.is_empty():
		_text(", ".join(got), Color(0.8, 0.95, 0.8))
	GameState.add_money(silver * int(GameData.currency.get("copper_per_silver", 10)))
	if GameState.add_xp(xp + bonus) > 0:
		_text(tr("TOAST_LEVEL_UP").replace("{n}", str(GameState.level)), GOLD)
	QuestBook.entry(quest_id).merge({"stars": _stars, "xp": xp + bonus, "silver": silver}, true)
	_need_choice = not choices.is_empty()
	if _need_choice:
		_text(tr("MISSION_CHOOSE"), GOLD, 24)
		var row := _button_row()
		for id: String in choices:
			_button(row, str(names[id]) if names.has(id) and TranslationServer.get_locale().begins_with("ko") else GameData.item_name(id), _choose.bind(id))
	else:
		_button(_button_row(), tr("MISSION_OK"), _close.bind(""))
	_reveal_left = float(_rules().get("star_reveal_s", 0.5))
	UiSfx.play("quest_complete")
	_open()
	print("미션 결과: %s 별 %d, 경험치 %d, 은화 %d" % [quest_id, _stars, xp + bonus, silver])


## options를 주면 그 버튼만 (예: ["restart"]), note = 왜 실패했나 한 줄
func show_fail(quest_id: String, on_choice: Callable, options: Array = [], note: String = "") -> void:
	var quest := GameData.get_quest(quest_id)
	_on_done = on_choice
	_stars = 0
	_need_choice = true
	_begin(str(quest.get("title_ko", "")), tr("MISSION_FAILED"), Color(1.0, 0.5, 0.4))
	if options.is_empty():
		options = _rules().get("fail_options", ["restart", "continue"])
	if note != "":
		_text(note, Color(1, 0.96, 0.9))
	if "continue" in options:
		_text(tr("MISSION_CONTINUE_NOTE"), GRAY, 22)
	var row := _button_row()
	for o: String in options:
		_button(row, tr("MISSION_" + o.to_upper()), _close.bind(o))
	_open()


# ---------------------------------------------------------------- 그리기

func _begin(title: String, head: String, col: Color) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_star_labels.clear()
	_rows.clear()
	_buttons.clear()
	_shown = 0
	_text(head, col, 44)
	if title != "":
		_text(title, Color(1, 0.96, 0.9), 26)


## 별 한 줄: [☆] 조건 / 보상. 처음엔 모두 회색이고, 받은 별은 차례로 금빛이 된다
func _add_star_row(r: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	var star := _label("★".repeat(int(r.get("stars", 1))), GRAY, 34)
	star.custom_minimum_size.x = 120
	row.add_child(star)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_label(str(r.get("condition_ko", "")), GRAY, font_size))
	col.add_child(_label(str(r.get("reward_ko", "")), GRAY, 22))
	row.add_child(col)
	_box.add_child(row)
	_star_labels.append(star)
	_rows.append(col)


func _label(text: String, col: Color, size_px: int) -> Label:
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if size_px < 34 else TextServer.AUTOWRAP_OFF
	return l


func _text(text: String, col: Color, size_px: int = 28) -> void:
	var l := _label(text, col, size_px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)


func _button_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_box.add_child(row)
	return row


func _button(row: Control, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 56)
	b.add_theme_font_size_override("font_size", 26)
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


# ---------------------------------------------------------------- 진행

func _open() -> void:
	_opened_frame = Engine.get_process_frames()
	visible = true
	get_tree().paused = true
	_select(0)


func _process(delta: float) -> void:
	if not visible:
		return
	# 별이 하나씩 채워진다
	if _shown < _stars:
		_reveal_left -= delta
		if _reveal_left <= 0.0:
			_reveal_left = float(_rules().get("star_reveal_s", 0.5))
			_star_labels[_shown].add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
			for l: Label in _rows[_shown].get_children():
				l.add_theme_color_override("font_color", Color(1, 0.96, 0.9))
			_shown += 1
	if Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("move_right"):
		_select(_selected + 1)
	elif Input.is_action_just_pressed("move_left"):
		_select(_selected - 1)
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		if _shown < _stars:
			_reveal_left = 0.0  # 별이 다 채워지기 전에는 빨리 채우기만
		else:
			_buttons[_selected].pressed.emit()


## ★ 보상에서 하나를 골랐다: 가방에 넣는다 (장비 창이 생기면 거기서 갈아 든다)
func _choose(id: String) -> void:
	GameState.bag_add(id)
	Toast.say(get_tree(), "%s +1" % GameData.item_name(id))
	print("보상 고름: ", id)
	_close(id)


func _close(choice: String) -> void:
	var tree := get_tree()  # 부른 쪽이 장면을 다시 열면 이 창이 트리에서 빠진다: 먼저 적어 둔다
	visible = false
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call(choice)
	DialogBox.resume_when_released(tree)
