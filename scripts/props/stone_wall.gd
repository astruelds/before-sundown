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
## 금이 더 커졌다 (4장 아침, 망자를 두목 건물로 보내지 못했을 때). cracked와 함께 쓴다
@export var worse: bool = false:
	set(v): worse = v; queue_redraw()
## 무너졌다 (4장 새벽): 지나갈 수 있고 돌무더기만 남는다
@export var broken: bool = false:
	set(v):
		broken = v
		if _shape:
			_shape.set_deferred("disabled", v)
		queue_redraw()
## 무너진 돌담 더미: 돌무더기처럼 보이지만 단단해서 지나갈 수 없다 (6장 폐교회 골목, 멧돼지가 부딪히는 곳)
@export var pile: bool = false:
	set(v): pile = v; queue_redraw()
@export var stone_color: Color = Color(0.55, 0.53, 0.5):
	set(v): stone_color = v; queue_redraw()


var _shape: CollisionShape2D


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
	_shape = cs
	cs.disabled = broken


func _draw() -> void:
	var line := Color(0.16, 0.13, 0.11)
	if broken:
		for i in int(size.x / 11.0):  # 양 끝에 많고 가운데는 낮은 돌무더기
			var x := -size.x / 2 + 6 + i * 11.0
			var edge := absf(x) / (size.x / 2)
			var r := 3.0 + 6.0 * edge + (i * 7 % 4)
			var at := Vector2(x, -4.0 - (i * 5 % 13))
			draw_circle(at, r + 1.0, line)
			draw_circle(at, r, stone_color.darkened(0.08 * (i % 3)))
		return
	if pile:  # 바닥 넓이 안을 뒤쪽부터 돌로 채우고, 가운데로 갈수록 높이 쌓는다
		var rows := maxi(2, int(size.y / 12.0))
		var cols := maxi(2, int(size.x / 13.0))
		for j in rows:
			for i in cols:
				var k := (i * 7 + j * 11) % 9
				var up := tall * 0.5 * (0.4 + 0.6 * sin(PI * (i + 0.5) / cols))
				var at := Vector2(-size.x / 2 + (i + 0.5) * size.x / cols + (k % 3 - 1) * 2.0, -size.y + (j + 0.5) * size.y / rows - up - k)
				var r := 8.0 + k * 0.6
				draw_circle(at, r + 1.5, line)
				draw_circle(at, r, stone_color.darkened(0.07 * (k % 4)))
				draw_circle(at + Vector2(-2, -2.5), r * 0.45, stone_color.lightened(0.14))
		return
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
			draw_polyline(PackedVector2Array([c, c + Vector2(7, 12), c + Vector2(-3, 22), c + Vector2(9, tall)]), Color(0.08, 0.06, 0.05), 5.0 if worse else 2.5)
		if worse:
			for k: float in [-0.42, -0.14, 0.2, 0.44]:
				var c := Vector2(size.x * k, 0)
				draw_polyline(PackedVector2Array([c, c + Vector2(-6, -11), c + Vector2(5, -20), c + Vector2(-4, -tall)]), Color(0.08, 0.06, 0.05), 3.0)
