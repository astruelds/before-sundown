@tool
class_name QuestGiver
extends TownPerson
## 부 퀘스트를 맡기는 사람 (docs/script_review.md "부 퀘스트 목록"). 머리 위 회색 느낌표 = 맡길 일이 있다, 또는 다 해 왔다.
## 대사는 quests.json sub_quests의 offer(맡김)·wait(기다림)·thanks(고마움). 맡긴 동안에는 wait를,
## 끝난 뒤에는 bark_ch<장>_<mutter_id>를 가까이 온 테오에게 말풍선으로 한마디 한다.

signal started      # 방금 맡았다
signal finished     # 방금 끝냈다

@export var quest: String = ""
## 데려온 사람이 곁에 있어야 끝낼 수 있는 퀘스트 (8장 아이)
var waiting_near: bool = true

## 이야기가 먼저일 때: 말을 걸면 이것을 부른다. true를 돌려주면 부 퀘스트 대화는 하지 않는다
var story: Callable = Callable()


static func make(id: String, who: String, at: Vector2, col: Color) -> QuestGiver:
	var g := QuestGiver.new()
	g.quest = id
	g.name = who
	g.mutter_id = who.to_snake_case()
	g.position = at
	g.body_color = col
	return g


func _on_interact(_player: Player) -> void:
	if story.is_valid() and story.call():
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


## 맡길 일이 있거나 다 해 왔으면 회색 ! (이야기 담당이면 그 표시가 먼저)
func mark_kind() -> String:
	if mark == "" and (not QuestBook.known(quest) or (QuestBook.is_ready(quest) and waiting_near)):
		return "sub"
	return mark


func mutter_key() -> String:
	return str(GameData.get_quest(quest).get("wait", "")) if QuestBook.is_active(quest) else super()
