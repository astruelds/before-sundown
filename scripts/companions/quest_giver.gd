@tool
class_name QuestGiver
extends TownPerson
## 부 퀘스트를 맡기는 사람 (docs/script_review.md "부 퀘스트 목록"). 머리 위 회색 느낌표 = 맡길 일이 있다, 회색 물음표 = 맡겼다 (다 했으면 밝게).
## 대사는 quests.json sub_quests의 offer(맡김)·wait(기다림)·thanks(고마움). 끝난 뒤에는 thanks의 마지막 말만 다시 한다.

signal started      # 방금 맡았다
signal finished     # 방금 끝냈다

@export var quest: String = ""
## 데려온 사람이 곁에 있어야 끝낼 수 있는 퀘스트 (8장 아이)
var waiting_near: bool = true

## 이야기가 먼저일 때: 말을 걸면 이것을 부른다. true를 돌려주면 부 퀘스트 대화는 하지 않는다
var story: Callable = Callable()
## 이야기 표시 (금색 물음표). 비어 있지 않으면 회색 표시 대신 그린다
var story_mark: String = ""

const GRAY := Color(0.72, 0.73, 0.77)


static func make(id: String, who: String, at: Vector2, col: Color) -> QuestGiver:
	var g := QuestGiver.new()
	g.quest = id
	g.name = who
	g.position = at
	g.body_color = col
	return g


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		OverHead.attach_text(self, _draw_mark)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() and Engine.get_process_frames() % 10 == 0:
		queue_redraw()  # 물건을 다 모았으면 표시가 밝아진다


func _on_interact(_player: Player) -> void:
	if story.is_valid() and story.call():
		queue_redraw()
		return
	var q := GameData.get_quest(quest)
	if not QuestBook.known(quest):
		DialogBox.play(get_tree(), str(q.get("offer", "")), func():
			QuestBook.start(quest)
			started.emit())
	elif QuestBook.is_ready(quest) and waiting_near:
		DialogBox.play(get_tree(), str(q.get("thanks", "")), func():
			QuestBook.finish_sub(quest)
			finished.emit())
	elif QuestBook.is_active(quest):
		DialogBox.play(get_tree(), str(q.get("wait", "")))
	elif dialogue_id != "":
		DialogBox.play(get_tree(), dialogue_id)
	queue_redraw()


func _draw_mark(c: CanvasItem) -> void:
	if not can_talk or not enabled:
		return
	var mark := ""
	var col := GRAY
	if story_mark != "":
		mark = story_mark
		col = QuestTracker.GOLD
	elif not QuestBook.known(quest):
		mark = "!"
	elif QuestBook.is_active(quest):
		mark = "?"
		col = Color(0.95, 0.95, 0.98) if QuestBook.is_ready(quest) else GRAY.darkened(0.3)
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if mark == "" or (p and p.global_position.distance_to(global_position) <= get_range_px()):
		return  # 가까이 가면 [G] 말 걸기 안내가 그 자리에 뜬다
	var at := Vector2(-6, -tall - 14)
	c.draw_string_outline(ThemeDB.fallback_font, at, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0.08, 0.08, 0.12))
	c.draw_string(ThemeDB.fallback_font, at, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
