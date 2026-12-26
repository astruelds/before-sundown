@tool
class_name TiedRaider
extends Node2D
## 밧줄에 묶여 앉아 있는 약탈자 (4장 아침, 임시 색 네모). 위치(원점) = 앉은 자리. 그림이 생기면 _draw만 바꾼다.

@export var body_color: Color = Color(0.55, 0.35, 0.3):
	set(v): body_color = v; queue_redraw()
## 두목: 몸이 크고 눈 밑이 시커멓다 (밤새 한숨도 못 잤다)
@export var is_chief: bool = false:
	set(v): is_chief = v; queue_redraw()
## 옆 사람과 이어진 밧줄 끝 (이 노드에서 잰 자리, 0이면 없음)
@export var rope_to: Vector2 = Vector2.ZERO:
	set(v): rope_to = v; queue_redraw()


func _draw() -> void:
	var line := Color(0.15, 0.1, 0.08)
	var rope := Color(0.78, 0.66, 0.42)
	var k := 1.2 if is_chief else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
	draw_circle(Vector2.ZERO, 16 * k, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2.ZERO)
	if rope_to != Vector2.ZERO:
		draw_line(Vector2(0, -10), rope_to + Vector2(0, -10), rope, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	draw_rect(Rect2(-15, -8, 30, 10), body_color.darkened(0.25))  # 접은 다리
	draw_rect(Rect2(-12, -26, 24, 20), body_color)
	draw_rect(Rect2(-12, -26, 24, 20), line, false, 1.0)
	for y: float in [-21.0, -16.0, -11.0]:
		draw_line(Vector2(-13, y), Vector2(13, y), rope, 2.0)
	draw_circle(Vector2(0, -34), 10, Color(0.85, 0.7, 0.58))
	if is_chief:
		for x: float in [-4.0, 4.0]:
			draw_circle(Vector2(x, -34), 1.5, line)
			draw_line(Vector2(x - 2.5, -31), Vector2(x + 2.5, -31), Color(0.25, 0.18, 0.28), 2.0)
	draw_set_transform(Vector2.ZERO)
