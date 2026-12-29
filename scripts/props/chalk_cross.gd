@tool
class_name ChalkCross
extends Node2D
## 목사님이 왼쪽 벽에 분필로 그은 작은 십자가 (9장 수로, 임시 그림). 불빛이 닿아야 보인다. 따라가면 목사님에게 닿는다.


func _draw() -> void:
	var c := Color(0.95, 0.94, 0.88, 0.75)
	draw_line(Vector2(0.5, -9), Vector2(-0.5, 9), c, 2.5)
	draw_line(Vector2(-6, -3.5), Vector2(6, -2.5), c, 2.5)
