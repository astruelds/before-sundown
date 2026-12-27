@tool
class_name MuralWall
extends Node2D
## 십자가 동굴의 벽화 네 폭 (임시 그림, docs/script_review.md 5장): 해를 섬기던 부족 · 거울 · 피 흘리는 사람 · 일어나는 망자들.
## 거친 선과 흙색 (docs/story.md 그림 스타일 "벽화"). 위치 = 벽 아래 가운데. 그림이 생기면 _draw만 바꾼다.
## glow(i) = i번째 폭이 환해진다. pattern = 셋째 폭 사람의 팔 무늬가 빛나는 정도.

const PANELS := 4
const PAINT := Color(0.66, 0.36, 0.2)
const OCHRE := Color(0.85, 0.64, 0.3)
const DARK := Color(0.24, 0.15, 0.11)

@export var panel_size: Vector2 = Vector2(148, 92):
	set(v): panel_size = v; queue_redraw()
@export var gap: float = 10.0

var lights: Array[float] = [0.0, 0.0, 0.0, 0.0]
var pattern: float = 0.0:
	set(v): pattern = v; queue_redraw()


func glow(i: int, amount: float = 1.0, seconds: float = 0.8) -> void:
	create_tween().tween_method(func(v: float):
		lights[i] = v
		queue_redraw(), lights[i], amount, seconds)


## i번째 폭의 아래 가운데 (이 노드 기준)
func panel_at(i: int) -> Vector2:
	return Vector2((i - (PANELS - 1) / 2.0) * (panel_size.x + gap), 0)


## 부족의 무늬: 해(동그라미)와 짧은 빛살. 테오의 흉터와 닮았다 (테오는 아직 모른다)
static func draw_pattern(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	c.draw_arc(at, r * 0.5, 0, TAU, 12, col, maxf(1.0, r * 0.22))
	for k in 6:
		var d := Vector2.from_angle(TAU * k / 6.0)
		c.draw_line(at + d * r * 0.75, at + d * r * 1.15, col, maxf(1.0, r * 0.2))


func _man(at: Vector2, h: float, col: Color, lean: float = 0.0, arms: float = -1.0) -> void:
	var hip := at + Vector2(0, -h * 0.42)
	var neck := hip + Vector2(lean, -h * 0.36)
	draw_line(at + Vector2(-h * 0.13, 0), hip, col, 3.0)
	draw_line(at + Vector2(h * 0.13, 0), hip, col, 3.0)
	draw_line(hip, neck, col, 5.0)
	draw_circle(neck + Vector2(lean * 0.3, -h * 0.11), h * 0.1, col)
	for s: float in [-1.0, 1.0]:
		draw_line(neck + Vector2(0, 3), neck + Vector2(s * h * 0.24, h * 0.24 * arms), col, 3.0)


func _draw() -> void:
	for i in PANELS:
		var k := lights[i]
		var o := panel_at(i)
		var w := panel_size.x
		var h := panel_size.y
		draw_rect(Rect2(o + Vector2(-w / 2, -h), panel_size), Color(0.44, 0.37, 0.3).lerp(Color(0.74, 0.62, 0.44), k))
		if k > 0.0:
			draw_rect(Rect2(o + Vector2(-w / 2, -h), panel_size).grow(2), Color(1.0, 0.82, 0.45, k), false, 3.0)
		var a := PAINT.darkened(0.35 * (1.0 - k))
		var b := OCHRE.darkened(0.35 * (1.0 - k))
		match i:
			0:  # 해를 섬기던 부족
				# 가운데: 네모 칸 사이의 세 해 = 무기고 '해의 자물쇠' 단서 (data/puzzles.json)
				if Engine.is_editor_hint():
					draw_pattern(self, o + Vector2(0, -h * 0.6), 20.0, b)
				else:
					SunLock.draw_plan(self, "sun_lock_ch5", o + Vector2(-35, -h + 11), 14.0, a, 0.3 * (1.0 - k))
				for x: float in [-62.0, -47.0, 47.0, 62.0]:
					_man(o + Vector2(x, -8), 38.0, a)
			1:  # 거울
				draw_set_transform(o + Vector2(0, -h * 0.52), 0.0, Vector2(0.62, 1.0))
				draw_circle(Vector2.ZERO, 34, b)
				draw_circle(Vector2.ZERO, 27, DARK)
				draw_arc(Vector2.ZERO, 16, PI, PI * 1.6, 10, Color(0.55, 0.38, 0.62), 4.0)
				draw_set_transform(Vector2.ZERO)
				for x: float in [-50.0, 50.0]:
					_man(o + Vector2(x, -8), 40.0, a, -signf(x) * 8.0, 0.6)
			2:  # 피 흘리는 사람 (팔에 부족의 무늬)
				var at := o + Vector2(-18, -8)
				_man(at, 70.0, a, 0.0, 0.1)
				var arm := at + Vector2(14, -50)
				draw_pattern(self, arm, 7.0, b)
				if pattern > 0.0:
					draw_circle(arm, 16.0, Color(1.0, 0.85, 0.4, 0.3 * pattern))
					draw_pattern(self, arm, 9.0, Color(1.0, 0.92, 0.6, pattern))
				for d in 5:
					draw_circle(o + Vector2(4 + d * 9, -46 + d * 8), 3.0, Color(0.7, 0.14, 0.1).darkened(0.35 * (1.0 - k)))
				draw_circle(o + Vector2(50, -12), 9.0, DARK)
			3:  # 일어나는 망자들
				draw_line(o + Vector2(-66, -10), o + Vector2(66, -10), a, 3.0)
				for x: float in [-46.0, -8.0, 34.0]:
					_man(o + Vector2(x, -12 + absf(x) * 0.1), 48.0, DARK.lerp(a, 0.35), 10.0, 0.05)
				draw_circle(o + Vector2(48, -h * 0.76), 10.0, Color(0.5, 0.33, 0.58).darkened(0.35 * (1.0 - k)))
		# 오래된 벽의 금
		draw_polyline(PackedVector2Array([o + Vector2(w * 0.3, -h), o + Vector2(w * 0.24, -h * 0.7), o + Vector2(w * 0.33, -h * 0.45)]), Color(0.2, 0.17, 0.15, 0.7), 1.0)
		draw_rect(Rect2(o + Vector2(-w / 2, -h), panel_size), DARK, false, 2.0)
