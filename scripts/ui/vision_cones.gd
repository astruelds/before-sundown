class_name VisionCones
extends Node2D
## 망자 시야 부채꼴 (2026-12-17 다시, player.json hiding.detection.cone_style).
## 테오가 몸을 낮췄을 때(detection.show_cone_when: 숨어 있을 때 hiding, 살금 걸을 때 sneaking) 10m(cone_style.show_within_m) 안 망자의 앞쪽 시야를 바닥에 옅은 빛 부채꼴로 깐다 (GroundFx 셰이더).
## 그냥 걷기·달리기·싸울 때는 안 보인다. 낮·밤 모두, 테오 시야 밖이라 망자 몸이 그림자로만 보여도 부채꼴은 보인다.
## - 망자 발밑(눈 바로 아래 바닥)에서 시작해 멀어질수록 사라진다 (낮 alpha_near 22%, 밤 night_alpha_near 20% → 0), 옆 두 변·끝은 점 무늬로 흐리게
## - 캐릭터 아래 바닥에 그린다. 낮 따뜻한 빛, 밤 차가운 빛
## - 테오가 보이기 시작하면 끝에서부터 붉은빛이 0.25초에 걸쳐 스며든다 (붉은 눈이 되기 전 경고)
## - '?' 상태(소리를 들음·경계)에서는 천천히 숨 쉬듯 밝아졌다 어두워진다
## - 고개를 돌리면 부드럽게 따라 돈다
## 밤에는 밤 시야 셰이더 위로 옮겨 그린다 (GroundFx.keep_layer).
## 설정 "망자 시야 표시"(Settings.show_vision_cone)로 끈다.

## 고개를 따라 도는 빠르기 (클수록 빨리)
@export var turn_speed: float = 10.0
## '?' 상태의 숨 쉬는 한 번 길이 (초)
@export var pulse_s: float = 2.0

var player: Player
var _cones: Dictionary = {}   # 망자 id → {fx, facing, seen}
var _t: float = 0.0


func _style() -> Dictionary:
	return GameData.player.get("hiding", {}).get("detection", {}).get("cone_style", {})


func _process(delta: float) -> void:
	GroundFx.keep_layer(self)
	_t += delta
	var keep := {}
	if player != null and is_instance_valid(player) and Settings.show_vision_cone and _player_low():
		for body in get_tree().get_nodes_in_group("targetable"):
			var u := body as Undead
			if u == null or u.state != HitBody.State.STAND:
				continue
			if _update_cone(u, delta):
				keep[u.get_instance_id()] = true
	for id in _cones.keys():
		if not keep.has(id):
			(_cones[id].fx as Node).queue_free()
			_cones.erase(id)


## 부채꼴을 보여 줄 때인가: 숨어 있거나 앉아 있는 중(살금 걷기 포함) (show_cone_when)
func _player_low() -> bool:
	var when: Array = GameData.player.get("hiding", {}).get("detection", {}).get("show_cone_when", ["hiding"])
	if when.has("hiding") and player.is_hidden():
		return true
	# 앉아 있는 동안 (멈춰 앉음·살금 걷기 모두, 2026-12-17 Ctrl 앉기)
	return when.has("sneaking") and player.steps != null and player.steps.is_crouched


## 망자 하나의 부채꼴을 갱신. 그리지 않으면 false
func _update_cone(u: Undead, delta: float) -> bool:
	var det: Dictionary = GameData.player.get("hiding", {}).get("detection", {})
	var half := deg_to_rad(float(det.get("vision_cone_deg", 90))) / 2.0
	var r := u.sight_px
	if u.is_cautious():  # 경계 중: 120°·+1m (hiding.caution)
		var cau: Dictionary = GameData.player.get("hiding", {}).get("caution", {})
		half = deg_to_rad(float(cau.get("vision_cone_deg", 120))) / 2.0
		r += float(cau.get("vision_add_m", 1.0)) * NoiseBus.METER
	var st := _style()
	# 보는 거리와 상관없이 10m 안이면 그린다 (예전: 보는 거리 + 3m → 밤엔 8m 밖 망자가 빠졌다)
	if u.global_position.distance_to(player.global_position) > float(st.get("show_within_m", 10)) * NoiseBus.METER:
		return false
	var ps := float(st.get("pixel_scale", 3))
	var id := u.get_instance_id()
	if not _cones.has(id):
		var fx := GroundFx.make("cone")
		fx.set_param("ps", ps)
		add_child(fx)
		_cones[id] = {"fx": fx, "facing": u._facing.angle(), "seen": 0.0}
	var c: Dictionary = _cones[id]
	var fx: GroundFx = c.fx
	# 고개를 부드럽게 따라 돈다
	c.facing = lerp_angle(float(c.facing), u._facing.angle(), 1.0 - exp(-turn_speed * delta))
	# 보이면 붉은빛이 0.25초에 걸쳐 스며들고, 안 보이면 같은 빠르기로 빠진다
	var seen_rule: Dictionary = st.get("seen", {})
	var step := delta / maxf(0.01, float(seen_rule.get("fade_in_s", 0.25)))
	c.seen = clampf(float(c.seen) + (step if u._can_see_player() else -step), 0.0, 1.0)
	var pulse := 1.0
	var aw := u.awareness()
	if aw == "heard" or aw == "suspicious":
		pulse = 1.0 + 0.35 * sin(_t * TAU / pulse_s)
	var night := TimeManager.is_night()
	fx.position = (u.global_position / ps).floor() * ps
	fx.r = r + ps * 2.0
	fx.set_param("radius", r)
	fx.set_param("half_angle", half)
	fx.set_param("facing", float(c.facing))
	fx.set_param("seen", float(c.seen))
	fx.set_param("pulse", pulse)
	fx.set_param("alpha", float(st.get("night_alpha_near", 0.2)) if night else float(st.get("alpha_near", 0.22)))
	fx.set_param("tint", Color.html(str(st.get("color", {}).get("night" if night else "day", "#f2e6c8"))))
	fx.set_param("seen_tint", Color.html(str(seen_rule.get("color", "#d0473c"))))
	return true
