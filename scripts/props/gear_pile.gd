@tool
class_name GearPile
extends Node2D
## 빼앗은 도끼와 칼 더미 (4장 아침, 임시 그림). 위치(원점) = 더미 발밑. 그림이 생기면 _draw만 바꾼다.

## 쌓인 자루 수
@export_range(1, 8) var count: int = 4:
	set(v): count = v; queue_redraw()


func _draw() -> void:
	for i in count:
		var a := -0.5 + i * 0.32
		var from := Vector2(-22 + i * 3, -2 - i * 3)
		var tip := from + Vector2(40, 0).rotated(-0.15 + a * 0.4)
		draw_line(from, tip, Color(0.42, 0.3, 0.18), 4.0)
		draw_rect(Rect2(tip - Vector2(5, 6), Vector2(10, 12)), Color(0.58, 0.5, 0.45))
