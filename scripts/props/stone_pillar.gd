@tool
class_name StonePillar
extends Node2D
## 돌기둥 (임시 그림). 막는 것은 밑에 깔린 벽 칸이고, 이 노드는 그림만 그린다. 위치 = 기둥 아래 가운데.

@export var height: float = 92.0:
	set(v): height = v; queue_redraw()


func _draw() -> void:
	var line := Color(0.13, 0.11, 0.1)
	var stone := Color(0.56, 0.5, 0.45)
	var body := Rect2(-13, -height + 10, 26, height - 18)
	draw_rect(body, stone)
	for x: float in [-6.0, 1.0, 8.0]:
		draw_line(Vector2(x, body.position.y), Vector2(x, body.end.y), stone.darkened(0.25), 2.0)
	draw_rect(body, line, false, 1.5)
	for r: Rect2 in [Rect2(-18, -10, 36, 10), Rect2(-18, -height, 36, 12)]:
		draw_rect(r, stone.lightened(0.12))
		draw_rect(r, line, false, 1.5)
