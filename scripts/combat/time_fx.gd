class_name TimeFx
extends RefCounted
## 세상 시간 빠르기 연출 (Engine.time_scale): 패링 성공의 "멈춤 → 느리게".
## Engine.time_scale = 세상 전체의 시간 배율 (1 = 보통, 0.5 = 절반 빠르기, 0 = 멈춤).
## 시간 재기는 실제 시간으로 한다 (타이머의 ignore_time_scale = true): 느려진 세상과 상관없이 0.08초·0.3초.
## 테오는 슬로우 중에도 teo_scale(0.8)만큼 움직이게, Player가 player_speed_mult()를 곱한다.

static var _gen: int = 0               # 연출 번호 (새 연출·중간 끊기가 앞 타이머를 무시하게)
static var _slow_active: bool = false
static var _world_scale: float = 1.0
static var _teo_scale: float = 1.0
static var _last_slow_ms: int = -1000000


## 멈춤 hitstop_s 뒤 (slow가 있으면) 느리게. slow: {duration_s, world_scale, teo_scale, repeat_block_s}
## allow_slow = false면 멈춤만 (설정에서 끔)
static func parry_sequence(tree: SceneTree, hitstop_s: float, slow: Dictionary, allow_slow: bool) -> void:
	_gen += 1
	var gen := _gen
	var now := Time.get_ticks_msec()
	var repeat_ms := int(float(slow.get("repeat_block_s", 3)) * 1000.0)
	var do_slow := allow_slow and not slow.is_empty() and now - _last_slow_ms >= repeat_ms
	_set_scale(0.0, 1.0, false)   # 둘 다 멈춤
	await tree.create_timer(hitstop_s, true, false, true).timeout
	if gen != _gen:
		return
	if not do_slow:
		_set_scale(1.0, 1.0, false)
		return
	_last_slow_ms = Time.get_ticks_msec()
	_set_scale(float(slow.get("world_scale", 0.5)), float(slow.get("teo_scale", 0.8)), true)
	await tree.create_timer(float(slow.get("duration_s", 0.3)), true, false, true).timeout
	if gen == _gen:
		end()


## 바로 보통 빠르기로 (반격을 시작하면 슬로우가 풀린다: slow.ends_on_attack)
static func end() -> void:
	_gen += 1
	_set_scale(1.0, 1.0, false)


static func is_slow() -> bool:
	return _slow_active


## 테오의 움직임에 곱할 값: 세상이 0.5배일 때 테오를 0.8배로 → 0.8 / 0.5 = 1.6
static func player_speed_mult() -> float:
	if not _slow_active or _world_scale <= 0.0:
		return 1.0
	return _teo_scale / _world_scale


## 실제 시간으로 바꾼 delta (반격 창 0.6초는 실제 시간으로 잰다)
static func real_delta(delta: float) -> float:
	return delta / Engine.time_scale if Engine.time_scale > 0.0 else 0.0


static func _set_scale(world: float, teo: float, slow: bool) -> void:
	Engine.time_scale = world
	_world_scale = world
	_teo_scale = teo
	_slow_active = slow
