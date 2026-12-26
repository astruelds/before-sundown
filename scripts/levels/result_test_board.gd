class_name ResultTestBoard
extends Interactable
## 시험용 팻말: G를 누를 때마다 별 평가 화면을 차례로 보여 준다 (4장 ★ → ★★ → ★★★ → 실패 → 6장 미션 완료).
## 본편 맵에는 놓지 않는다. 미션을 만들면 미션이 MissionResult를 직접 부른다.

var _turn: int = 0


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TEST_RESULT"
	prompt_offset = Vector2(0, -60)


func _on_interact(_player: Player) -> void:
	var ui := MissionResult.find(get_tree())
	match _turn:
		0, 1, 2: ui.show_result("M04", _turn + 1, {"bonus": _turn == 2})
		3: ui.show_fail("M04", func(choice: String):
			print("실패 뒤 고름: ", choice)
			if choice == "continue":
				ui.show_result("M04", 3, {"continued": true}))
		4: ui.show_result("M06A", 0, {"extra_xp": 5 * 3 + 2 * 4})
	_turn = (_turn + 1) % 5


func _draw() -> void:
	draw_rect(Rect2(-3, -30, 6, 30), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(-22, -48, 44, 22), Color(0.62, 0.46, 0.28))
	draw_rect(Rect2(-22, -48, 44, 22), Color(0.2, 0.13, 0.08), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-15, -31), "★★★", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.85, 0.3))
