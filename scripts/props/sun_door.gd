@tool
class_name SunDoor
extends StaticBody2D
## 해의 자물쇠가 여는 돌문 (임시 그림). 위치 = 문 아래 가운데. 열리면 위로 밀려 올라간다.

@export var size: Vector2 = Vector2(96, 64):
	set(v): size = v; queue_redraw()
@export var open_s: float = 1.4
## 처음부터 열려 있다 (보스 방 문: 싸움이 시작되면 닫힌다)
@export var start_open: bool = false

var _open: float = 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y / 2)
	add_child(_shape)
	if start_open:
		_open = 1.0
		_shape.disabled = true


func is_open() -> bool:
	return _open >= 1.0


func open() -> void:
	NoiseBus.make_noise(global_position, 6.0)
	var t := create_tween()
	t.tween_method(func(v: float):
		_open = v
		queue_redraw(), 0.0, 1.0, open_s)
	await t.finished
	open_now()


## 쿵 닫힌다 (바로 막고, 그림은 빠르게 내려온다)
func close() -> void:
	NoiseBus.make_noise(global_position, 6.0)
	_shape.set_deferred("disabled", false)
	var t := create_tween()
	t.tween_method(func(v: float):
		_open = v
		queue_redraw(), 1.0, 0.0, 0.3)


func open_now() -> void:
	_open = 1.0
	if _shape == null:
		await ready
	_shape.set_deferred("disabled", true)
	queue_redraw()


func _draw() -> void:
	var h := size.y * (1.0 - _open)
	if h < 1.0:
		return
	var r := Rect2(-size.x / 2, -size.y, size.x, h)
	draw_rect(r, Color(0.45, 0.4, 0.36))
	draw_rect(r, Color(0.13, 0.11, 0.1), false, 3.0)
	if h > 44.0:
		var c := Vector2(0, -size.y + h / 2)
		draw_arc(c, 13, 0, TAU, 20, Color(0.78, 0.6, 0.3), 3.0)
		for k in 8:
			var d := Vector2.from_angle(TAU * k / 8.0)
			draw_line(c + d * 16, c + d * 22, Color(0.78, 0.6, 0.3), 2.0)
