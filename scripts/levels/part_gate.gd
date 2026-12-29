@tool
class_name PartGate
extends Node2D
## 부와 부 사이의 길목 (docs/game_data.md 13-1 "돌아올 수 없는 길", progression.json part_close).
## 테오가 이 네모에 들어오면 "이 길을 지나면 돌아올 수 없다"를 묻고, 그 부의 남은 서브 퀘스트 수를 보여 준다.
##   - 취소: 네모 밖으로 나갔다 다시 들어와야 또 묻는다
##   - 지나간다: flags["part1_closed"]처럼 적고 crossed를 보낸다 (길이 닫히는 장면은 맵이 맡는다)

signal crossed

## 닫히는 부
@export var part: int = 1
@export var size: Vector2 = Vector2(48, 200):
	set(v): size = v; queue_redraw()

var _asked: bool = false


static func flag(of_part: int) -> String:
	return "part%d_closed" % of_part


static func is_closed(of_part: int) -> bool:
	return GameState.flags.get(flag(of_part), false)


## 그 부에서 아직 끝내지 않은 부 퀘스트 수 (맵이 아직 없는 장의 것은 세지 않는다)
static func subs_left(of_part: int) -> int:
	var range_: Array = GameData.progression.get("parts", {}).get(str(of_part), [0, -1])
	var n := 0
	for q: Dictionary in GameData.quests_all.get("sub_quests", []):
		var ch := int(q.get("chapter", 0))
		if q.get("playable", false) and ch >= int(range_[0]) and ch <= int(range_[1]) \
				and not QuestBook.is_done(q["id"]):
			n += 1
	return n


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or is_closed(part):
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var inside := Rect2(global_position - size / 2.0, size).has_point(p.global_position)
	if not inside:
		_asked = false
		return
	if _asked or p.pose != "" or p.health.is_down() or p.dodge.is_rolling() or get_tree().paused:
		return
	_asked = true
	var lines: Array[String] = [tr("PART_CLOSE_ASK")]
	var left := subs_left(part)
	if left > 0:
		lines.append(tr("PART_CLOSE_SUBS").replace("{n}", str(left)))
	ConfirmWindow.ask(get_tree(), lines, tr("PART_CLOSE_GO"), func():
		GameState.flags[flag(part)] = true
		QuestBook.close_part(part)
		print("%d부가 닫힘" % part)
		crossed.emit())


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size / 2.0, size), Color(1.0, 0.6, 0.2, 0.35))
