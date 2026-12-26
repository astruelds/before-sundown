class_name PlanTestBoard
extends Interactable
## 시험용 팻말: G = 핍과 작전 회의 (4장). 작전을 정한 뒤에는 G를 누를 때마다 목표 하나를 마친 것으로 친다.
## 본편 맵에는 놓지 않는다. 오크링 맵(2단계)에서는 핍에게 말을 걸면 열린다.


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TEST_PLAN"
	prompt_offset = Vector2(0, -60)


func _on_interact(_player: Player) -> void:
	var tracker := QuestTracker.find(get_tree())
	if tracker.quest_id != "":
		tracker.complete()
		return
	_say("ch4_plan_open", func():
		PlanWindow.find(get_tree()).open("M04", func(_answers: Dictionary):
			_say("ch4_plan_close", func(): tracker.track("M04"))))


## dialogue.json의 핍 대사를 대화창으로
func _say(id: String, then: Callable) -> void:
	var lines: Array = []
	for l: Dictionary in GameData.dialogue.get(id, {}).get("lines", []):
		var en := TranslationServer.get_locale().begins_with("en")
		lines.append({"name": tr("NAME_PIP"), "text": TextUtil.fill(str(l.get("en" if en else "ko", "")))})
	DialogBox.find(get_tree()).show_lines(lines, then)


func _draw() -> void:
	draw_rect(Rect2(-3, -30, 6, 30), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(-22, -48, 44, 22), Color(0.62, 0.46, 0.28))
	draw_rect(Rect2(-22, -48, 44, 22), Color(0.2, 0.13, 0.08), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-14, -31), "작전", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.15, 0.1, 0.06))
