class_name HitFx
extends Node2D
## 맞을 때 잠깐 보이는 효과 하나. 정해진 시간(life)이 지나면 스스로 사라진다.
## IMPLODE: 축소형 — 고리가 크게→점으로, 줄기가 밖에서 안으로 (0.04초)
## IMPACT : 충격 — 불꽃 그림(assets/fx/impact) + 고리 + 줄기, 세기 단계만큼 크게 (0.06초)
## ALERT  : 머리 위 빨간 "!" — 작게 튀어 올랐다 0.3초 안에 사라짐
## PARRY  : 패링 성공 — 흰 불꽃(굵은 빛줄기) 크게 터지고, 하늘빛 고리가 바깥으로 퍼지며 흐려짐

## THUNDER: 롤링 썬더 — 노란 번개 줄기 3개(0.1초)와 함께 "쾅!" 글자

## LEVEL_UP: 레벨 업 — 발밑에서 금빛 기둥이 올라왔다가 흐려짐
enum Kind { IMPLODE, IMPACT, ALERT, PARRY, THUNDER, LEVEL_UP }

const BOLT_S := 0.1   # 번개가 보이는 시간 (sk_rolling_thunder.fx_ko "짧게 0.1초")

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
var real_time: bool = false  # 슬로우·멈춤과 상관없이 실제 시간으로 흐름 (패링)

var _age: float = 0.0
var _bolts: Array[PackedVector2Array] = []


func _ready() -> void:
	if kind != Kind.THUNDER:
		return
	for i in 3:  # 땅에서 위로 갈라지는 지그재그 줄기 셋
		var pts := PackedVector2Array([Vector2.ZERO])
		for k in range(1, 6):
			pts.append(Vector2((i - 1) * 9.0 * k + randf_range(-9, 9), -17.0 * k))
		_bolts.append(pts)


func _process(delta: float) -> void:
	_age += TimeFx.real_delta(delta) if real_time else delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / max(life, 0.001), 0.0, 1.0)  # 0 → 1
	# 설정 "번쩍임": 빛나는 효과만 옅게 (0이면 안 그림). 머리 위 "!"와 "쾅!" 글자는 알려 주는 표시라 그대로
	var glow := HitFeel.flash_mult()
	if kind in [Kind.IMPLODE, Kind.IMPACT, Kind.PARRY]:
		if glow <= 0.0:
			return
		self_modulate.a = glow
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
		Kind.PARRY:
			var ease_out := 1.0 - pow(1.0 - t, 3.0)
			# 흰 불꽃: 12갈래 빛줄기가 처음에 길게 뻗었다 짧아진다 (긴 줄·짧은 줄 번갈아)
			var spark := lerpf(1.0, 0.0, clampf(t / 0.6, 0.0, 1.0))
			if spark > 0.0:
				for i in 12:
					var d := Vector2.from_angle(TAU * i / 12.0 + 0.13)
					var ray := (34.0 if i % 2 == 0 else 20.0) * spark
					draw_line(d * 4.0, d * (4.0 + ray), Color(1, 1, 1, spark), 3.0 if i % 2 == 0 else 2.0)
				draw_circle(Vector2.ZERO, 9.0 * spark, Color(1, 1, 1, spark))
			# 바깥으로 퍼지는 고리 (하늘빛, 8px → 56px)
			draw_arc(Vector2.ZERO, lerpf(ring_px, 56.0, ease_out), 0, TAU, 40, Color(0.7, 0.9, 1.0, 1.0 - t), 3.0)
			draw_arc(Vector2.ZERO, lerpf(ring_px, 40.0, ease_out), 0, TAU, 32, Color(1, 1, 1, (1.0 - t) * 0.6), 1.0)
		Kind.THUNDER:
			if _age < BOLT_S and glow > 0.0:
				for pts in _bolts:
					draw_polyline(pts, Color(1.0, 0.75, 0.1, 0.55 * glow), float(line_px) + 5.0)
					draw_polyline(pts, Color(1.0, 0.95, 0.55, glow), float(line_px))
				draw_circle(Vector2.ZERO, 12.0, Color(1.0, 0.95, 0.6, 0.8 * glow))
			var font := ThemeDB.fallback_font
			var word := tr("SKILL_BOOM")
			var fs := int(lerpf(46.0, 34.0, clampf(_age / 0.08, 0.0, 1.0)))  # 크게 나타났다가 제 크기로
			var alpha := clampf((life - _age) / 0.15, 0.0, 1.0)
			var pos := Vector2(-font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, 34)
			draw_string_outline(font, pos, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.25, 0.08, 0.03, alpha))
			draw_string(font, pos, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.85, 0.25, alpha))
		Kind.LEVEL_UP:
			var rule: Dictionary = ParticleFx.data().get("level_light", {})
			var gold := Color(str(rule.get("color", "#ffd76a")))
			var w := float(rule.get("width_px", 44.0)) * lerpf(1.0, 0.6, t)
			var h := float(rule.get("height_px", 96.0)) * minf(t / 0.35, 1.0)
			var a := 0.65 * (1.0 - t) * glow
			for part: float in [1.0, 0.55]:  # 넓고 옅은 빛 + 가운데 진한 빛. 위로 갈수록 투명
				var x := w * part / 2.0
				draw_polygon(PackedVector2Array([Vector2(-x, 0), Vector2(x, 0), Vector2(x, -h), Vector2(-x, -h)]),
					PackedColorArray([Color(gold, a), Color(gold, a), Color(gold, 0.0), Color(gold, 0.0)]))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
			draw_arc(Vector2.ZERO, lerpf(w * 0.4, w, t), 0, TAU, 32, Color(gold, a), 4.0)
			draw_set_transform(Vector2.ZERO)
		Kind.ALERT:
			# 처음 0.08초 동안 6px 튀어 오르고, 끝 0.1초에 흐려짐
			var y := -6.0 * minf(_age / 0.08, 1.0)
			var a := 1.0 if _age < life - 0.1 else (life - _age) / 0.1
			var o := Vector2(0, y).round()
			draw_rect(Rect2(o + Vector2(-2, -12), Vector2(4, 9)), Color(ALERT_DARK, a))
			draw_rect(Rect2(o + Vector2(-1, -11), Vector2(2, 7)), Color(ALERT_RED, a))
			draw_rect(Rect2(o + Vector2(-2, -2), Vector2(4, 4)), Color(ALERT_DARK, a))
			draw_rect(Rect2(o + Vector2(-1, -1), Vector2(2, 2)), Color(ALERT_RED, a))
