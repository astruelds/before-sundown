class_name PlayerAttack
extends Node2D
## 테오의 공격. Player 장면의 자식 "Attack"으로 붙는다.
## 좌클릭 → 커서 방향으로 벤다. 판정은 무기 앞 **초승달 띠** (반지름 65%~100%, 공격 각도 안).
## 연속 공격 (1-4b): 1타 내려치기 → 2타 가로베기 → 3타 크게 휘두르기(두 번 친다) → 4타 달려가 플라잉킥.
##   공격이 끝나고 chain_window_s(0.5초) 안에 누르면 다음 타, 늦으면 1타부터. 휘두르는 중에 누르면 기억했다가 바로 이어 친다.
##   4타 뒤에는 after_kick_rest_s(0.5초) 쉬고 1타로. 막기(F)·구르기(Space)를 누르면 연속 공격이 끊긴다.
## 수치는 모두 data/weapons.json: 무기(items) → 무기 종류(types) → 연속 공격(combo) → 치명타(crit).
## 타격감 (1-4c, HitFeel): 판정에 걸리면 ① 축소 효과 0.04초 → ② 그때 맞힘(흰 번쩍·불꽃은 맞은 쪽이)
##   → ③ 테오도 등급만큼 멈춤(역경직) → ⑥ 화면 흔들림. 밀릴 거리(push_m)는 여기서 계산해 맞은 쪽에 넘긴다.

const SWING_LEAD_S := 0.05   # 공격선과 휘두르는 소리는 맞는 장보다 이만큼 먼저 (초)

signal swung(step: int)

## 개발용: 판정 띠를 반투명으로 보여 줄지. 게임 중 F3으로도 켜고 끈다.
@export var show_hit_zone: bool = false
@export var hit_zone_color: Color = Color(1.0, 0.85, 0.3, 0.35)
## 공격하는 동안 걷는 속도 배율 (0 = 제자리에 서서 벤다)
@export_range(0.0, 1.0, 0.05) var attack_move_mult: float = 0.25
## 휘두른 뒤 판정 띠를 더 보여 주는 시간 (초, 개발용 그림)
@export var zone_linger: float = 0.15

@export_group("4타 플라잉킥")
## 4타 그림 시간표가 아직 data에 없어 여기서 정한다. 달리기 4장(0.06초씩) 동안 다가간다.
@export var kick_run_time: float = 0.24
## 달려가는 최대 거리 (미터). combo.steps[4].move_ko "약 2.4m"
@export var kick_dash_m: float = 2.4
## 차는 순간 (달리기 뒤) 판정 시간
@export var kick_hit_time: float = 0.08
## 차고 내려와 서는 시간
@export var kick_land_time: float = 0.16

var weapon: Dictionary = {}       # data/weapons.json items 중 손에 든 것
var weapon_type: Dictionary = {}  # 그 무기의 종류 (types)
var step: int = 0                 # 지금(또는 마지막) 몇 타인지. 0 = 연속 공격 아님

var _player: Player
var _combo: Dictionary = {}
var _attacking: bool = false
var _time: float = 0.0            # 이번 타를 시작한 뒤 지난 시간
var _total: float = 0.0           # 이번 타 전체 길이
var _hit_windows: Array = []      # [[시작, 끝], ...] 3타는 두 개
var _window_index: int = -1
var _swings_heard: int = 0         # 이번 타에서 휘두르는 소리를 낸 횟수
var _dir: Vector2 = Vector2.DOWN  # 이번 타 방향 (누른 순간 고정)
var _arc_deg: float = 70.0
var _inner_px: float = 0.0
var _outer_px: float = 0.0
var _step_mult: float = 1.0       # 이번 타 피해 배율
var _already_hit: Array[Hurtbox] = []
var _queued: bool = false         # 휘두르는 중에 다음 타를 눌렀다
var _is_counter: bool = false     # 지금 타가 패링 성공 뒤 반격인가 (반드시 치명타)
var _counter_left: float = 0.0    # 반격할 수 있는 남은 시간 (패링 성공 뒤 0.6초)
var _counter_target: HitBody = null
var _toward_target: bool = false  # 이번 타는 대상(지정한 망자) 쪽으로 (아니면 커서 쪽)
var _queued_toward_target: bool = false
var _chain_left: float = 0.0      # 다음 타로 이어 칠 수 있는 남은 시간
var _rest_left: float = 0.0       # 4타 뒤 쉬는 시간
var _cooldown_left: float = 0.0   # 1타를 새로 시작할 수 있을 때까지 (무기 cooldown)
var _skill_strike: bool = false   # 지금 타가 기술의 내려치기인가 (PlayerSkills)
var _ring_mult: float = 1.0
var _ring_px: float = 0.0         # 기술: 테오 둘레 이 안은 방향과 상관없이 맞는다
var _kick_target: Hurtbox = null  # 3타에 맞은 적 → 4타가 달려갈 곳
var _dash_velocity: Vector2 = Vector2.ZERO
var _zone_time_left: float = 0.0
var _hitstop_left: float = 0.0    # 때린 쪽 멈춤 (역경직)
var _pending: Array = []          # 축소 효과가 끝나면 맞힐 것들: {hb, info, left}
var _slash: Sprite2D              # 초승달 공격선 그림
var _slash_frames: Array = []     # 이번 타의 공격선 그림 3장


func _ready() -> void:
	_player = get_parent() as Player
	position = _player.aim_origin  # 판정 중심 = 테오가 겨누는 기준점 (몸통 가운데)
	_combo = GameData.weapons_all.get("combo", {})
	_slash = Sprite2D.new()
	_slash.visible = false
	_slash.show_behind_parent = true  # 테오 몸 뒤에 (z_index를 낮추면 바닥 아래로 숨어 버림)
	add_child(_slash)
	load_weapon()
	GameState.equipment_changed.connect(load_weapon)


## 지금 손에 든 무기(또는 방패) 정보를 data에서 읽는다. 장비가 바뀌면 다시 불린다 (GameState.equipment_changed).
func load_weapon() -> void:
	var id: String = GameState.equipment.get("hand_weapon", {}).get("id", "")
	if id == "":
		id = GameState.equipment.get("shield", {}).get("id", "")  # 방패만 들었다: 모서리로 친다
	weapon = GameData.hand_gear(id) if id != "" else {}
	weapon_type = GameData.weapons_all.get("types", {}).get(weapon.get("type", ""), {})
	reset_combo()


func is_attacking() -> bool:
	return _attacking


## 지금 막기·패링으로 공격을 끊을 수 있나 (구르기는 언제든 끊는다, PlayerDodge) (weapons.json combo.cancel)
##   1·2타·반격: 그 타의 타격 프레임이 지난 뒤 / 3타: 두 번째 타격 뒤 / 4타 날아 차기: 착지 뒤(동작이 끝난 뒤)
func can_cancel() -> bool:
	if not _attacking:
		return true
	if step >= 4 and not _is_counter and not _skill_strike:
		return false  # 날아 차는 중: 착지할 때까지
	if _hit_windows.is_empty():
		return true
	var last: Array = _hit_windows[_hit_windows.size() - 1]
	return _time > float(last[1])


## 이동키를 눌렀다 (PlayerClickMove가 부름): 이어치기 예약과 달려가 찰 상대를 지운다. 이미 시작한 휘두르기는 그대로 마친다
func drop_queue() -> void:
	_queued = false
	_kick_target = null


## 이동키를 누르고 있으면 마지막 타격이 지난 뒤의 후딜레이를 끊는다 (움직이며 새로 클릭해 둔 다음 타가 있으면 그쪽이 먼저).
## 막기로 끊을 때처럼 연속 공격은 1타부터. 날아 차기 뒤의 쉬는 시간은 그대로 둔다
func _cut_recovery() -> void:
	if not _attacking or _queued or _hitstop_left > 0.0 or not _pending.is_empty() or _hit_windows.is_empty():
		return
	if _time <= float((_hit_windows[_hit_windows.size() - 1] as Array)[1]) or not _player.click_move.is_key_moving():
		return
	if step >= _max_step():
		_rest_left = float(_combo.get("after_kick_rest_s", 0.5))
	reset_combo()


## 공격 중이면 그 방향, 아니면 Vector2.ZERO (Player가 바라보는 방향을 고정할 때 쓴다)
func get_attack_dir() -> Vector2:
	return _dir if _attacking else Vector2.ZERO


## 공격 중 테오가 움직일 속도. 4타 달려가기 중이면 돌진 속도, 아니면 걷기를 느리게.
func get_move_velocity(walk_velocity: Vector2) -> Vector2:
	if _hitstop_left > 0.0:
		return Vector2.ZERO  # 멈춤 중엔 테오도 굳는다
	if _dash_velocity != Vector2.ZERO:
		return _dash_velocity
	return walk_velocity * attack_move_mult


func reset_combo() -> void:
	_attacking = false
	step = 0
	_queued = false
	_chain_left = 0.0
	_kick_target = null
	_dash_velocity = Vector2.ZERO
	_is_counter = false
	_skill_strike = false
	if _slash:
		_slash.visible = false


## 맞힌 순간의 멈춤을 바로 푼다 (구르기가 먼저)
func end_hitstop() -> void:
	_hitstop_left = 0.0


## 패링 성공 (PlayerParry가 부름): seconds 안에 좌클릭하면 target에게 반격
func open_counter(target: HitBody, seconds: float) -> void:
	_counter_left = seconds
	_counter_target = target


func can_counter() -> bool:
	return _counter_left > 0.0 and not _attacking


func _physics_process(delta: float) -> void:
	_cooldown_left = max(0.0, _cooldown_left - delta)
	_rest_left = max(0.0, _rest_left - delta)
	_chain_left = max(0.0, _chain_left - delta)
	_counter_left = max(0.0, _counter_left - TimeFx.real_delta(delta))  # 반격 창은 실제 시간으로 (느려져도 0.6초)
	if _zone_time_left > 0.0:
		_zone_time_left -= delta
		queue_redraw()

	if Input.is_action_just_pressed("debug_hit_zone"):
		show_hit_zone = not show_hit_zone
		queue_redraw()

	# 막기·패링으로 공격 끊기 (weapons.json combo.cancel): 맞는 순간(마지막 타격 프레임)까지는 못 끊고,
	# 그 뒤(돌아오는 동작)부터 끊을 수 있다. 끊으면 연속 공격은 1타부터. 못 끊을 때 누른 것은 무시된다
	var wants_cancel := Input.is_action_just_pressed("block") \
		or Input.is_action_just_pressed("parry") or (_attacking and Input.is_action_pressed("block"))
	if wants_cancel and can_cancel():
		if _attacking or step > 0:
			reset_combo()
		if not Input.is_action_just_pressed("parry"):
			return

	var blocking := (_player.block != null and _player.block.is_blocking()) \
		or (_player.dodge != null and _player.dodge.is_rolling()) \
		or (_player.health != null and _player.health.is_down()) \
		or _player.is_hidden() \
		or _player.combat_locked_by_sneak()  # 구르는 동안·쓰러진 동안·숨어 있는 동안·살금 걷는 동안도 치지 않는다
	var parrying := _player.parry != null and _player.parry.is_parrying() and not can_counter()
	if blocking or parrying:
		pass  # 막는 동안·쳐내는 동안은 치지 않는다 (자동 공격도 쉼). 단 반격은 쳐내는 중에도 된다
	elif Input.is_action_just_pressed("attack") and _player.mouse_on_ui():
		pass  # 퀵슬롯 칸 같은 화면 버튼을 눌렀다: 공격하지 않는다
	elif Input.is_action_just_pressed("attack") and _player.click_move.claimed:
		pass  # 클릭 이동에 쓴 클릭 (PlayerClickMove)
	elif Input.is_action_just_pressed("attack") and not weapon.is_empty() and can_counter():
		_start_counter()
	elif Input.is_action_just_pressed("attack") and not weapon.is_empty():
		_on_click()
	elif _should_auto_attack():
		_press(true)

	_deliver_pending(delta)

	# 멈춤(역경직) 중에는 공격 시간이 흐르지 않는다
	if _hitstop_left > 0.0:
		_hitstop_left = max(0.0, _hitstop_left - delta)
		return

	if _attacking:
		_time += delta
		_update_slash()
		_update_swing_sound()
		_update_dash()
		_update_hit_windows()
		if _time >= _total:
			_finish_step()
		else:
			_cut_recovery()


## 좌클릭: 망자 몸 위면 그 망자를 대상으로 지정하고 그쪽으로, 빈 곳이면 커서 쪽으로 벤다 (대상은 그대로)
func _on_click() -> void:
	if _player.click_move.swing_here:
		_press(false)  # Shift + 클릭, 또는 다가갈 수 없는 적: 제자리에서 커서 쪽으로
		return
	if _player.click_move.is_key_moving():
		_press(false)  # 이동키를 누른 채: 커서 쪽으로 한 번만. 대상으로 잡지 않아 저절로 이어 치지 않는다
		return
	var targeting := _player.targeting
	var picked: HitBody = targeting.pick_near(_player.click_move.point(), _click_slack()) if targeting else null
	if picked:
		targeting.set_target(picked)
		if target_in_reach():
			_press(true)
	else:
		_press(false)


## 적 몸에서 이만큼 빗나간 클릭까지 적을 클릭한 것으로 본다 (픽셀, player.json click_move.enemy_pick_m)
func _click_slack() -> float:
	return float(GameData.player.get("click_move", {}).get("enemy_pick_m", 0.6)) * NoiseBus.METER


## 자동 공격 (1-6): 대상이 있고, 무기가 닿고, 지금 휘두르는 중이 아니면 한 번 누른 것처럼.
## 이어 치기 창이 열려 있으면 다음 타로 이어진다 (1 → 2 → 3 → 4타 → 쉬고 다시).
func _should_auto_attack() -> bool:
	return not _attacking and not weapon.is_empty() and _player.targeting != null \
		and _player.targeting.has_target() and target_in_reach()


## 대상의 맞는 원이 1타 판정 띠의 바깥 반지름 안에 걸치는가
func target_in_reach() -> bool:
	var targeting := _player.targeting
	if targeting == null or not targeting.has_target():
		return false
	var hb := targeting.target.get_node_or_null("Hurtbox") as Hurtbox
	if hb == null:
		return false
	var outer := float(weapon_type.get("hit_zone", {}).get("outer_m", weapon.get("range_m", 1.5))) * NoiseBus.METER
	return global_position.distance_to(hb.get_center()) - hb.radius <= outer


## 공격 방향: 대상 쪽이면 대상 몸통으로, 아니면 커서(get_aim_direction) 쪽
func _aim_dir(toward_target: bool) -> Vector2:
	if toward_target and _player.targeting and _player.targeting.has_target():
		var hb := _player.targeting.target.get_node_or_null("Hurtbox") as Hurtbox
		if hb:
			var to := hb.get_center() - global_position
			if to.length() > 0.5:
				return to.normalized()
	return _player.get_aim_direction()


func _on_attack_pressed() -> void:
	_press(false)


func _press(toward_target: bool) -> void:
	if _attacking:
		if step < _max_step():
			_queued = true  # 휘두르는 중: 기억했다가 끝나면 바로 다음 타
			_queued_toward_target = toward_target
		return
	_toward_target = toward_target
	if _rest_left > 0.0:
		return
	if step > 0 and _chain_left > 0.0 and step < _max_step():
		_start_step(step + 1)
	elif _cooldown_left <= 0.0:
		_start_step(1)


func _finish_step() -> void:
	_attacking = false
	_dash_velocity = Vector2.ZERO
	_slash.visible = false
	if _is_counter or _skill_strike:
		# 반격·기술 뒤에는 연속 공격이 처음부터
		_is_counter = false
		_skill_strike = false
		step = 0
		_queued = false
		_chain_left = 0.0
	elif step >= _max_step():
		_rest_left = float(_combo.get("after_kick_rest_s", 0.5))
		step = 0
		_queued = false
	elif _queued:
		_queued = false
		_toward_target = _queued_toward_target
		_start_step(step + 1)
	else:
		_chain_left = float(_combo.get("chain_window_s", 0.5))


func _max_step() -> int:
	return (_combo.get("steps", []) as Array).size()


# ---------------------------------------------------------------- 한 타 시작

func _start_step(n: int) -> void:
	# 빵 기운: 1·2·3타 4·5·7. 4타(날아 차기)는 값이 없어 3타 값을 쓴다. 숨 고르는 중이면 치지 못하고 연속 공격이 끊긴다
	if _player.stamina:
		var key := "attack_%d" % n
		if _player.stamina.cost_of(key) <= 0.0:
			key = "attack_3"
		if not _player.stamina.try_spend(key):
			reset_combo()
			return
	step = n
	var info: Dictionary = _combo["steps"][n - 1]
	var zone: Dictionary = weapon_type.get("hit_zone", {})
	var reach: float = float(info.get("reach_mult", 1.0))
	var hits: int = int(info.get("hits", 1))

	_arc_deg = float(weapon_type.get("arc_deg_by_step", {}).get(str(n), info.get("arc_deg", 90)))
	_outer_px = float(zone.get("outer_m", weapon.get("range_m", 1.5))) * reach * NoiseBus.METER
	_inner_px = float(zone.get("inner_m", 0.0)) * reach * NoiseBus.METER
	# 두 번 치는 타(3타)는 한 번에 ×0.8 (combo.steps[3].hits_ko). 아니면 그 타의 dmg.
	_step_mult = 0.8 if hits >= 2 else float(info.get("dmg", 1.0))

	_dir = _aim_dir(_toward_target)
	if n == 4:
		_setup_kick()
	else:
		_read_timing("atk%d" % n, hits)
	if n == 1:
		_cooldown_left = float(weapon.get("cooldown", 0.55))
		_kick_target = null

	_attacking = true
	_time = 0.0
	_window_index = -1
	_swings_heard = 0
	_already_hit.clear()
	_chain_left = 0.0
	_zone_time_left = _total + zone_linger
	_load_slash(n)
	swung.emit(n)
	queue_redraw()


## 반격 (패링 성공 뒤): 2타 가로베기 그림의 남은 절반(5~8장)으로 친다. 피해 ×1.5, 반드시 치명타.
## 범위는 2타와 같다. 방향은 휘청이는 적 쪽 (없으면 커서 쪽).
func _start_counter() -> void:
	if _player.stamina and not _player.stamina.try_spend("attack_2"):
		return  # 숨 고르는 중: 반격 못 함
	TimeFx.end()  # 패링 슬로우는 반격을 시작하면 바로 풀린다 (success_fx.slow.ends_on_attack)
	var counter: Dictionary = _combo.get("parry_anim", {}).get("counter_on_success", {})
	var info: Dictionary = _combo["steps"][1]
	var zone: Dictionary = weapon_type.get("hit_zone", {})
	var reach: float = float(info.get("reach_mult", 1.0))
	step = 2
	_is_counter = true
	_counter_left = 0.0
	_arc_deg = float(weapon_type.get("arc_deg_by_step", {}).get("2", info.get("arc_deg", 120)))
	_outer_px = float(zone.get("outer_m", weapon.get("range_m", 1.5))) * reach * NoiseBus.METER
	_inner_px = float(zone.get("inner_m", 0.0)) * reach * NoiseBus.METER
	# 반격 ×1.5는 치명타(+50%)를 포함한 합계 (사용자 2026-12-13). 치명타가 뒤에서 ×1.5를 곱하므로 여기서 나눠 둔다
	var crit_mult := 1.0 + float(GameData.weapons_all.get("crit", {}).get("bonus_damage", 0.5))
	_step_mult = float(counter.get("dmg", 1.5))
	if counter.get("dmg_includes_crit", false):
		_step_mult /= crit_mult
	_dir = _player.get_aim_direction()
	if is_instance_valid(_counter_target):
		var hb := _counter_target.get_node_or_null("Hurtbox") as Hurtbox
		if hb and hb.get_center().distance_to(global_position) > 0.5:
			_dir = (hb.get_center() - global_position).normalized()
	# 시간표: atk2 중 반격 장(5~8)만. 첫 장과 다음 장 동안 판정
	var frames: Array = _combo.get("frame_timing", {}).get("atk2", [])
	var use: Array = counter.get("frames", [5, 6, 7, 8])
	var t := 0.0
	_hit_windows.clear()
	for fr: Array in frames:
		if int(fr[0]) in use:
			var ms := float(fr[1]) / 1000.0
			if _hit_windows.is_empty():
				_hit_windows.append([t, t + ms])
			elif (_hit_windows[0] as Array)[1] == t:
				_hit_windows[0][1] = t + ms
			t += ms
	_total = max(t, 0.1)
	if _hit_windows.is_empty():
		_hit_windows = [[0.0, _total]]
	_attacking = true
	_time = 0.0
	_window_index = -1
	_swings_heard = 0
	_already_hit.clear()
	_chain_left = 0.0
	_zone_time_left = _total + zone_linger
	_load_slash(2, true)
	swung.emit(0)  # 0 = 반격
	queue_redraw()


## 기술의 내려치기 (롤링 썬더): 1타 내려치기를 맞는 장부터 재생한다. 준비 동작·타격 멈칫 없음 (sk_rolling_thunder.anim).
## 4타처럼 맞은 적이 넘어진다. 바로 앞까지 파고들었으니 띠의 안쪽(가까운 적)도 맞는다. mult = 피해 배율, ring_m = 둘레 범위
## ring_mult = 부채꼴 밖, 둘레(ring_m)에서만 맞은 적의 피해 배율
func start_skill_strike(dir: Vector2, mult: float, ring_m: float, ring_mult: float = 1.0) -> void:
	reset_combo()
	_ring_mult = ring_mult
	var zone: Dictionary = weapon_type.get("hit_zone", {})
	_arc_deg = float(weapon_type.get("arc_deg_by_step", {}).get("1", 70))
	_outer_px = float(zone.get("outer_m", weapon.get("range_m", 1.5))) * NoiseBus.METER
	_inner_px = 0.0
	_ring_px = ring_m * NoiseBus.METER
	_step_mult = mult
	_dir = dir
	_skill_strike = true
	_read_timing("atk1", 1)
	var from: float = _hit_windows[0][0]
	_hit_windows = [[0.0, float(_hit_windows[0][1]) - from]]
	_total -= from
	step = 4
	_attacking = true
	_time = 0.0
	_window_index = -1
	_swings_heard = 0
	_already_hit.clear()
	_zone_time_left = _total + zone_linger
	_load_slash(1)
	swung.emit(4)
	HitFeel.spawn_thunder(_player.get_parent(), _player.global_position + dir * _outer_px * 0.7)
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	_player.make_noise("attack_block")
	queue_redraw()


## 공격 동작의 시간표: combo.frame_timing.atkN = [[프레임 번호, 밀리초], ...], hit_frame = 맞는 장 번호.
## 맞는 장과 그다음 한 장 동안 판정한다. 두 번 치는 타는 "맞는 장 3장 앞부터 다시 휘둘러" 한 번 더.
func _read_timing(key: String, hits: int) -> void:
	var timing: Dictionary = _combo.get("frame_timing", {})
	var frames: Array = timing.get(key, [[0, 335]])
	var hit_frame: int = int(timing.get("hit_frame", {}).get(key, 0))
	var hit_index := 0
	for i in frames.size():
		if int(frames[i][0]) == hit_frame:
			hit_index = i
	# 재생 순서 만들기 (두 번 치기: 0..맞는장, (맞는장-3)..맞는장, 나머지)
	var order: Array = []
	for i in range(0, hit_index + 1):
		order.append(i)
	for _h in range(1, hits):
		for i in range(max(hit_index - 3, 0), hit_index + 1):
			order.append(i)
	for i in range(hit_index + 1, frames.size()):
		order.append(i)
	# 시간 쌓기
	_hit_windows.clear()
	var t := 0.0
	for k in order.size():
		var i: int = order[k]
		var ms: float = float(frames[i][1]) / 1000.0
		if i == hit_index:
			var next_ms: float = float(frames[order[k + 1]][1]) / 1000.0 if k + 1 < order.size() else ms
			_hit_windows.append([t, t + ms + next_ms])
		t += ms
	_total = t


# ---------------------------------------------------------------- 4타 플라잉킥

func _setup_kick() -> void:
	# 3타에 맞은 적이 있으면 그쪽으로, 없으면 커서 쪽으로 달려간다.
	var origin := global_position
	var dash_px := kick_dash_m * NoiseBus.METER
	var stop_px := (_inner_px + _outer_px) / 2.0  # 띠 가운데쯤에서 멈춰 찬다
	if is_instance_valid(_kick_target):
		var to_target := _kick_target.get_center() - origin
		_dir = to_target.normalized()
		dash_px = clamp(to_target.length() - stop_px, 0.0, dash_px)
	_dash_velocity = _dir * (dash_px / kick_run_time) if kick_run_time > 0.0 else Vector2.ZERO
	_hit_windows = [[kick_run_time, kick_run_time + kick_hit_time]]
	_total = kick_run_time + kick_hit_time + kick_land_time


func _update_dash() -> void:
	if step == 4 and _time >= kick_run_time:
		_dash_velocity = Vector2.ZERO  # 찬 자리에 그대로 선다


# ---------------------------------------------------------------- 판정

func _update_hit_windows() -> void:
	for i in _hit_windows.size():
		var w: Array = _hit_windows[i]
		if _time >= w[0] and _time <= w[1]:
			if i != _window_index:
				_window_index = i
				_already_hit.clear()  # 두 번째 휘두름은 같은 적을 한 번 더 맞힐 수 있다
			_check_hits()


## 초승달 띠 판정. 맞는 원이 띠에 조금이라도 걸치면 맞는다 (한 번 휘두를 때 한 대씩만).
func _check_hits() -> void:
	var origin := global_position
	var half_arc := deg_to_rad(_arc_deg) / 2.0
	for hb: Hurtbox in get_tree().get_nodes_in_group("hurtbox"):
		if hb in _already_hit or _player.is_ancestor_of(hb):
			continue
		if hb.get_parent() is Brawler and ((hb.get_parent() as Brawler).side == "villager" or (hb.get_parent() as Brawler).yielded):
			continue  # 우리 편과 항복한 사람은 치지 않는다
		var to_target := hb.get_center() - origin
		var dist := to_target.length()
		# ① 거리: 원이 [안쪽 반지름, 바깥 반지름] 띠와 겹치는가
		var in_ring := _skill_strike and dist - hb.radius <= _ring_px
		if not in_ring and (dist + hb.radius < _inner_px or dist - hb.radius > _outer_px):
			continue
		# ② 각도: 원의 가장자리까지 쳐서 공격 각도 안에 드는가
		var angle: float = abs(_dir.angle_to(to_target)) if dist > 0.01 else 0.0
		var edge: float = asin(clamp(hb.radius / max(dist, 0.01), 0.0, 1.0))
		if not in_ring and angle - edge > half_arc:
			continue
		_already_hit.append(hb)
		if step == 3 and (_kick_target == null or not is_instance_valid(_kick_target) \
				or dist < (_kick_target.get_center() - origin).length()):
			_kick_target = hb  # 3타에 맞은 가장 가까운 적
		var crit := _is_counter or randf() < float(weapon_type.get("crit_chance", 0.0))
		var at_tip := angle > half_arc * float(weapon_type.get("hit_zone", {}).get("falloff", {}).get("center_part", 0.5))
		var dmg := _damage(angle, half_arc)
		if in_ring and (angle - edge > half_arc or dist - hb.radius > _outer_px):
			dmg *= _ring_mult
		if crit:
			dmg *= 1.0 + float(GameData.weapons_all.get("crit", {}).get("bonus_damage", 0.5))
		var dir := to_target.normalized() if dist > 0.01 else _dir
		var grade_name := HitFeel.grade_name(step, crit)
		var info := {
			"damage": dmg,
			"dir": dir,
			"from": origin,
			"step": step,
			"crit": crit,
			"grade": grade_name,
			"push_m": _push_m(at_tip, crit),
			"knockdown": step == 4,
			"hit_point": HitFeel.hit_point(hb.get_center(), hb.radius, dir),
			"attacker": _player,
		}
		info["ignore_shield"] = "break_shield" in weapon_type.get("special", [])  # 도끼: 적의 정면 막기 무시
		info["strong"] = _skill_strike or (step == 3 and _window_index == _hit_windows.size() - 1)  # 방패에 금을 내는 강한 공격
		info["line"] = str(weapon.get("type", "starter")).get_slice("_", 0)
		info.merge(holy_state())  # 신성 (1-12): 성물인가·신성 옵션·넘어진 망자를 끝낼 수 있나
		# ① 축소 효과를 먼저 보여 주고, implode_ms 뒤에 실제로 맞힌다
		var g := HitFeel.grade(grade_name)
		var implode_s := float(g.get("implode_ms", 40)) / 1000.0
		var ring := float(HitFeel.power_step(1).get("ring_px", 9))
		HitFeel.spawn_implode(_player.get_parent(), info.hit_point, implode_s, ring)
		_pending.append({"hb": hb, "info": info, "left": implode_s})


## 축소가 끝난 것을 맞힌다: 맞은 쪽에 넘기고, 테오는 멈추고, 화면이 흔들린다.
func _deliver_pending(delta: float) -> void:
	var heard := false  # 여럿을 한꺼번에 맞혀도 무기 소리는 한 번
	for i in range(_pending.size() - 1, -1, -1):
		var p: Dictionary = _pending[i]
		p.left -= delta
		if p.left > 0.0:
			continue
		_pending.remove_at(i)
		if not is_instance_valid(p.hb):  # 그사이 먼지가 되어 사라졌다. 형식을 적은 변수에 담기 전에 봐야 한다
			continue
		var hb: Hurtbox = p.hb
		var info: Dictionary = p.info
		var g := HitFeel.grade(info.grade)
		hb.take_hit(info)
		ParticleFx.burst(_player.get_parent(), info.hit_point, "hit_debris", info.dir)  # 작은 파편
		if not heard:
			heard = true
			_play_hit_sound(info, hb.get_center())
		_player.make_noise("attack_block")  # 맞힌 소리 (noise_m.attack_block, 낮 4m·밤 8m)
		if info.crit:
			_spawn_crit_label(hb.get_center())
		# ③ 함께 멈춤 (여럿 맞으면 가장 긴 것)
		_hitstop_left = max(_hitstop_left, float(g.get("hitstop_ms", 100)) / 1000.0)
		# ⑥ 화면 흔들림
		HitFeel.shake_camera(get_tree(), g)


## 맞힌 소리 (data/sfx_cues.json hit_…): 무기 종류마다 다르다. 3타 마지막·기술은 묵직한 소리를, 치명타는 짧은 고음을 겹친다
func _play_hit_sound(info: Dictionary, at: Vector2) -> void:
	var world := _player.get_parent()
	var kicked: bool = int(info.step) == 4 and not info.strong
	SfxCue.play(world, at, "hit_kick" if kicked else "hit_" + str(info.line))
	if info.strong:
		SfxCue.play(world, at, "hit_strong")
	if info.crit:
		SfxCue.play(world, at, "hit_crit")


## 휘두르는 소리: 맞는 장 바로 앞(공격선이 그어지기 시작할 때). 두 번 치는 3타는 두 번 난다. 헛쳐도 난다
func _update_swing_sound() -> void:
	if _swings_heard >= _hit_windows.size() or _time < float(_hit_windows[_swings_heard][0]) - SWING_LEAD_S:
		return
	_swings_heard += 1
	var cue := "swing_long" if str(weapon.get("type", "")).ends_with("_long") else "swing_mid"
	if _skill_strike or _is_counter or step == 3:
		cue = "swing_strong"
	elif step == 4:
		cue = "swing_kick"
	SfxCue.play(_player.get_parent(), global_position, cue)


## 밀릴 거리 (미터, 맞은 쪽의 등급 저항은 맞은 쪽이 곱한다) — weapons.json hit_reaction.monster
## 3타는 두 번째 휘두름에서만 민다 (두 번 다 밀면 너무 멀리 감). 4타는 넘어뜨림이라 따로.
func _push_m(at_tip: bool, crit: bool) -> float:
	var r: Dictionary = GameData.weapons_all.get("hit_reaction", {}).get("monster", {})
	if step == 4:
		return 0.0
	if step == 3 and _window_index < _hit_windows.size() - 1:
		return 0.0
	var key := str(min(step, 3))
	var type_id: String = weapon.get("type", "")
	var line: String = type_id.get_slice("_", 0)
	var m: float = float(r.get("push_m_by_step", {}).get(key, 0.3))
	m *= float(r.get("line_mult", {}).get(line, 1.0))
	if type_id.ends_with("_long"):
		m *= float(r.get("long_mult", 1.2))
	if at_tip:
		m *= float(r.get("tip_mult", 0.7))
	if crit:
		m += float(r.get("crit_add_m", 0.2))
	return m


# ---------------------------------------------------------------- 초승달 공격선 (assets/fx/slash)

## 이번 타의 공격선 그림 3장을 읽는다. 무기 종류_타 번호 (각목은 1·2타만 있어 3타는 2타 그림). 4타(발차기)는 없음.
func _load_slash(n: int, crit: bool = false) -> void:
	_slash_frames.clear()
	_slash.visible = false
	if n >= 4:
		return
	var type_id: String = weapon.get("type", "")
	for k in [n, 2, 1]:
		var slash_name := "slash_%s_%d%s" % [type_id, k, "_crit" if crit else ""]  # 치명타는 금·붉은 공격선
		var first := "res://assets/fx/slash/%s_0.png" % slash_name
		if ResourceLoader.exists(first):
			for f in 3:
				_slash_frames.append(load("res://assets/fx/slash/%s_%d.png" % [slash_name, f]))
			break
	_slash.rotation = _dir.angle()  # 그림은 오른쪽(동쪽)을 향해 그려져 있다


## 공격선: 맞는 장 바로 앞에 그어지기 시작(0장) → 맞는 장에 다 그어짐(1장) → 둘째 장에 사라짐(2장)
func _update_slash() -> void:
	if _slash_frames.is_empty():
		return
	var lead := SWING_LEAD_S
	for w: Array in _hit_windows:
		var start: float = w[0]
		var end: float = w[1]
		if _time >= start - lead and _time < end:
			var f := 0 if _time < start else (1 if _time < (start + end) / 2.0 else 2)
			_slash.texture = _slash_frames[f]
			_slash.visible = true
			return
	_slash.visible = false


## 지금 손 무기의 신성 (weapons.json holy_rule, 2026-12-15):
##   holy        성물인가 (신성 무기, 또는 성수·성유를 켬) → 밤에 HP 0으로 만들면 망자가 죽는다
##   holy_pct    신성 옵션 (밤·낮 비율 곱하기 전). 성수·성유는 최소 15%
##   holy_finish 넘어진 망자를 끝낼 수 있나 (성물, 또는 십자가 목걸이)
func holy_state() -> Dictionary:
	var power := float(weapon.get("holy_power", 0.0))
	var pct := GameData.holy_pct(power)
	var holy := power > 0.0
	for slot: String in GameState.quick_items:
		var q: Dictionary = GameState.quick_items[slot]
		if not q.get("on", false):
			continue
		var eff: Dictionary = PlayerQuickItems.consumable_for(str(q.get("id", ""))).get("effect", {})
		if eff.get("weapon_becomes_holy", false):
			holy = true
			pct = maxf(pct, float(eff.get("holy_pct", 0.15)))
	var finish := holy
	var revive_s := 0.0   # 고대 십자가: 밤에 넘어진 망자가 다시 일어나기까지 (0 = 보통)
	var mult := 1.0
	var spirit := 1.0     # 령 계열(망령)에게 더 주는 피해
	for slot: String in GameState.equipment:
		var acc: Dictionary = GameData.accessories.get(GameState.equipment[slot].get("id", ""), {})
		if acc.get("effect", {}).get("finish_downed_undead", false):
			finish = true
		if acc.get("effect", {}).get("undead_revive_s") != null:
			revive_s = maxf(revive_s, float(acc["effect"]["undead_revive_s"]))
		if acc.get("effect", {}).get("undead_damage_mult") != null:
			mult = maxf(mult, float(acc["effect"]["undead_damage_mult"]))
		if not GameState.equipment[slot].get("borrowed", false):  # 고대 십자가: 선물로 받은 뒤부터
			if holy:
				mult *= float(acc.get("effect", {}).get("holy_damage_mult", 1.0))
			spirit = maxf(spirit, float(acc.get("effect", {}).get("spirit_damage_mult", 1.0)))
	return {"holy": holy, "holy_pct": pct, "holy_finish": finish, "revive_s": revive_s, "undead_mult": mult, "spirit_mult": spirit}


## 피해 = 무기 공격력 × 종류 배율 × 이번 타 배율 × 파괴력(고유 %) × 자리(가운데 100%·끝 60%) × 흔들림(±10%)
func _damage(angle: float, half_arc: float) -> float:
	var falloff: Dictionary = weapon_type.get("hit_zone", {}).get("falloff", {})
	var center_part: float = float(falloff.get("center_part", 0.5))
	var place: float = float(falloff.get("center_mult", 1.0)) if angle <= half_arc * center_part else float(falloff.get("tip_mult", 0.6))
	var power_points: float = float(GameState.own_stats.get("damage", 0))
	var jitter: float = float(_combo.get("damage_jitter", 0.1))
	return float(weapon.get("damage", 1)) * float(weapon_type.get("dmg", 1.0)) * _step_mult \
		* (1.0 + power_points * 0.01) * place * randf_range(1.0 - jitter, 1.0 + jitter)


## 기술 한 방의 피해 (휘두르지 않는 기술: 대쉬 차징). mult = 단계의 dmg
func skill_damage(mult: float) -> float:
	_step_mult = mult
	return _damage(0.0, PI)


## "CRITICAL!" 글자 (영어 그대로, 번역 안 함): 맞은 자리 위에서 label_rise_px만큼 떠오르며 label_time_s 뒤 사라진다 (weapons.json crit)
func _spawn_crit_label(at: Vector2) -> void:
	var c: Dictionary = GameData.weapons_all.get("crit", {})
	var path := str(c.get("label", ""))
	if not path.begins_with("res://"):
		path = "res://" + path  # data에는 프로젝트 폴더 기준 경로로 적혀 있다
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.z_index = 10
	s.global_position = at + Vector2(0, -24)
	_player.get_parent().add_child(s)
	var t := s.create_tween()
	var time: float = float(c.get("label_time_s", 0.6))
	t.tween_property(s, "global_position:y", s.global_position.y - float(c.get("label_rise_px", 10)), time)
	t.parallel().tween_property(s, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	t.tween_callback(s.queue_free)


# ---------------------------------------------------------------- 개발용 그림: 판정 띠

func _draw() -> void:
	if not show_hit_zone or _zone_time_left <= 0.0:
		return
	var half := deg_to_rad(_arc_deg) / 2.0
	var base := _dir.angle()
	_draw_band(base - half, base + half, hit_zone_color)            # 전체 띠 (양 끝 = 피해 60%)
	_draw_band(base - half / 2.0, base + half / 2.0, hit_zone_color)  # 가운데 절반 (피해 100%)


func _draw_band(a0: float, a1: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var n := 16
	for i in n + 1:
		pts.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * _outer_px)
	for i in range(n, -1, -1):
		pts.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * _inner_px)
	draw_colored_polygon(pts, color)
