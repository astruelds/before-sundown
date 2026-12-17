class_name NoiseRings
extends Node2D
## 소리 물결 (2026-12-17 다시, player.json hiding.noise_ring.style): 소리가 나면 그 자리에서 잔잔한 물결이 소리 거리만큼 퍼진다.
## - 바닥에 눕힌 타원(위아래 0.55배)으로 캐릭터 아래에 그린다 (GroundFx 셰이더, 3배 픽셀 + 가장자리 점 무늬, 1px 일렁임)
## - 작은 소리 1겹, 4m~ 2겹, 10m~ 3겹이 0.12초 간격으로. 0.7초 동안 느려지며(ease-out) 진하기 22% → 0, 두께 2px → 1px
## - 낮 옅은 회백, 밤 옅은 보라. 정확한 선이 아니라 '소리가 번지는 느낌'
## 밤에는 밤 시야 셰이더 위로 옮겨 그린다 (GroundFx.keep_layer).
## 듣는 판정은 그대로 동그라미(가로 반지름 = 소리 거리). 설정 "소리 고리 보이기"(Settings.show_noise_ring)로 끈다.

var _waves: Array = []   # {fx, radius, age}
var _t: float = 0.0


func _ready() -> void:
	NoiseBus.noise_made.connect(_on_noise)


func _style() -> Dictionary:
	return GameData.player.get("hiding", {}).get("noise_ring", {}).get("style", {})


func _on_noise(at: Vector2, radius_px: float) -> void:
	if not Settings.show_noise_ring or radius_px <= 0.0:
		return
	var st := _style()
	var rings: Dictionary = st.get("rings", {})
	var th: Array = rings.get("thresholds_m", [4, 10])
	var m := radius_px / NoiseBus.METER
	var n := int(rings.get("small", 1))
	if m >= float(th[1]):
		n = int(rings.get("large", 3))
	elif m >= float(th[0]):
		n = int(rings.get("medium", 2))
	var ps := float(st.get("pixel_scale", 3))
	for i in n:
		var fx := GroundFx.make("ring")
		fx.position = (at / ps).floor() * ps  # 픽셀 덩어리를 세상 격자에 맞춘다
		fx.r = radius_px + ps * 4.0
		fx.visible = false
		fx.set_param("ps", ps)
		fx.set_param("squash", float(st.get("y_squash", 0.55)))
		fx.set_param("wobble", float(st.get("wobble_px", 1)) * ps)
		add_child(fx)
		_waves.append({"fx": fx, "radius": radius_px, "age": -i * float(rings.get("stagger_s", 0.12))})


func _process(delta: float) -> void:
	GroundFx.keep_layer(self)
	_t += delta
	var st := _style()
	var dur := float(st.get("duration_s", 0.7))
	var al: Dictionary = st.get("alpha", {})
	var th: Dictionary = st.get("thickness_px", {})
	var ps := float(st.get("pixel_scale", 3))
	var night := TimeManager.is_night()
	var col := Color.html(str(st.get("color", {}).get("night" if night else "day", "#e8e4d8")))
	for w: Dictionary in _waves:
		w.age += delta
		var fx: GroundFx = w.fx
		if w.age < 0.0:
			continue
		var k := clampf(w.age / dur, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)  # ease-out cubic
		fx.visible = true
		fx.set_param("radius", float(w.radius) * e)
		# 크기는 느려지며(ease-out) 퍼지고, 진하기·두께는 시간에 따라 고르게 줄어든다
		fx.set_param("alpha", lerpf(float(al.get("start", 0.22)), float(al.get("end", 0.0)), k))
		fx.set_param("thick", lerpf(float(th.get("start", 2)), float(th.get("end", 1)), k) * ps)
		fx.set_param("tint", col)
		fx.set_param("t", _t)
	for w: Dictionary in _waves.filter(func(w: Dictionary) -> bool: return w.age >= dur):
		(w.fx as Node).queue_free()
	_waves = _waves.filter(func(w: Dictionary) -> bool: return w.age < dur)
