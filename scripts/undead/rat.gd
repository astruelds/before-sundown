@tool
class_name Rat
extends Undead
## 변이 쥐 떼의 한 마리 (9장, 임시 그림). 움직임은 망자의 것을 그대로 쓰고 그림만 낮고 작게 그린다. HP가 적고 여럿이 몰려온다.

signal fell   # 완전히 쓰러졌다 (한 번)

var _told: bool = false


func _init() -> void:
	attack_range_m = 0.8
	windup_s = 0.45
	recover_s = 0.8


func _on_dead_process(delta: float) -> void:
	if not _will_revive and not _told:
		_told = true
		fell.emit()
	super._on_dead_process(delta)


func _draw_shape(white: float, dark: float) -> void:
	var col := body_color
	if state == State.STAND and ai == AI.WINDUP:
		col = col.lerp(Color(0.95, 0.85, 0.3), 0.5)
	elif state == State.STAND and ai == AI.SWING:
		col = col.lerp(Color(0.9, 0.2, 0.15), 0.6)
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var line := Color(0.1, 0.08, 0.1)
	var s := 1.0 if _facing.x >= 0.0 else -1.0
	var wag := sin(Time.get_ticks_msec() / 90.0 + position.x) * 3.0
	draw_polyline(PackedVector2Array([Vector2(-11 * s, -7), Vector2(-19 * s, -9 + wag), Vector2(-26 * s, -7)]), Color(0.72, 0.5, 0.52), 2.0)
	draw_set_transform(Vector2(0, -8), 0.0, Vector2(1.6, 1.0))
	draw_circle(Vector2.ZERO, 8, line)
	draw_circle(Vector2.ZERO, 7, col)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(13 * s, -9), 6, line)
	draw_circle(Vector2(13 * s, -9), 5, col.lightened(0.06))
	draw_circle(Vector2(10 * s, -15), 3, Color(0.72, 0.5, 0.52))
	draw_rect(Rect2(14 * s - 1, -11, 3, 3), Color(0.95, 0.15, 0.12))


func eye_offsets() -> Array[Vector2]:
	return []
