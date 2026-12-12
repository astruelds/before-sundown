class_name PlayerAttack
extends Node2D
## 테오의 공격 (1-4a: 한 번 베기). Player 장면의 자식 "Attack"으로 붙는다.
## 좌클릭 → 커서 방향으로 벤다. 판정은 무기 앞 **초승달 띠** (반지름 65%~100%, 공격 각도 안).
## 수치는 모두 data/weapons.json에서 읽는다: 무기(items) → 무기 종류(types.hit_zone) → 연속 공격(combo).
## 1-4b에서 연속 공격(1~4타), 1-4c에서 타격감을 더한다.

## 개발용: 판정 띠를 반투명으로 보여 줄지. 게임 중 F3으로도 켜고 끈다.
@export var show_hit_zone: bool = false
@export var hit_zone_color: Color = Color(1.0, 0.85, 0.3, 0.35)
## 공격하는 동안 걷는 속도 배율 (0 = 제자리에 서서 벤다)
@export_range(0.0, 1.0, 0.05) var attack_move_mult: float = 0.25
## 휘두른 뒤 판정 띠를 더 보여 주는 시간 (초, 개발용 그림)
@export var zone_linger: float = 0.15

var weapon: Dictionary = {}       # data/weapons.json items 중 손에 든 것
var weapon_type: Dictionary = {}  # 그 무기의 종류 (types)

var _player: Player
var _attacking: bool = false
var _time: float = 0.0            # 이번 공격을 시작한 뒤 지난 시간
var _cooldown_left: float = 0.0
var _dir: Vector2 = Vector2.DOWN  # 이번 공격 방향 (누른 순간 고정)
var _arc_deg: float = 70.0
var _inner_px: float = 0.0
var _outer_px: float = 0.0
var _hit_start: float = 0.0       # 맞는 장이 시작되는 시간
var _hit_end: float = 0.0
var _total: float = 0.0           # 공격 동작 전체 길이
var _already_hit: Array[Hurtbox] = []
var _zone_time_left: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	position = _player.aim_origin  # 판정 중심 = 테오가 겨누는 기준점 (몸통 가운데)
	load_weapon()


## 지금 손에 든 무기 정보를 data에서 읽는다. 무기를 바꾸면 다시 부른다.
func load_weapon() -> void:
	var id: String = GameState.equipment.get("hand_weapon", {}).get("id", "")
	weapon = GameData.get_weapon(id)
	weapon_type = GameData.weapons_all.get("types", {}).get(weapon.get("type", ""), {})


func is_attacking() -> bool:
	return _attacking


## 공격 중이면 그 방향, 아니면 Vector2.ZERO (Player가 바라보는 방향을 고정할 때 쓴다)
func get_attack_dir() -> Vector2:
	return _dir if _attacking else Vector2.ZERO


func _physics_process(delta: float) -> void:
	_cooldown_left = max(0.0, _cooldown_left - delta)
	if _zone_time_left > 0.0:
		_zone_time_left -= delta
		queue_redraw()

	if Input.is_action_just_pressed("debug_hit_zone"):
		show_hit_zone = not show_hit_zone
		queue_redraw()

	if _attacking:
		_time += delta
		if _time >= _hit_start and _time <= _hit_end:
			_check_hits()
		if _time >= _total:
			_attacking = false
	elif Input.is_action_just_pressed("attack") and _cooldown_left <= 0.0 and not weapon.is_empty():
		_start_attack()


func _start_attack() -> void:
	var step := 1  # 1-4b에서 연속 공격 번호로 바뀐다
	var steps: Array = GameData.weapons_all["combo"]["steps"]
	var step_info: Dictionary = steps[step - 1]
	var zone: Dictionary = weapon_type.get("hit_zone", {})
	var reach: float = float(step_info.get("reach_mult", 1.0))

	_dir = _player.get_aim_direction()
	_arc_deg = float(weapon_type.get("arc_deg_by_step", {}).get(str(step), step_info.get("arc_deg", 90)))
	_outer_px = float(zone.get("outer_m", weapon.get("range_m", 1.5))) * reach * NoiseBus.METER
	_inner_px = float(zone.get("inner_m", 0.0)) * reach * NoiseBus.METER
	_read_timing("atk%d" % step)

	_attacking = true
	_time = 0.0
	_cooldown_left = float(weapon.get("cooldown", 0.55))
	_already_hit.clear()
	_zone_time_left = _total + zone_linger
	queue_redraw()


## 공격 동작의 시간표: combo.frame_timing.atkN = [[프레임 번호, 밀리초], ...], hit_frame = 맞는 장 번호.
## 맞는 장과 그다음 한 장 동안만 판정한다 (hit_rules: "내려치는 프레임과 그다음 1프레임").
func _read_timing(key: String) -> void:
	var timing: Dictionary = GameData.weapons_all["combo"]["frame_timing"]
	var frames: Array = timing.get(key, [[0, 335]])
	var hit_frame: int = int(timing.get("hit_frame", {}).get(key, 0))
	var t := 0.0
	var hit_index := -1
	for i in frames.size():
		if int(frames[i][0]) == hit_frame:
			hit_index = i
			_hit_start = t
		t += float(frames[i][1]) / 1000.0
	_total = t
	_hit_end = _hit_start
	for i in range(max(hit_index, 0), min(hit_index + 2, frames.size())):
		_hit_end += float(frames[i][1]) / 1000.0


## 초승달 띠 판정. 맞는 원이 띠에 조금이라도 걸치면 맞는다 (한 번 휘두를 때 한 대씩만).
func _check_hits() -> void:
	var origin := global_position
	var half_arc := deg_to_rad(_arc_deg) / 2.0
	for hb: Hurtbox in get_tree().get_nodes_in_group("hurtbox"):
		if hb in _already_hit or _player.is_ancestor_of(hb):
			continue
		var to_target := hb.get_center() - origin
		var dist := to_target.length()
		# ① 거리: 원이 [안쪽 반지름, 바깥 반지름] 띠와 겹치는가
		if dist + hb.radius < _inner_px or dist - hb.radius > _outer_px:
			continue
		# ② 각도: 원의 가장자리까지 쳐서 공격 각도 안에 드는가
		var angle: float = abs(_dir.angle_to(to_target)) if dist > 0.01 else 0.0
		var edge: float = asin(clamp(hb.radius / max(dist, 0.01), 0.0, 1.0))
		if angle - edge > half_arc:
			continue
		_already_hit.append(hb)
		hb.take_hit({
			"damage": _damage(angle, half_arc),
			"dir": to_target.normalized() if dist > 0.01 else _dir,
			"from": origin,
			"step": 1,
			"attacker": _player,
		})


## 피해 = 무기 공격력 × 종류 배율 × 이번 타 배율 × 파괴력(고유 %) × 자리(가운데 100%·끝 60%) × 흔들림(±10%)
func _damage(angle: float, half_arc: float) -> float:
	var combo: Dictionary = GameData.weapons_all["combo"]
	var step_mult: float = float(combo["steps"][0].get("dmg", 1.0))
	var falloff: Dictionary = weapon_type.get("hit_zone", {}).get("falloff", {})
	var center_part: float = float(falloff.get("center_part", 0.5))
	var place: float = float(falloff.get("center_mult", 1.0)) if angle <= half_arc * center_part else float(falloff.get("tip_mult", 0.6))
	var power_points: float = float(GameState.own_stats.get("damage", 0))
	var jitter: float = float(combo.get("damage_jitter", 0.1))
	return float(weapon.get("damage", 1)) * float(weapon_type.get("dmg", 1.0)) * step_mult \
		* (1.0 + power_points * 0.01) * place * randf_range(1.0 - jitter, 1.0 + jitter)


# ---------------------------------------------------------------- 개발용 그림: 판정 띠

func _draw() -> void:
	if not show_hit_zone or _zone_time_left <= 0.0:
		return
	var half := deg_to_rad(_arc_deg) / 2.0
	var base := _dir.angle()
	# 전체 띠 (양 끝 = 피해 60%)
	_draw_band(base - half, base + half, hit_zone_color)
	# 가운데 절반 (피해 100%)을 한 번 더 겹쳐 진하게
	_draw_band(base - half / 2.0, base + half / 2.0, hit_zone_color)


func _draw_band(a0: float, a1: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var n := 16
	for i in n + 1:
		pts.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * _outer_px)
	for i in range(n, -1, -1):
		pts.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * _inner_px)
	draw_colored_polygon(pts, color)
