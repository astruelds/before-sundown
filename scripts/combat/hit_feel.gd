class_name HitFeel
extends RefCounted
## 타격감 계산 도우미 (1-4c). 수치는 모두 data/weapons.json "hit_feel".
## 때린 쪽(PlayerAttack)과 맞은 쪽(허수아비, 나중에 망자·테오)이 함께 쓴다.
##
## 순서 (맞는 순간 = 0초): ① 축소 0.04초 → ② 흰 번쩍 + 충격 → ③ 둘 다 멈춤(역경직)
##   → ④ 때린 쪽 먼저 풀림, 맞은 쪽 더 굳음(경직, 1px 떨림) → ⑤ 밀려남 → ⑥ 화면 흔들림


static func data() -> Dictionary:
	return GameData.weapons_all.get("hit_feel", {})


## 설정 "번쩍임"의 세기 (0 = 끔, 0.5 = 약하게, 1 = 보통). 하얗게·밝게 번쩍이는 것에는 모두 이 값을 곱한다
static func flash_mult() -> float:
	var settings := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	return float(settings.get("flash_strength")) if settings else 1.0


## 등급 이름: 치명타 > 강함(3·4타) > 보통(1·2타)
static func grade_name(step: int, crit: bool) -> String:
	if crit:
		return "crit"
	return "heavy" if step >= 3 else "normal"


## 등급 수치 (implode_ms, hitstop_ms, stun_ms, flash_ms, flash_white, shake{...})
static func grade(name: String) -> Dictionary:
	return data().get("grades", {}).get(name, {})


## 타격 세기 5단계 (0~4): 이번 피해 ÷ 맞은 쪽 최대 HP. 이 한 방에 쓰러지면 한 단계 위.
static func power_index(damage: float, max_hp: float, killed: bool) -> int:
	var steps: Array = data().get("power_steps", {}).get("steps", [])
	var pct: float = damage / maxf(max_hp, 1.0) * 100.0
	var idx := 0
	for i in steps.size():
		if pct >= float(steps[i].get("from_pct", 0)):
			idx = i
	if killed:
		idx = min(idx + 1, steps.size() - 1)
	return idx


static func power_step(idx: int) -> Dictionary:
	var steps: Array = data().get("power_steps", {}).get("steps", [])
	return steps[clamp(idx, 0, steps.size() - 1)] if not steps.is_empty() else {}


## 고리·불꽃 자리: 맞은 몸통에서 때린 쪽 겉면부터 몸 가운데로 40% 들어간 곳
static func hit_point(center: Vector2, radius: float, dir: Vector2) -> Vector2:
	return center - dir * radius * 0.6


## 지금 화면 카메라를 흔든다 (FollowCamera일 때만).
static func shake_camera(tree: SceneTree, grade_info: Dictionary, mult: float = 1.0) -> void:
	var cam := tree.root.get_viewport().get_camera_2d() as FollowCamera
	var s: Dictionary = grade_info.get("shake", {})
	if cam and not s.is_empty():
		cam.shake(float(s.get("amp_px", 0)) * mult, float(s.get("hz", 30)), float(s.get("ms", 0)) / 1000.0,
			float(s.get("x_ratio", 0.5)))


## 타격 순간 짧은 확대 (weapons.json hit_feel.punch_zoom): 정예·보스에게만. add가 0이면 데이터 값(6%)
static func punch_zoom(tree: SceneTree, add: float = 0.0) -> void:
	var cam := tree.root.get_viewport().get_camera_2d() as FollowCamera
	if cam:
		cam.punch(data().get("punch_zoom", {}), add)


## 효과 만들기 (부모 = 보통 맞은 쪽이 서 있는 World)
static func spawn_implode(parent: Node, at: Vector2, time_s: float, ring_px: float) -> void:
	_spawn(parent, at, HitFx.Kind.IMPLODE, time_s, ring_px, 1.0, 1)


static func spawn_impact(parent: Node, at: Vector2, grade_name_: String, power_idx: int) -> void:
	var p := power_step(power_idx)
	var fx := _spawn(parent, at, HitFx.Kind.IMPACT, float(data().get("spark_ms", 60)) / 1000.0,
		float(p.get("ring_px", 9)), float(p.get("scale", 1.0)), int(p.get("line_px", 1)))
	fx.texture = load("res://assets/fx/impact/%s.png" % ("impact" if grade_name_ == "normal" else "impact_" + grade_name_))
	fx.lines = int(data().get("power_steps", {}).get("lines", 12))


## 머리 위 빨간 "!" (치명타·넘어뜨림·버팀 깨짐·공격 끊음일 때만)
static func spawn_alert(parent: Node, at: Vector2) -> void:
	_spawn(parent, at, HitFx.Kind.ALERT, 0.3, 0.0, 1.0, 1)


## 패링 성공: 흰 불꽃 크게 + 바깥으로 퍼지는 고리 (0.35초, 실제 시간). weapons.json parry_anim.success_fx
static func spawn_parry(parent: Node, at: Vector2) -> void:
	var fx := _spawn(parent, at, HitFx.Kind.PARRY, 0.35, 8.0, 1.0, 2)
	fx.real_time = true


## 롤링 썬더가 땅을 치는 순간: 노란 번개 줄기 + "쾅!" 글자. at = 내려친 땅
static func spawn_thunder(parent: Node, at: Vector2) -> void:
	_spawn(parent, at, HitFx.Kind.THUNDER, 0.45, 0.0, 1.0, 3)


## 레벨 업: 테오 발밑에서 올라오는 빛 (밤에도 금빛으로 보이게 어둠 위 층에). 창이 떠 있으면 닫힌 뒤에 흐른다
static func spawn_level_up(parent: Node, at: Vector2) -> void:
	var time_s := float(ParticleFx.data().get("level_light", {}).get("time_s", 1.1))
	_spawn(ParticleFx.above_dark(parent), at, HitFx.Kind.LEVEL_UP, time_s, 0.0, 1.0, 1)
	ParticleFx.burst(parent, at, "level_up")


static func _spawn(parent: Node, at: Vector2, kind: HitFx.Kind, time_s: float, ring: float, scale_: float, line: int) -> HitFx:
	var fx := HitFx.new()
	fx.kind = kind
	fx.life = time_s
	fx.ring_px = ring
	fx.power_scale = scale_
	fx.line_px = line
	fx.z_index = 5
	parent.add_child(fx)
	fx.global_position = at
	return fx
