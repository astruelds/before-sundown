@tool
class_name SealMural
extends Interactable
## 봉인의 방 벽화 — 다섯 겹의 원 (docs/script_review.md 5장, docs/art/puzzle/hierarchy_mural.png). 위치 = 벽 아래 가운데.
## G = 글귀 여덟 줄을 읽는다 (읽을거리 mural_five_rings). 처음 읽으면 테오가 깨닫는 말을 하고, 그 뒤에야 수도사 품의 성물이 빛난다.

signal read_first

const FLAG := "ch5_seal_mural"
const PAPER := "mural_five_rings"


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_LOOK"
	prompt_offset = Vector2(0, -40)


static func is_read() -> bool:
	return GameState.flags.has(FLAG)


func _on_interact(_player: Player) -> void:
	var first := not is_read()
	GameState.add_readable(PAPER)
	ReadablePopup.find(get_tree()).open(PAPER, func():
		if not first:
			return
		GameState.flags[FLAG] = true
		queue_redraw()
		DialogBox.play(get_tree(), "ch5_seal_mural_teo", func(): read_first.emit()))


func _draw() -> void:
	var line := Color(0.12, 0.1, 0.1)
	draw_rect(Rect2(-80, -168, 160, 158), Color(0.43, 0.4, 0.37))
	draw_rect(Rect2(-80, -168, 160, 158), line, false, 2.0)
	var foot := Vector2(0, -18)   # 다섯 원이 맞닿은 아래 한 점
	var radii: Array[float] = [70.0, 55.0, 40.0, 25.0, 13.0]
	for r in radii:
		draw_arc(foot + Vector2(0, -r), r, 0, TAU, 40, line, 2.0, true)
	var lit := not Engine.is_editor_hint() and is_read()
	var top := foot + Vector2(0, -124)
	for i in (4 if lit else 2):  # 신: 원반 없는 빛줄기
		draw_circle(top, 7.0 + i * 5.0, Color(1.0, 0.85, 0.4, 0.13))
	for k in 8:
		var d := Vector2.from_angle(TAU * k / 8.0)
		draw_line(top + d * 2.0, top + d * (11.0 if k % 2 == 0 else 7.0), Color(1.0, 0.86, 0.42), 2.0)
	var s := foot + Vector2(0, -94)  # 령: 불꽃처럼 피어오르는 연기
	draw_polyline(PackedVector2Array([s + Vector2(0, 7), s + Vector2(-5, 1), s + Vector2(1, -8), s + Vector2(5, 0), s + Vector2(0, 7), s + Vector2(9, 6), s + Vector2(8, 1)]), line, 1.8)
	var m := foot + Vector2(0, -64)  # 사람과 짐승
	draw_circle(m + Vector2(0, -8), 2.6, line)
	draw_line(m + Vector2(0, -6), m + Vector2(0, 1), line, 1.8)
	draw_polyline(PackedVector2Array([m + Vector2(-6, -9), m + Vector2(0, -3), m + Vector2(6, -9)]), line, 1.8)
	draw_line(m + Vector2(-8, 6), m + Vector2(8, 5), line, 3.0)
	for x: float in [-7.0, -3.0, 4.0, 7.0]:
		draw_line(m + Vector2(x, 6), m + Vector2(x, 11), line, 1.5)
	var p := foot + Vector2(0, -34)  # 싹
	draw_line(p + Vector2(0, 7), p + Vector2(0, -7), line, 1.8)
	for y: float in [3.0, -3.0]:
		draw_line(p + Vector2(0, y), p + Vector2(-6, y - 4), line, 1.8)
		draw_line(p + Vector2(0, y - 2), p + Vector2(6, y - 6), line, 1.8)
	var g := foot + Vector2(0, -12)  # 모난 돌
	draw_polyline(PackedVector2Array([g + Vector2(-7, 3), g + Vector2(-3, -5), g + Vector2(4, -5), g + Vector2(7, 1), g + Vector2(3, 6), g + Vector2(-4, 6), g + Vector2(-7, 3)]), line, 1.8)
