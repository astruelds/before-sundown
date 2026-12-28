class_name QuestTracker
extends Control
## 화면 오른쪽 위(시간 표시 아래)의 퀘스트 목표. 지금 할 일 하나만 보이고, 마치면 ✓ 표시 뒤 다음 목표로 바뀐다.
## 어디까지 했는지는 GameState.quests[id]["goal"]에 있다 (저장할 때 함께 남게).
## 부르는 법: QuestTracker.find(get_tree()).track("M04") → 목표를 마칠 때마다 complete() → 다 마치면 all_done

signal all_done(quest_id: String)

const GROUP := "quest_tracker"
const GOLD := Color(0.95, 0.82, 0.5)

@export var width: float = 420.0
## 화면 오른쪽 위에서 떨어진 거리 (시간 표시 84px 아래)
@export var margin: Vector2 = Vector2(24, 128)
## ✓ 표시를 보여 주는 시간 (초)
@export var done_s: float = 1.2

var quest_id: String = ""
## 비어 있지 않으면 목표 대신 이 글자를 보여 준다 (도망·싸움처럼 목표가 잠시 바뀔 때)
var special: String = ""
var _special_n: int = -1
static var _heard: Dictionary = {}   # 새 퀘스트 소리를 낸 퀘스트 id
var _title: Label
var _goal: Label
var _done_left: float = 0.0


static func find(tree: SceneTree) -> QuestTracker:
	return tree.get_first_node_in_group(GROUP) as QuestTracker


## 작전 회의에서 고른 답에 맞춘 목표 목록. 답에 적힌 것만 바뀐다:
##   goal2_ko = 두 번째 목표를 바꿈, goal5_ko = 다섯 번째 목표를 바꿈, skip_goal = 그 번호의 목표를 뺌
static func goals_for(quest: Dictionary, plan: Dictionary) -> Array[String]:
	var en := TranslationServer.get_locale().begins_with("en") and quest.has("goals_en")
	var list: Array = (quest["goals_en"] if en else quest.get("goals_ko", [])).duplicate()
	var skip := 0
	for c: Dictionary in quest.get("planning", {}).get("choices", []):
		for a: Dictionary in c.get("answers", []):
			if a.get("id", "") != plan.get(c.get("id", ""), ""):
				continue
			for n in range(1, list.size() + 1):
				var text := GameData.localized(a, "goal%d" % n)
				if text != "":
					list[n - 1] = text
			skip = int(a.get("skip_goal", skip))
	if skip > 0:
		list.remove_at(skip - 1)
	var out: Array[String] = []
	for g in list:
		out.append(TextUtil.fill(str(g)))
	return out


func _ready() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(get_viewport_rect().size.x - width - margin.x, margin.y)
	panel.custom_minimum_size.x = width
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(20, 24, 44, 190)
	style.border_color = Color(0.88, 0.75, 0.44, 0.8)
	style.set_border_width_all(2)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_title = _label(box, 20, GOLD)
	_goal = _label(box, 24, Color(1, 0.96, 0.9))


func _label(box: Control, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	box.add_child(l)
	return l


## special_key를 함께 주면 처음부터 그 글자를 보여 준다 (다 끝낸 퀘스트의 뒷일. 목표가 없으면 저절로 닫히므로 나중에 바꾸면 늦다)
func track(id: String, special_key: String = "") -> void:
	quest_id = id
	if not _heard.has(id):  # 처음 뜨는 퀘스트만 알린다 (맵을 다시 들어오거나 다시 부를 때는 조용히)
		_heard[id] = true
		UiSfx.play("quest_new")
		_glint.call_deferred()
	special = special_key
	_special_n = -1
	_done_left = 0.0
	visible = true
	_refresh()


## 목표 상자에서 금빛이 반짝 (새 퀘스트·목표 마침·목표 바뀜)
func _glint() -> void:
	var panel := _title.get_parent().get_parent() as Control
	ParticleFx.burst(self, panel.global_position + panel.size / 2.0, "quest_glint")


func untrack() -> void:
	quest_id = ""
	special = ""
	_done_left = 0.0  # ✓ 표시 중에 추적이 끝나도 다음 목표를 찾지 않게
	visible = false


func _state() -> Dictionary:
	return GameState.quests.get(quest_id, {})


func goals() -> Array[String]:
	return goals_for(GameData.get_quest(quest_id), _state().get("plan", {}))


## 지금 목표의 번호 (0부터). 추적 중이 아니면 -1
func current() -> int:
	return int(_state().get("goal", 0)) if quest_id != "" else -1


## 지금 목표가 quests.json goals_ko의 몇 번째인가 (1부터). 작전에서 빠진 목표(skip_goal)를 건너뛴 원래 번호. 없으면 0
func current_number() -> int:
	if quest_id == "" or special != "" or _done_left > 0.0:
		return 0
	var plan: Dictionary = _state().get("plan", {})
	var n := current() + 1
	for c: Dictionary in GameData.get_quest(quest_id).get("planning", {}).get("choices", []):
		for a: Dictionary in c.get("answers", []):
			if a.get("id", "") == plan.get(c.get("id", ""), "") and a.has("skip_goal") and n >= int(a["skip_goal"]):
				n += 1
	return n


## 지금 목표를 마쳤다
func complete() -> void:
	if quest_id == "" or _done_left > 0.0 or current() >= goals().size():
		return
	_goal.text = "✓ " + _goal.text
	_goal.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
	_done_left = done_s
	UiSfx.play("quest_goal")
	_glint()
	GameState.quests[quest_id]["goal"] = current() + 1


func _process(delta: float) -> void:
	if _done_left <= 0.0:
		return
	_done_left -= delta
	if _done_left <= 0.0:
		_refresh()


## 목표를 잠시 바꾼다 (key = ui.csv). 빈 글자면 원래 목표로 돌아간다. n = 글자의 {n} 자리에 넣을 수
func set_special(key: String, n: int = -1) -> void:
	if key != "" and key != special and quest_id != "":
		_glint.call_deferred()
		UiSfx.play("quest_goal")  # 목표가 바뀌었다 (남은 수만 바뀔 때는 조용히)
	special = key
	_special_n = n
	if quest_id != "":
		_done_left = 0.0
		_refresh()


func _refresh() -> void:
	if special != "":
		_title.text = GameData.localized(GameData.get_quest(quest_id), "title")
		_goal.text = tr(special).replace("{n}", str(_special_n))
		_goal.add_theme_color_override("font_color", Color(1.0, 0.75, 0.55))
		return
	var list := goals()
	var n := current()
	if n >= list.size():
		var id := quest_id
		untrack()
		all_done.emit(id)
		return
	_title.text = "%s  (%d/%d)" % [GameData.localized(GameData.get_quest(quest_id), "title"), n + 1, list.size()]
	_goal.text = list[n]
	_goal.add_theme_color_override("font_color", Color(1, 0.96, 0.9))
