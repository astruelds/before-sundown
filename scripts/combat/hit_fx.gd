class_name HitFx
extends Node2D
## 맞을 때 잠깐 보이는 효과 하나. 정해진 시간(life)이 지나면 스스로 사라진다.
## IMPLODE: 축소형 — 고리가 크게→점으로, 줄기가 밖에서 안으로 (0.04초)
## IMPACT : 충격 — 불꽃 그림(assets/fx/impact) + 고리 + 줄기, 세기 단계만큼 크게 (0.06초)
## ALERT  : 머리 위 빨간 "!" — 작게 튀어 올랐다 0.3초 안에 사라짐

enum Kind { IMPLODE, IMPACT, ALERT }

const LIGHT := Color(1.0, 0.97, 0.85)
const ALERT_RED := Color(0.9, 0.12, 0.1)
const ALERT_DARK := Color(0.25, 0.03, 0.03)

var kind: Kind = Kind.IMPACT
var life: float = 0.06
var ring_px: float = 9.0
var power_scale: float = 1.0
var line_px: int = 1
var lines: int = 10
var texture: Texture2D

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / max(life, 0.001), 0.0, 1.0)  # 0 → 1
	match kind:
		Kind.IMPLODE:
			# 고리가 크게 → 점으로, 줄기 10개가 밖에서 안으로, 가운데 빛 점이 작게 → 환하게
			var r := lerpf(ring_px * 1.6, 1.0, t)
			draw_arc(Vector2.ZERO, r, 0, TAU, 20, Color(LIGHT, 0.8), 1.0)
			for i in 10:
				var d := Vector2.from_angle(TAU * i / 10.0)
				draw_line(d * r * 1.4, d * r * 0.9, Color(LIGHT, 0.7), 1.0)
			draw_circle(Vector2.ZERO, lerpf(1.0, 2.5, t), Color(1, 1, 1, lerpf(0.4, 1.0, t)))
		Kind.IMPACT:
			if texture:
				var size := texture.get_size() * power_scale
				draw_texture_rect(texture, Rect2((-size / 2.0).round(), size.round()), false)
			var r2 := ring_px * lerpf(1.0, 1.3, t)
			draw_arc(Vector2.ZERO, r2, 0, TAU, 24, Color(LIGHT, 1.0 - t), float(line_px))
			for i in lines:
				var d2 := Vector2.from_angle(TAU * i / lines + 0.2)
				draw_line(d2 * r2 * 1.1, d2 * r2 * 1.6, Color(LIGHT, 1.0 - t), float(line_px))
		Kind.ALERT:
			# 처음 0.08초 동안 6px 튀어 오르고, 끝 0.1초에 흐려짐
			var y := -6.0 * minf(_age / 0.08, 1.0)
			var a := 1.0 if _age < life - 0.1 else (life - _age) / 0.1
			var o := Vector2(0, y).round()
			draw_rect(Rect2(o + Vector2(-2, -12), Vector2(4, 9)), Color(ALERT_DARK, a))
			draw_rect(Rect2(o + Vector2(-1, -11), Vector2(2, 7)), Color(ALERT_RED, a))
			draw_rect(Rect2(o + Vector2(-2, -2), Vector2(4, 4)), Color(ALERT_DARK, a))
			draw_rect(Rect2(o + Vector2(-1, -1), Vector2(2, 2)), Color(ALERT_RED, a))
