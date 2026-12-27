@tool
class_name CaveMouth
extends Interactable
## 동굴 입구 (임시 그림: 돌 테두리 + 까만 아치 + 새겨진 십자가). 위치 = 문턱 가운데.
## enabled가 켜져야 [G] 들어가기가 뜬다. 누르면 interacted 신호 (맵이 어디로 갈지 정한다). 그림이 생기면 _draw만 바꾼다.

@export var size: Vector2 = Vector2(104, 100):
	set(v): size = v; queue_redraw()


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_ENTER_CAVE"
	prompt_offset = Vector2(0, -130)


func _arch(w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(w / 2, 0)])
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector2(cos(a) * w / 2, -h + w / 2 - sin(a) * w / 2))
	pts.append(Vector2(-w / 2, 0))
	return pts


func _draw() -> void:
	draw_colored_polygon(_arch(size.x + 28, size.y + 16), Color(0.5, 0.48, 0.45))
	draw_polyline(_arch(size.x + 28, size.y + 16), Color(0.16, 0.13, 0.11), 2.0)
	draw_colored_polygon(_arch(size.x, size.y), Color(0.04, 0.03, 0.06))
	for x: float in [-1.0, 1.0]:  # 수도사들이 새긴 작은 십자가
		var c := Vector2(x * (size.x / 2 + 7), -size.y * 0.45)
		draw_line(c + Vector2(0, -9), c + Vector2(0, 11), Color(0.92, 0.84, 0.6), 3.0)
		draw_line(c + Vector2(-5, -3), c + Vector2(5, -3), Color(0.92, 0.84, 0.6), 3.0)
