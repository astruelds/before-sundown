class_name QuestTracker
extends Control
## 지금 따라가는 퀘스트의 짧은 제목 한 줄 (오른쪽 위 시간 표시 아래, 작은 반투명 글씨)과 화면 위쪽 알림
## ("새 퀘스트: …", "목표 바뀜: …", "퀘스트 완료: …", 2초). docs/script_review.md "공통 규칙 — 퀘스트 목록".
## 목표와 내용은 L 목록(QuestWindow)에서 본다. 지나온 목표는 QuestBook이 GameState.quest_log에 적는다.
## 어디까지 했는지는 GameState.quests[id]["goal"]에 있다 (저장할 때 함께 남게).
## 부르는 법: QuestTracker.find(get_tree()).track("M04") → 목표를 마칠 때마다 complete() → 다 마치면 all_done

signal all_done(quest_id: String)

const GROUP := "quest_tracker"
const GOLD := Color(0.95, 0.82, 0.5)
const GRAY := Color(0.8, 0.82, 0.88)

@export var width: float = 420.0
## 화면 오른쪽 위에서 떨어진 거리 (시간 표시 84px 아래)
@export var margin: Vector2 = Vector2(24, 122)
@export var line_alpha: float = 0.6
## 알림이 떠 있는 시간 (초)과 화면 위에서의 거리
@export var alert_s: float = 2.0
@export var alert_top: float = 118.0
## 목표를 마친 뒤 다음 목표로 바뀌기까지 (초)
@export var done_s: float = 1.2

var quest_id: String = ""
## 비어 있지 않으면 목표 대신 이 글자를 보여 준다 (도망·싸움처럼 목표가 잠시 바뀔 때)
var special: String = ""
var _special_n: int = -1
var _line: Label
var _alert: Label
var _alerts: Array = []        # 차례를 기다리는 알림 [{"key", "text"}]
var _alert_left: float = 0.0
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
	var view := get_viewport_rect().size
	_line = _label(20)
	_line.position = Vector2(view.x - width - margin.x, margin.y)
	_line.size.x = width
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_line.modulate.a = line_alpha
	_alert = _label(26)
	_alert.add_theme_color_override("font_color", GOLD)
	_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(20, 24, 44, 210)
	style.border_color = Color(0.88, 0.75, 0.44, 0.8)
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	style.content_margin_left = 24
	style.content_margin_right = 24
	_alert.add_theme_stylebox_override("normal", style)
	_alert.visible = false
	refresh_line()


func _label(size_px: int) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	l.add_theme_constant_override("outline_size", 5)
	add_child(l)
	return l


# ---------------------------------------------------------------- 화면 위쪽 알림

## key = ui.csv QUEST_NEW·QUEST_CHANGED·QUEST_FINISHED. 떠 있는 동안 또 오면 차례로 보인다
func announce(key: String, what: String) -> void:
	if what == "":
		return
	if key == "QUEST_CHANGED":  # 목표가 잇달아 바뀌면 마지막 것만
		_alerts = _alerts.filter(func(a: Dictionary) -> bool: return a["key"] != "QUEST_CHANGED")
	_alerts.append({"key": key, "text": tr(key).replace("{t}", what)})


func _show_alert(a: Dictionary) -> void:
	_alert.text = a["text"]
	_alert.visible = true
	_alert.reset_size()
	var boss_bar := HudBoss.find(get_tree())  # 보스 체력 줄이 떠 있으면 그 아래에
	_alert.position = Vector2((get_viewport_rect().size.x - _alert.size.x) / 2.0, alert_top + (70.0 if boss_bar and boss_bar.visible else 0.0))
	_alert_left = alert_s
	ParticleFx.burst(self, _alert.position + _alert.size / 2.0, "quest_glint")


# ---------------------------------------------------------------- 제목 한 줄

## 지금 따라가는 퀘스트: 목록에서 고른 것 → 이야기 퀘스트 → 하고 있는 부 퀘스트
func followed() -> String:
	if QuestBook.is_active(GameState.followed_quest):
		return GameState.followed_quest
	if quest_id != "":
		return quest_id
	for id: String in GameState.quest_log:
		if QuestBook.is_sub(id) and QuestBook.is_active(id):
			return id
	return ""


## 퀘스트 제목은 짧은 제목으로. 이미 끝난 퀘스트의 뒷일(다음 곳으로 가는 길)은 퀘스트가 아니라 목표 한 줄로 (공통 규칙)
func refresh_line() -> void:
	var id := followed()
	if id == "":
		_line.text = ""
	elif QuestBook.is_done(id):
		_line.text = _goal_now()
	else:
		_line.text = ("· " if QuestBook.is_sub(id) else "★ ") + QuestBook.title(id)
	_line.add_theme_color_override("font_color", GRAY if QuestBook.is_sub(id) else GOLD)


## 끝난 퀘스트 뒤에 가는 길처럼, 퀘스트가 아닌 할 일 한 줄 (없으면 빈 글자)
func errand() -> String:
	return _goal_now() if quest_id != "" and QuestBook.is_done(quest_id) else ""


func _goal_now() -> String:
	if special != "":
		return tr(special).replace("{n}", str(maxi(0, _special_n)))
	var list := goals()
	return list[current()] if current() >= 0 and current() < list.size() else ""


# ---------------------------------------------------------------- 이야기 퀘스트 따라가기

## special_key를 함께 주면 처음부터 그 글자를 보여 준다 (다 끝낸 퀘스트의 뒷일. 목표가 없으면 저절로 닫히므로 나중에 바꾸면 늦다)
func track(id: String, special_key: String = "") -> void:
	quest_id = id
	special = special_key
	_special_n = -1
	_done_left = 0.0
	if not QuestBook.known(id):  # 처음 뜨는 퀘스트만 알린다 (맵을 다시 들어오거나 다시 부를 때는 조용히)
		QuestBook.entry(id)
		announce("QUEST_NEW", QuestBook.title(id))
		UiSfx.play("quest_new")
		_refresh(true)
	else:
		_refresh()


func untrack() -> void:
	quest_id = ""
	special = ""
	_done_left = 0.0  # 목표를 막 마친 때에 추적이 끝나도 다음 목표를 찾지 않게
	refresh_line()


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
	_done_left = done_s
	UiSfx.play("quest_goal")
	GameState.quests[quest_id]["goal"] = current() + 1


func _process(delta: float) -> void:
	if _alert_left > 0.0:
		_alert_left -= delta
		_alert.modulate.a = clampf(_alert_left / 0.3, 0.0, 1.0)
		if _alert_left <= 0.0:
			_alert.visible = false
	elif not _alerts.is_empty():
		_show_alert(_alerts.pop_front())
	if _done_left <= 0.0:
		return
	_done_left -= delta
	if _done_left <= 0.0:
		_refresh()


## 목표를 잠시 바꾼다 (key = ui.csv). 빈 글자면 원래 목표로 돌아간다. n = 글자의 {n} 자리에 넣을 수
func set_special(key: String, n: int = -1) -> void:
	if key != "" and key != special and quest_id != "":
		UiSfx.play("quest_goal")  # 목표가 바뀌었다 (남은 수만 바뀔 때는 조용히)
	special = key
	_special_n = n
	if quest_id != "":
		_done_left = 0.0
		_refresh()


## 지금 목표를 장부에 적고, 바뀌었으면 알린다. first = 방금 생긴 퀘스트 ("새 퀘스트" 알림이 이미 뜬다)
func _refresh(first: bool = false) -> void:
	if special == "" and current() >= goals().size():
		var id := quest_id
		untrack()
		all_done.emit(id)
		return
	if not QuestBook.is_done(quest_id):
		var goal := {"key": special, "n": maxi(0, _special_n)} if special != "" else {"i": current()}
		if QuestBook.note_goal(quest_id, goal) and not first:
			announce("QUEST_CHANGED", _goal_now())
	elif _goal_now() != _line.text:
		announce("QUEST_CHANGED", _goal_now())
	refresh_line()
