@tool
class_name StoneWall
extends StaticBody2D
## 돌담 (4장 오크링 교회 담, 임시 색 네모). 위치(원점) = 담 발밑 아래쪽 가운데.
## 1번 층(world)이라 테오·망자가 못 지나가고 눈의 선도 막는다. 그림이 생기면 _draw만 바꾼다.

## 바닥에 닿는 넓이 (가로 × 깊이, 픽셀)
@export var size: Vector2 = Vector2(200, 20):
	set(v): size = v; queue_redraw()
## 앞면 높이 (픽셀)
@export var tall: float = 40.0:
	set(v): tall = v; queue_redraw()
## 금이 간 담 (약탈자들이 항아리를 던지는 곳)
@export var cracked: bool = false:
	set(v): cracked = v; queue_redraw()
@export var stone_color: Color = Color(0.55, 0.53, 0.5):
	set(v): stone_color = v; queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y / 2.0)
	add_child(cs)


func _draw() -> void:
	var line := Color(0.16, 0.13, 0.11)
	draw_rect(Rect2(-size.x / 2, -size.y - tall, size.x, size.y), stone_color.lightened(0.15))  # 윗면
	var front := Rect2(-size.x / 2, -tall, size.x, tall)
	draw_rect(front, stone_color)
	for x in range(1, int(size.x / 24.0)):
		var y0 := -tall if x % 2 == 0 else -tall / 2.0
		draw_line(Vector2(-size.x / 2 + x * 24.0, y0), Vector2(-size.x / 2 + x * 24.0, y0 + tall / 2.0), line.lightened(0.25), 1.0)
	draw_line(Vector2(-size.x / 2, -tall / 2), Vector2(size.x / 2, -tall / 2), line.lightened(0.25), 1.0)
	draw_rect(Rect2(-size.x / 2, -size.y - tall, size.x, size.y + tall), line, false, 1.0)
	if cracked:
		for k: float in [-0.3, 0.05, 0.32]:
			var c := Vector2(size.x * k, -tall)
			draw_polyline(PackedVector2Array([c, c + Vector2(7, 12), c + Vector2(-3, 22), c + Vector2(9, tall)]), Color(0.08, 0.06, 0.05), 2.5)
