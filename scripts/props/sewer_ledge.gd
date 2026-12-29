@tool
class_name SewerLedge
extends StaticBody2D
## 배수조 방 북쪽 벽의 좁은 난간 (9장, 임시 그림). 목사님과 젊은이 둘이 여기 몰려 있다. 위치 = 난간 앞면 아래 가운데.

@export var size: Vector2 = Vector2(300, 34):
	set(v): size = v; queue_redraw()
@export var height: float = 40.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var s := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(size.x, size.y + height)
	s.shape = box
	s.position = Vector2(0, -box.size.y / 2.0)
	add_child(s)


func _draw() -> void:
	var line := Color(0.13, 0.12, 0.12)
	var top := Rect2(-size.x / 2.0, -height - size.y, size.x, size.y)
	var face := Rect2(-size.x / 2.0, -height, size.x, height)
	draw_rect(face, Color(0.36, 0.35, 0.36))
	draw_rect(top, Color(0.56, 0.54, 0.52))
	for k in range(1, 6):
		draw_line(Vector2(face.position.x + size.x * k / 6.0, -height), Vector2(face.position.x + size.x * k / 6.0, 0), line, 1.0)
	draw_rect(face, line, false, 2.0)
	draw_rect(top, line, false, 2.0)
