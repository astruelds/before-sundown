@tool
class_name ColorProp
extends StaticBody2D
## 그림이 생기기 전까지 쓰는 "색 네모 소품" (집, 나무, 십자가 탑, 무덤 …).
## 이 노드의 위치(원점) = 소품의 **발밑 가운데**. 그래서 Y Sort가 발밑끼리 비교해 앞뒤를 정한다.
## 그림은 원점에서 위로 그린다. 부딪히는 곳(CollisionShape2D)은 발밑 띠만 — 테오가 집 뒤로 걸어갈 수 있게.
## @tool이라 에디터에서도 색 네모가 보이고, 값을 바꾸면 바로 다시 그려진다.

enum Shape { BOX, TREE, CROSS, GRAVE, PILLAR, BUCKET, POT, TENT }

@export var shape: Shape = Shape.BOX:
	set(v): shape = v; queue_redraw()
## 몸 크기(픽셀). 가로 x 세로. 원점에서 위로 이만큼.
@export var body_size: Vector2 = Vector2(64, 64):
	set(v): body_size = v; queue_redraw()
@export var body_color: Color = Color(0.55, 0.45, 0.35):
	set(v): body_color = v; queue_redraw()
## 윗부분 색 (집 = 지붕, 나무 = 잎, 십자가 탑 = 십자가)
@export var top_color: Color = Color(0.6, 0.3, 0.2):
	set(v): top_color = v; queue_redraw()
## 이름표 (에디터·시험용, 그림이 생기면 지운다)
@export var label: String = "":
	set(v): label = v; queue_redraw()
## 재질 (부딪힘 소리, player.json noise_m.bump): "" 보통 '쿵' / metal·pottery·bucket·bottle은 1.5배 '쨍그랑'
@export var material_kind: String = ""

const OUTLINE := Color(0.16, 0.12, 0.09)


func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	match shape:
		Shape.BOX:  # 집: 아래 벽 + 위 지붕 + 문
			var roof_h := h * 0.45
			_rect(Rect2(-w / 2, -h + roof_h, w, h - roof_h), body_color)
			_rect(Rect2(-w / 2 - 8, -h, w + 16, roof_h), top_color)
			_rect(Rect2(-14, -48, 28, 48), body_color.darkened(0.5))  # 문 (높이 약 48)
		Shape.TREE:  # 나무: 줄기 + 둥근 잎
			_rect(Rect2(-6, -h * 0.4, 12, h * 0.4), body_color)
			draw_circle(Vector2(0, -h * 0.65), w / 2, top_color)
			draw_arc(Vector2(0, -h * 0.65), w / 2, 0, TAU, 32, OUTLINE, 1.0)
		Shape.CROSS:  # 십자가 탑: 돌 받침 + 기둥 + 십자가
			_rect(Rect2(-w / 2, -24, w, 24), body_color)
			_rect(Rect2(-6, -h, 12, h - 24), body_color.lightened(0.15))
			_rect(Rect2(-22, -h + 16, 44, 10), top_color)
			_rect(Rect2(-5, -h - 8, 10, 40), top_color)
		Shape.GRAVE:  # 무덤: 흙 둔덕 + 비석
			_rect(Rect2(-w / 2, -12, w, 12), body_color)
			_rect(Rect2(-8, -h, 16, h - 6), top_color)
		Shape.BUCKET:  # 쇠 양동이: 아래가 좁은 통 + 테 + 손잡이
			draw_colored_polygon(PackedVector2Array([Vector2(-w / 2, -h), Vector2(w / 2, -h), Vector2(w / 2 - 3, 0), Vector2(-w / 2 + 3, 0)]), body_color)
			_rect(Rect2(-w / 2, -h, w, 3), top_color)
			_rect(Rect2(-w / 2 + 2, -h * 0.45, w - 4, 2), top_color)
			draw_arc(Vector2(0, -h), w * 0.4, PI, TAU, 10, top_color, 1.5)
		Shape.POT:  # 항아리: 둥근 몸 + 좁은 목
			draw_circle(Vector2(0, -h * 0.42), w / 2, body_color)
			_rect(Rect2(-w * 0.22, -h, w * 0.44, h * 0.3), body_color)
			_rect(Rect2(-w * 0.28, -h, w * 0.56, 3), top_color)
		Shape.TENT:  # 천막: 삼각 천 + 어두운 입구
			var tent := PackedVector2Array([Vector2(-w / 2, 0), Vector2(0, -h), Vector2(w / 2, 0)])
			draw_colored_polygon(tent, body_color)
			draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.14, 0), Vector2(0, -h * 0.65), Vector2(w * 0.14, 0)]), body_color.darkened(0.6))
			tent.append(tent[0])
			draw_polyline(tent, OUTLINE, 1.0)
		Shape.PILLAR:  # 돌기둥 (서 있어도 가려지는 큰 물건): 기둥 + 머리돌
			_rect(Rect2(-w / 2 + 3, -h + 10, w - 6, h - 10), body_color)
			_rect(Rect2(-w / 2, -h, w, 12), top_color)
	if label != "" and Engine.is_editor_hint():
		draw_string(ThemeDB.fallback_font, Vector2(-w / 2, 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)


func _rect(r: Rect2, c: Color) -> void:
	draw_rect(r, c)
	draw_rect(r, OUTLINE, false, 1.0)
