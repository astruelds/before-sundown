class_name AshBiter
extends Node2D
## 1장 물리는 장면의 망자 (연출용 임시 그림, 싸우지 않는다). BiteScene이 움직인다.
## 몸을 작은 칸으로 나눠 그려서, 입가부터 잿빛이 번지고(gray) 금이 간 뒤(crack) 가루가 되어 흩어진다(crumble).
## 그림이 생기면 _draw만 바꾼다.

const CELL := 3.0

@export var body_size: Vector2 = Vector2(26, 52)
@export var body_color: Color = Color(0.36, 0.55, 0.32)

## 바라보는 쪽 (1 = 오른쪽, -1 = 왼쪽)
var face: float = 1.0
## 물려고 앞으로 숙인 정도 (0~1)
var lean: float = 0.0
## 굳었다: 비틀대지 않고 눈빛이 꺼진다
var frozen: bool = false
## 잿빛이 입가에서 온몸으로 번진 정도 (0~1)
var gray: float = 0.0
## 가루가 되어 흩어진 정도 (0~1)
var crumble: float = 0.0
var _time: float = randf() * 6.0


func _process(delta: float) -> void:
	if not frozen:
		_time += delta
	queue_redraw()


## 입 자리 (발밑 기준)
func mouth() -> Vector2:
	return Vector2(face * body_size.x * 0.4, -body_size.y + 15.0) + _shift(1.0)


## 높이 k(발 0 ~ 머리 1)에서 옆으로 기운 만큼: 비틀거림 + 물려고 숙임
func _shift(k: float) -> Vector2:
	return Vector2(sin(_time * 3.0) * 2.5 * k * (1.0 - lean) + face * 12.0 * lean * k, 5.0 * lean * k)


func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
	draw_circle(Vector2.ZERO, w * 0.45, Color(0, 0, 0, 0.5 * (1.0 - crumble)))
	draw_set_transform(Vector2.ZERO)
	var cols := int(w / CELL)
	var rows := int(h / CELL)
	var bite := Vector2(face * w * 0.4, -h + 15.0)
	for r in rows:
		for c in cols:
			var at := Vector2(-w / 2.0 + c * CELL, -h + r * CELL)
			_cell(at, at.distance_to(bite) / h, c + r * 31)
	# 뻗은 팔도 같은 칸으로
	for i in 7:
		_cell(Vector2(face * (w * 0.4 + i * CELL) - CELL / 2.0, -h + 21.0), 0.1 + i * 0.04, 900 + i)
	if gray < 0.12:
		var eye := Color(0.12, 0.1, 0.1) if frozen else Color(0.9, 0.12, 0.1)
		for x: float in [1.0, 8.0]:
			draw_rect(Rect2(Vector2(face * x - 1.5, -h + 9.0) + _shift(0.85), Vector2(3, 3)), eye)


## 칸 하나. far = 입가에서 떨어진 정도 (0~1): 가까운 칸부터 잿빛이 되고 가까운 칸부터 부서진다
func _cell(at: Vector2, far: float, id: int) -> void:
	var rough := fposmod(sin(id * 12.9898) * 43758.5453, 1.0)
	var gone := clampf((crumble - far * 0.55 - rough * 0.12) / 0.33, 0.0, 1.0)
	if gone >= 1.0:
		return
	var ash := clampf((gray * 1.25 - far) / 0.2, 0.0, 1.0)
	var col := body_color.lerp(Color(0.58, 0.62, 0.68).darkened(rough * 0.18), ash)
	if ash > 0.6 and rough < 0.17:
		col = Color(0.17, 0.17, 0.19)  # 갈라진 금
	col.a = 1.0 - gone
	var k := clampf(-at.y / body_size.y, 0.0, 1.0)
	var drift := Vector2((10.0 + 26.0 * rough) * gone, (-14.0 * rough + 18.0 * gone * k) * gone)
	draw_rect(Rect2(at + _shift(k) + drift, Vector2.ONE * CELL * (1.0 - 0.4 * gone)), col)
