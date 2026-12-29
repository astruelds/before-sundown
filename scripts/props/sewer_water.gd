@tool
class_name SewerWater
extends Node2D
## 지하 수로 바닥의 좁은 물길 (임시 그림). 얕아서 걸어 지나갈 수 있고, 등잔 빛이 물결에 어른거린다.
## rects = 칸 단위 x, y, 너비, 높이 …

@export var rects: PackedInt32Array = PackedInt32Array():
	set(v): rects = v; queue_redraw()

var _t: float = 0.0
var _left: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	_left -= delta
	if _left <= 0.0:
		_left = 0.14
		queue_redraw()


func _draw() -> void:
	for i in range(0, rects.size() - 3, 4):
		var r := Rect2(rects[i] * 32, rects[i + 1] * 32, rects[i + 2] * 32, rects[i + 3] * 32)
		draw_rect(r, Color(0.17, 0.27, 0.31))
		draw_rect(r, Color(0.12, 0.17, 0.2), false, 2.0)
		var along := maxf(r.size.x, r.size.y)
		for k in int(along / 40.0):
			var s := fmod(k * 40.0 + _t * 10.0, along - 16.0)
			var c := Color(0.62, 0.66, 0.5, 0.28 + 0.2 * sin(_t * 2.6 + k * 1.7))
			var side := 7.0 + fmod(k * 11.0, 16.0)
			if r.size.x >= r.size.y:
				draw_line(r.position + Vector2(s, side), r.position + Vector2(s + 14, side), c, 2.0)
			else:
				draw_line(r.position + Vector2(side, s), r.position + Vector2(side + 6, s), c, 2.0)
