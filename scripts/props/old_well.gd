@tool
class_name OldWell
extends StaticBody2D
## 돌우물 (임시 그림): 돌 둘레 + 나무 기둥과 지붕 + 두레박. 부딪히는 바닥은 스스로 만든다.
## 위치 = 우물 아래 가운데. cloth = 턱에 걸쳐 둔 피 묻은 헌 붕대 (4장 우물가 장면)

@export var width: float = 52.0

var cloth: bool = false:
	set(v): cloth = v; queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var foot := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 22)
	foot.shape = box
	foot.position = Vector2(0, -11)
	add_child(foot)


func _draw() -> void:
	var stone := Color(0.55, 0.54, 0.52)
	var line := Color(0.2, 0.18, 0.17)
	var wood := Color(0.42, 0.29, 0.17)
	var w := width / 2.0
	for x: float in [-w + 3.0, w - 7.0]:
		draw_rect(Rect2(x, -76, 4, 52), wood)
	draw_colored_polygon(PackedVector2Array([Vector2(-w - 6, -70), Vector2(0, -92), Vector2(w + 6, -70)]), wood.darkened(0.15))
	draw_line(Vector2(0, -72), Vector2(0, -44), line, 1.0)
	draw_rect(Rect2(-5, -46, 10, 10), wood.lightened(0.15))
	draw_rect(Rect2(-w, -28, width, 28), stone)
	draw_rect(Rect2(-w, -32, width, 9), stone.lightened(0.18))
	draw_rect(Rect2(-w + 6, -30, width - 12, 5), Color(0.1, 0.14, 0.2))
	for i in 4:
		draw_line(Vector2(-w + 8 + i * 12, -22 + (i % 2) * 10), Vector2(-w + 18 + i * 12, -22 + (i % 2) * 10), line, 1.0)
	draw_rect(Rect2(-w, -32, width, 32), line, false, 1.0)
	if cloth:
		draw_rect(Rect2(w - 15, -33, 10, 17), Color(0.82, 0.76, 0.68))
		draw_rect(Rect2(w - 13, -28, 6, 7), Color(0.6, 0.14, 0.12))
