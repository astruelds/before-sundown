@tool
class_name HitBody
extends CharacterBody2D
## 맞는 몸 (1-5에서 허수아비에서 떼어 냄). 허수아비·망자가 이 스크립트를 물려받는다 (extends HitBody).
## 맞으면: 흰 번쩍 + 충격 불꽃 → 멈춤(역경직) → 굳음(경직, 좌우 1px 떨림, 뒤로 14° 젖힘)
##   → 맞은 방향으로 밀려남 (뒤가 막히면 그 자리에서 휘청 더).
## 4타 플라잉킥: 뒤로 날아가 넘어졌다가 일어난다. HP가 0이 되면 쓰러진다.
## 원점 = 발밑 가운데. 자식 "Hurtbox"(맞는 원)가 몸통 가운데에 있다. 수치는 weapons.json hit_feel·hit_reaction.
##
## 물려받는 쪽이 채우는 함수 (비워 두면 아무것도 안 함):
##   _act(delta)            멀쩡히 서 있을 때 할 일 (망자: 배회·추격·공격)
##   _on_hit(info)          맞은 순간 (망자: 하던 공격 끊기, 알아채기)
##   _on_dead_process(delta) 쓰러진 뒤 (허수아비: 다시 서기, 망자: 흐려지며 사라짐)
##   _hit_cue()·_fall_cue()  맞을 때·쓰러질 때 나는 소리 (data/sfx_cues.json 이름)
##   _draw_shape(white, dark) 몸 그림 (발밑 기준). white = 흰 번쩍 비율, dark = 어둡게 비율
##   _draw_overlay(c)       기울지 않는 덧그림 (HP 막대, 머리 위 표시). 맨 위 층(OverHead) c에 그린다

@export var max_hp: float = 30.0
## 망자 등급처럼 밀림·넘어짐을 정한다: weak / normal / strong / elite / boss
@export_enum("weak", "normal", "strong", "elite", "boss") var rank: String = "normal"
## 클릭해서 대상으로 지정할 수 있는가 (1-6)
@export var can_target: bool = true
## 머리 위 HP 막대. HP가 깎인 적에게만 보인다 (2026-12-26: 안 맞은 적은 집·나무 뒤에 숨어 있어도 막대로 드러나지 않게)
@export var show_hp_bar: bool = true
## HP 막대 높이 (발밑에서 위로 px)
@export var hp_bar_y: float = -72.0

enum State { STAND, FLY, LIE, GET_UP, DEAD }

var hp: float = 30.0
var state: State = State.STAND
var _flash_left: float = 0.0
var _flash_white: float = 0.65
var _hitstop_left: float = 0.0  # 멈춤: 아무것도 안 움직임
var _stun_left: float = 0.0     # 굳음: 떨리고 젖혀 있음
var _push_velocity: Vector2 = Vector2.ZERO
var _push_left: float = 0.0
var _shoved_mask: int = 0       # 방패 돌진에 밀리는 동안 꺼 둔 충돌 층 (테오·다른 적에게 안 걸리게)
var _lean: float = 0.0          # 젖힌 각도 (라디안)
var _lean_target: float = 0.0
var _state_time: float = 0.0
var _lie_time: float = 0.0   # 완전히 누운 순간부터 센 시간 (맞아서 잠깐 멈춘 동안에도 흐른다)
var _fly_dir: Vector2 = Vector2.RIGHT
var _lift: float = 0.0          # 날아갈 때 떠오른 높이 (그림만)
var _jitter: float = 0.0
var _pending_down: bool = false # 멈춤이 끝나면 쓰러짐
var _pending_fly: bool = false  # 멈춤이 끝나면 날아감
var _parried: bool = false      # 패링당해 휘청이는 중: 노란 테두리 (반격하라는 표시)


func _ready() -> void:
	hp = max_hp
	motion_mode = MOTION_MODE_FLOATING
	if Engine.is_editor_hint():
		return
	OverHead.attach(self, _draw_overlay)
	var hb := get_node_or_null("Hurtbox") as Hurtbox
	if hb:
		hb.hit_taken.connect(_on_hit_taken)
	if can_target:
		add_to_group("targetable")


## 클릭 상자: 발밑 기준으로 몸을 덮는 네모 (조금 넉넉하게). 마우스가 이 안이면 "이 몸을 클릭했다".
func get_click_rect() -> Rect2:
	return Rect2(-18, -60, 36, 62)


## 맵 좌표의 점이 클릭 상자 안인가
func contains_click(world_point: Vector2) -> bool:
	var r := get_click_rect()
	r.position += global_position
	return r.has_point(world_point)


## 서 있고, 멈춤·굳음·밀림이 없는가 (= 스스로 움직일 수 있는가)
func is_free() -> bool:
	return state == State.STAND and _hitstop_left <= 0.0 and _stun_left <= 0.0 and _push_left <= 0.0 \
		and not _pending_fly and not _pending_down


func is_dead() -> bool:
	return state == State.DEAD


func _hit_reaction() -> Dictionary:
	return GameData.weapons_all.get("hit_reaction", {}).get("monster", {})


func _knockdown_flight() -> Dictionary:
	return HitFeel.data().get("knockdown_flight", {})


# ---------------------------------------------------------------- 맞음

func _on_hit_taken(info: Dictionary) -> void:
	if state == State.DEAD and not _can_hit_while_down():
		return
	var was_down := state == State.DEAD
	var dmg := _adjust_damage(info)
	hp = max(0.0, hp - dmg)
	var killed := hp <= 0.0
	var grade_name: String = info.get("grade", "normal")
	var g := HitFeel.grade(grade_name)

	# ② 흰 번쩍(이 몸에만) + 충격 불꽃 (세기 5단계)
	_flash_left = float(g.get("flash_ms", 60)) / 1000.0
	_flash_white = float(g.get("flash_white", 0.65)) * HitFeel.flash_mult()  # 설정 "번쩍임"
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
		HitFeel.spawn_alert(get_parent(), global_position + Vector2(0, hp_bar_y - 6.0))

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
		if info.get("shove", false):  # 방패 돌진: 멈춤 없이 바로, 서로 걸리지 않고 밀려난다
			_hitstop_left = 0.0
			_end_shove()
			_shoved_mask = collision_mask & 6
			collision_mask &= ~6
	_on_hit(info)
	# 소리: 맞은 몸의 '퍽' (무기 소리는 때린 쪽이 낸다) + 쓰러지는 소리. 밤에 다시 일어날 몸인지는 _on_hit이 정한다
	if dmg > 0.0:
		SfxCue.play(get_parent(), global_position, _hit_cue())
	if hp <= 0.0 and not was_down:
		SfxCue.play(get_parent(), global_position, _fall_cue())
	queue_redraw()


# ---------------------------------------------------------------- 시간 흐름

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _flash_left > 0.0:
		_flash_left -= delta  # 번쩍은 멈춤 중에도 흐른다

	if state in [State.LIE, State.DEAD]:
		_lie_time += delta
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
			_on_dead_process(delta)
	queue_redraw()


func _end_shove() -> void:
	collision_mask |= _shoved_mask
	_shoved_mask = 0


func _update_stand(delta: float) -> void:
	if _push_left <= 0.0:
		_end_shove()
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
		return
	if _parried:
		_parried = false  # 휘청임이 끝나면 노란 테두리도 사라진다
		queue_redraw()
	_jitter = 0.0
	_lean = move_toward(_lean, 0.0, delta * 3.0)  # 젖힌 몸이 돌아옴
	if _push_left <= 0.0:
		_act(delta)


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
	if state not in [State.LIE, State.DEAD]:
		_lie_time = 0.0  # 넘어지던 몸이 바닥에 닿았다 (LIE → DEAD로 바뀔 때는 이어서 센다)
	state = s
	_end_shove()
	_state_time = 0.0
	_stun_left = 0.0
	_push_left = 0.0
	_jitter = 0.0
	if s == State.STAND:
		_lean = 0.0
		_lean_target = 0.0
	queue_redraw()


## 휘청 (튕겨내기를 당함 등): seconds 동안 굳고, 하던 공격이 끊긴다. 피해는 없다.
## 패링당했다: 휘청이는 동안 몸에 노란 테두리 (success_fx.hint_ko)
func mark_parried() -> void:
	_parried = true
	queue_redraw()


func stagger(seconds: float) -> void:
	if state != State.STAND:
		return
	_stun_left = max(_stun_left, seconds)
	_lean_target = deg_to_rad(10.0) * (1.0 if randf() < 0.5 else -1.0)
	_on_staggered()
	queue_redraw()


## 쓰러진 몸을 다시 세운다 (HP 가득)
func revive() -> void:
	hp = max_hp
	_set_state(State.STAND)


# ---------------------------------------------------------------- 물려받는 쪽이 채우는 함수

func _act(_delta: float) -> void:
	pass


func _on_hit(_info: Dictionary) -> void:
	pass


## 맞을 때 몸에서 나는 소리
func _hit_cue() -> String:
	return "body_hit"


## HP가 0이 되어 쓰러질 때 나는 소리
func _fall_cue() -> String:
	return "fall_body"


func _on_staggered() -> void:
	pass


func _on_dead_process(_delta: float) -> void:
	pass


## 맞은 피해를 고친다 (망자: 밤에는 신성 피해만, 낮에는 신성 피해 30% 더함). 기본은 그대로
func _adjust_damage(info: Dictionary) -> float:
	return float(info.get("damage", 0.0))


## 쓰러진 뒤에도 맞을 수 있는가 (망자: 밤에 넘어져 다시 일어나려는 몸은 성물로 마무리할 수 있다)
func _can_hit_while_down() -> bool:
	return false


func _draw_shape(_white: float, _dark: float) -> void:
	pass


func _draw_overlay(c: CanvasItem) -> void:
	if show_hp_bar and hp < max_hp and not Engine.is_editor_hint() and state == State.STAND:
		var w := 36.0
		c.draw_rect(Rect2(-w / 2, hp_bar_y, w, 4), Color(0.1, 0.1, 0.1, 0.8))
		c.draw_rect(Rect2(-w / 2, hp_bar_y, w * hp / max_hp, 4), Color(0.85, 0.2, 0.2))


# ---------------------------------------------------------------- 그림

func _draw() -> void:
	var rot := _lean
	var offset := Vector2(_jitter, 0)
	match state:
		State.DEAD, State.LIE:
			rot = PI / 2.0 * _side()
			offset = Vector2.ZERO
		State.GET_UP:
			var t := clampf(_state_time / (float(_knockdown_flight().get("getup_ms", 360)) / 1000.0), 0.0, 1.0)
			rot = lerpf(PI / 2.0 * _side(), 0.0, t)  # 넘어지는 그림을 거꾸로
			offset = Vector2.ZERO
		State.FLY:
			offset = Vector2(0, -_lift)
	# 발밑을 중심으로 기울이고, 굳어 있을 때 살짝 찌그러뜨린다
	var squash := Vector2(1.06, 0.94) if _stun_left > 0.0 else Vector2.ONE
	draw_set_transform(offset, rot, squash)
	_draw_shape(_flash_white if _flash_left > 0.0 else 0.0, 0.3 if state == State.DEAD else 0.0)
	if _parried:
		draw_rect(get_click_rect().grow(1.0), Color(1.0, 0.88, 0.2), false, 2.0)
	draw_set_transform(Vector2.ZERO)
