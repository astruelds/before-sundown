class_name TargetMarker
extends Node2D
## 대상으로 지정한 망자 발밑의 표시 (1-6). 붉은 타원이 천천히 숨 쉬듯 커졌다 작아진다.
## 망자의 자식으로 붙고 show_behind_parent라서 망자 몸보다 뒤(바닥 쪽)에 그려진다.

@export var radius: Vector2 = Vector2(20, 8)
@export var color: Color = Color(0.95, 0.25, 0.15, 0.9)
## 숨 쉬는 빠르기 (초당 횟수)
@export var pulse_hz: float = 1.5

var _t: float = 0.0


func _ready() -> void:
	show_behind_parent = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var k := 1.0 + 0.12 * sin(_t * TAU * pulse_hz)
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append((Vector2(cos(a) * radius.x, sin(a) * radius.y) * k).round())
	draw_polyline(pts, Color(0.1, 0.02, 0.02, color.a * 0.6), 3.0)  # 어두운 테두리 (풀밭에서도 보이게)
	draw_polyline(pts, color, 1.0)
