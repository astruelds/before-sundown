class_name FerryBoat
extends Node2D
## 나룻배 (8장, 임시 그림). 노(rowing)를 저으면 노가 움직인다.

var rowing: bool = false
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var bob := sin(_time * 1.8) * 2.0
	var line := Color(0.2, 0.13, 0.08)
	var hull := PackedVector2Array([Vector2(-120, -34 + bob), Vector2(120, -34 + bob), Vector2(96, 26 + bob), Vector2(-96, 26 + bob)])
	draw_colored_polygon(hull, Color(0.5, 0.35, 0.21))
	draw_colored_polygon(PackedVector2Array([Vector2(-108, -28 + bob), Vector2(108, -28 + bob), Vector2(92, 6 + bob), Vector2(-92, 6 + bob)]), Color(0.38, 0.26, 0.16))
	hull.append(hull[0])
	draw_polyline(hull, line, 2.0)
	for s: float in [-46.0, 46.0]:
		var sweep := sin(_time * 3.0) * 26.0 if rowing else 0.0
		draw_line(Vector2(s, 4 + bob), Vector2(s + sweep, 48 + bob), Color(0.66, 0.5, 0.3), 4.0)
