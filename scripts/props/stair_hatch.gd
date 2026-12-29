@tool
class_name StairHatch
extends Interactable
## 지하로 오르내리는 돌계단 (임시 그림). 어디로 가는지는 맵이 interacted 시그널을 듣고 정한다.

## 켜면 위로 올라가는 계단 (빛이 들어온다)
@export var up: bool = false


func _init() -> void:
	prompt_offset = Vector2(0, -52)


func _draw() -> void:
	draw_rect(Rect2(-26, -34, 52, 34), Color(0.3, 0.28, 0.27))
	for i in 4:
		var c := Color(0.62, 0.58, 0.52) if up else Color(0.5, 0.47, 0.43)
		draw_rect(Rect2(-22, -32 + i * 8, 44, 6), c.darkened(0.16 * (i if up else 3 - i)))
	draw_rect(Rect2(-26, -34, 52, 34), Color(0.13, 0.11, 0.1), false, 2.0)
