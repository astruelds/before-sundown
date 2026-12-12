@tool
class_name Scarecrow
extends CharacterBody2D
## 연습용 허수아비. 공격 시험용 (망자가 생기기 전까지). 맞는 쪽 타격감을 여기서 먼저 만든다 (1-4c).
## 맞으면: 흰 번쩍 + 충격 불꽃 → 멈춤(역경직) → 굳음(경직, 좌우 1px 떨림, 뒤로 14° 젖힘)
##   → 맞은 방향으로 밀려남 (뒤가 막히면 그 자리에서 휘청 더).
## 4타 플라잉킥: 뒤로 날아가 넘어졌다가 일어난다. HP가 0이 되면 쓰러졌다가 잠시 뒤 다시 선다.
## 원점 = 발밑 가운데. 자식 Hurtbox(맞는 원)가 몸통 가운데에 있다. 수치는 weapons.json hit_feel·hit_reaction.

@export var max_hp: float = 30.0
## 망자 등급처럼 밀림·넘어짐을 정한다: weak / normal / strong / elite / boss
@export_enum("weak", "normal", "strong", "elite", "boss") var rank: String = "normal"
## 쓰러진 뒤 다시 서기까지 (초)
@export var revive_time: float = 2.0
## 밀려난 뒤 잠시 있다가 제자리로 천천히 돌아간다 (연습하기 편하게)
@export var return_home: bool = true
@export var return_speed: float = 60.0
## 머리 위 HP 막대 (시험용)
@export var show_hp_bar: bool = true

enum State { STAND, FLY, LIE, GET_UP, DEAD }

var hp: float = 30.0
var state: State = State.STAND
var _flash_left: float = 0.0
var _flash_white: float = 0.65
var _hitstop_left: float = 0.0  # 멈춤: 아무것도 안 움직임
var _stun_left: float = 0.0     # 굳음: 떨리고 젖혀 있음
var _push_velocity: Vector2 = Vector2.ZERO
var _push_left: float = 0.0
var _lean: float = 0.0          # 젖힌 각도 (라디안)
var _lean_target: float = 0.0
var _state_time: float = 0.0
var _fly_dir: Vector2 = Vector2.RIGHT
var _lift: float = 0.0          # 날아갈 때 떠오른 높이 (그림만)
var _jitter: float = 0.0
var _idle_time: float = 0.0
var _home: Vector2
var _pending_down: bool = false # 멈춤이 끝나면 쓰러짐
var _pending_fly: bool = false  # 멈춤이 끝나면 날아감

const POLE := Color(0.42, 0.3, 0.18)
const STRAW := Color(0.85, 0.72, 0.38)
const CLOTH := Color(0.55, 0.35, 0.3)
const OUTLINE := Color(0.16, 0.12, 0.09)


func _ready() -> void:
	hp = max_hp
	motion_mode = MOTION_MODE_FLOATING
	if Engine.is_editor_hint():
		return
	_home = global_position
	var hb := get_node_or_null("Hurtbox") as Hurtbox
	if hb:
		hb.hit_taken.connect(_on_hit_taken)


func _hit_reaction() -> Dictionary:
	return GameData.weapons_all.get("hit_reaction", {}).get("monster", {})


func _knockdown_flight() -> Dictionary:
	return HitFeel.data().get("knockdown_flight", {})


# ---------------------------------------------------------------- 맞음

func _on_hit_taken(info: Dictionary) -> void:
	if state == State.DEAD:
		return
	var dmg := float(info.get("damage", 0.0))
	hp = max(0.0, hp - dmg)
	var killed := hp <= 0.0
	var grade_name: String = info.get("grade", "normal")
	var g := HitFeel.grade(grade_name)

	# ② 흰 번쩍(이 몸에만) + 충격 불꽃 (세기 5단계)
	_flash_left = float(g.get("flash_ms", 60)) / 1000.0
	_flash_white = float(g.get("flash_white", 0.65))
	var power := HitFeel.power_index(dmg, max_hp, killed)
	HitFeel.spawn_impact(get_parent(), info.get("hit_point", global_position), grade_name, power)

	# ③④ 멈춤 → 굳음. 굳는 동안 맞은 반대쪽으로 젖힌다
	_hitstop_left = float(g.get("hitstop_ms", 100)) / 1000.0
	var stun := float(g.get("stun_ms", 300)) / 1000.0
	if rank in ["elite", "boss"]:
		stun *= 0.5  # 보스·정예는 움찔만 (hit_feel.boss_ko)
	_stun_left = max(_stun_left, stun)
	var dir: Vector2 = info.get("dir", Vector2.RIGHT)
	if state == State.STAND:
		_lean_target = deg_to_rad(14.0) * (1.0 if dir.x >= 0.0 else -1.0)

	# 넘어뜨림: 약함·보통·강함만 (정예·보스는 안 넘어짐)
	var can_fall := rank in ["weak", "normal", "strong"]
	var knock := bool(info.get("knockdown", false)) and can_fall and state == State.STAND
	if info.get("crit", false) or knock:
		HitFeel.spawn_alert(get_parent(), global_position + Vector2(0, -78))

	_fly_dir = dir
	if knock:
		_pending_fly = true
	elif killed and state == State.STAND:
		_pending_down = true
	# ⑤ 밀려남: 때린 쪽이 준 거리 × 등급 저항
	var push_m := float(info.get("push_m", 0.0)) * float(_hit_reaction().get("rank_resist", {}).get(rank, 1.0))
	var push_time := float(_hit_reaction().get("push_time_s", 0.15))
	if push_m > 0.0 and state == State.STAND and not killed:
		_push_velocity = dir * push_m * NoiseBus.METER / push_time
		_push_left = push_time
	_idle_time = 0.0
	queue_redraw()


# ---------------------------------------------------------------- 시간 흐름

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _flash_left > 0.0:
		_flash_left -= delta  # 번쩍은 멈춤 중에도 흐른다

	if _hitstop_left > 0.0:
		_hitstop_left -= delta
		_jitter = 0.0
		queue_redraw()
		return

	_state_time += delta
	match state:
		State.STAND:
			_update_stand(delta)
		State.FLY:
			_update_fly(delta)
		State.LIE:
			if _state_time >= float(_knockdown_flight().get("lie_ms", 700)) / 1000.0:
				_set_state(State.DEAD if hp <= 0.0 else State.GET_UP)
		State.GET_UP:
			if _state_time >= float(_knockdown_flight().get("getup_ms", 360)) / 1000.0:
				_set_state(State.STAND)
		State.DEAD:
			if _state_time >= revive_time:
				hp = max_hp
				_set_state(State.STAND)
	queue_redraw()


func _update_stand(delta: float) -> void:
	if _pending_fly:
		_pending_fly = false
		_pending_down = false
		_set_state(State.FLY)
		return
	if _pending_down:
		_pending_down = false
		_set_state(State.DEAD)
		return
	# 밀려남
	if _push_left > 0.0:
		_push_left -= delta
		if move_and_collide(_push_velocity * delta):
			_push_left = 0.0
			_stun_left += 0.2  # 뒤가 막혔다: 그 자리에서 휘청 더 (wall_ko)
	# 굳음: 좌우 1px 떨림 + 젖힘 유지
	if _stun_left > 0.0:
		_stun_left -= delta
		_jitter = 1.0 if int(_stun_left * 60.0) % 2 == 0 else -1.0
		_lean = _lean_target
		_idle_time = 0.0
		return
	_jitter = 0.0
	_lean = move_toward(_lean, 0.0, delta * 3.0)  # 젖힌 몸이 돌아옴
	# 제자리로 돌아가기
	_idle_time += delta
	if return_home and _idle_time > 1.0 and global_position.distance_to(_home) > 1.0:
		move_and_collide((_home - global_position).limit_length(return_speed * delta))


## 4타: 뒤로 날아가며 떠올랐다 떨어진다 (fly_ms 동안 back_px, 최고 lift_px)
func _update_fly(delta: float) -> void:
	var kf := _knockdown_flight()
	var fly_s := float(kf.get("fly_ms", 260)) / 1000.0
	move_and_collide(_fly_dir * float(kf.get("back_px", 48)) / fly_s * delta)
	var t := clampf(_state_time / fly_s, 0.0, 1.0)
	_lift = sin(t * PI) * float(kf.get("lift_px", 16))
	_lean = lerpf(_lean_target, PI / 2.0 * _side(), t)
	if _state_time >= fly_s:
		_lift = 0.0
		_set_state(State.LIE)


func _side() -> float:
	return -1.0 if _lean_target < 0.0 else 1.0


func _set_state(s: State) -> void:
	state = s
	_state_time = 0.0
	_stun_left = 0.0
	_push_left = 0.0
	_jitter = 0.0
	if s == State.STAND:
		_lean = 0.0
		_lean_target = 0.0
		_idle_time = 0.0
	queue_redraw()


# ---------------------------------------------------------------- 그림

func _draw() -> void:
	match state:
		State.DEAD, State.LIE:
			_draw_body(Vector2.ZERO, PI / 2.0 * _side())
			return
		State.GET_UP:
			var t := clampf(_state_time / (float(_knockdown_flight().get("getup_ms", 360)) / 1000.0), 0.0, 1.0)
			_draw_body(Vector2.ZERO, lerpf(PI / 2.0 * _side(), 0.0, t))  # 넘어지는 그림을 거꾸로
			return
		State.FLY:
			_draw_body(Vector2(0, -_lift), _lean)
			return
	_draw_body(Vector2(_jitter, 0), _lean)
	if show_hp_bar and not Engine.is_editor_hint():
		var w := 36.0
		draw_rect(Rect2(-w / 2, -72, w, 4), Color(0.1, 0.1, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, -72, w * hp / max_hp, 4), Color(0.85, 0.2, 0.2))


## 발밑을 중심으로 rot만큼 기울인 허수아비. 굳어 있을 때 살짝 찌그러진다.
func _draw_body(offset: Vector2, rot: float) -> void:
	var squash := Vector2(1.06, 0.94) if _stun_left > 0.0 else Vector2.ONE
	draw_set_transform(offset, rot, squash)
	var k := _flash_white if _flash_left > 0.0 else 0.0
	var dark := 0.3 if state == State.DEAD else 0.0
	var pole := POLE.darkened(dark).lerp(Color.WHITE, k)
	var straw := STRAW.darkened(dark).lerp(Color.WHITE, k)
	var cloth := CLOTH.darkened(dark).lerp(Color.WHITE, k)
	draw_rect(Rect2(-3, -52, 6, 52), pole)                 # 기둥
	draw_rect(Rect2(-22, -44, 44, 5), pole)                # 팔 막대
	draw_rect(Rect2(-12, -42, 24, 22), cloth)              # 옷
	draw_rect(Rect2(-12, -42, 24, 22), OUTLINE, false, 1.0)
	draw_circle(Vector2(0, -54), 9, straw)                 # 짚 머리
	draw_arc(Vector2(0, -54), 9, 0, TAU, 20, OUTLINE, 1.0)
	draw_set_transform(Vector2.ZERO)
