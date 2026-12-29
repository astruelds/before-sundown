@tool
class_name IronGate
extends StaticBody2D
## 쇠창살 문·쇠문·성문 (9장, 임시 그림). 위치 = 문 아래 가운데. 열리면 위로 올라가고 길이 트인다.

@export var size: Vector2 = Vector2(96, 64):
	set(v): size = v; queue_redraw()
## 0 = 쇠창살, 1 = 쇠문, 2 = 성문
@export_enum("bars", "iron", "city") var look: int = 0:
	set(v): look = v; queue_redraw()
@export var start_open: bool = false
@export var open_s: float = 0.9

var _open: float = 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(size.x, size.y if look == 0 else 28.0)
	_shape.shape = box
	_shape.position = Vector2(0, -box.size.y / 2.0)
	_shape.disabled = start_open
	add_child(_shape)
	_open = 1.0 if start_open else 0.0


func open() -> void:
	SfxCue.play(get_parent(), global_position, "iron_gate")
	_shape.set_deferred("disabled", true)
	_slide(1.0, open_s)


func close() -> void:
	SfxCue.play(get_parent(), global_position, "iron_gate")
	_shape.set_deferred("disabled", false)
	_slide(0.0, 0.25)


func open_now() -> void:
	_shape.set_deferred("disabled", true)
	_open = 1.0
	queue_redraw()


func _slide(to: float, seconds: float) -> void:
	create_tween().tween_method(func(v: float):
		_open = v
		queue_redraw(), _open, to, seconds)


func _draw() -> void:
	var h := size.y * (1.0 - _open)
	if h < 2.0:
		return
	var line := Color(0.12, 0.1, 0.1)
	var r := Rect2(-size.x / 2.0, -size.y, size.x, h)
	var iron := Color(0.42, 0.43, 0.47)
	if look == 0:
		var n := maxi(3, int(size.x / 12.0))
		for i in n:
			var x := r.position.x + 4.0 + (size.x - 8.0) * i / (n - 1)
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), line, 6.0)
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), iron, 3.0)
		var y := r.position.y + 10.0
		while y < r.end.y:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), iron.darkened(0.2), 3.0)
			y += 26.0
		return
	draw_rect(r, iron.darkened(0.25) if look == 1 else Color(0.42, 0.29, 0.18))
	if look == 2:
		for i in range(1, 8):
			draw_line(Vector2(r.position.x + size.x * i / 8.0, r.position.y), Vector2(r.position.x + size.x * i / 8.0, r.end.y), line, 2.0)
	for k in 3:
		var y := r.position.y + h * (0.18 + 0.32 * k)
		draw_rect(Rect2(r.position.x, y - 4, size.x, 8), iron)
		for i in 5:
			draw_circle(Vector2(r.position.x + size.x * (i + 0.5) / 5.0, y), 2.5, line)
	draw_rect(r, line, false, 3.0)
