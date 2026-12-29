class_name PlayerDodge
extends Node
## 구르기 (Space). 테오(Player)의 자식 노드 "Dodge".
## 규칙 (CLAUDE.md 9절 "전투", docs/game_data.md "구르기", data/player.json dodge):
##   - 움직이는 방향으로, 가만히 있으면 커서 반대쪽으로(뒤로 빠지기) distance_m만큼 seconds 동안 굴러간다
##   - 처음 invincible_seconds 동안 무적: 맞아도 피해 0, 밀리지 않음
##   - 끝난 뒤 cooldown 동안은 다시 구르지 못한다 (누르고 있어도 연달아 구르지 않음)
##   - 구르는 동안은 공격·막기·패링을 못 한다. 구르기를 누르면 연속 공격이 끊긴다
##   - 쳐내는(패링) 동작 중에는 구르지 못한다 (패링은 한 번 누르면 끝까지 — 마구 누르면 위험하게)
## 빵 기운(구르기 10)은 1-9, 구르는 소리(낮 3m·밤 6m)는 1-11에서 붙인다.

signal rolled_out   # 구르기가 끝난 순간 (기술 "롤링 썬더"가 이어서 내려친다)

## 구르는 동안 몸 그림 크기 배율 (임시 네모: 납작하고 넓게). 그림(dodge)이 붙으면 쓰지 않는다.
@export var squash: Vector2 = Vector2(1.3, 0.45)

var _player: Player
var _distance_px: float = 80.0
var _seconds: float = 0.35
var _invincible_s: float = 0.25
var _cooldown_s: float = 0.8

var _time: float = 0.0          # 구르기 시작 뒤 지난 시간
var _rolling: bool = false
var _cooldown_left: float = 0.0
var _dir: Vector2 = Vector2.DOWN
var _now: Dictionary = {}       # 지금 구르기의 {"px", "seconds", "safe_s", "cooldown"} (Space와 기술이 다르다)


func _ready() -> void:
	_player = get_parent() as Player
	var d: Dictionary = GameData.player.get("dodge", {})
	_distance_px = float(d.get("distance_m", 2.5)) * NoiseBus.METER
	_seconds = float(d.get("seconds", 0.35))
	_invincible_s = float(d.get("invincible_seconds", 0.25))
	_cooldown_s = float(d.get("cooldown", 0.8))


func is_rolling() -> bool:
	return _rolling


## 맞아도 피해가 없는 때 (구르기 처음 0.25초)
func is_invincible() -> bool:
	return _rolling and _time < float(_now["safe_s"])


func get_dodge_dir() -> Vector2:
	return _dir


## 구르는 속도 (픽셀/초). Player가 이동할 때 쓴다.
func get_velocity() -> Vector2:
	return _dir * (float(_now["px"]) / float(_now["seconds"]))


## 0~1: 구르기가 얼마나 지났나 (그림용)
func get_progress() -> float:
	return clampf(_time / float(_now["seconds"]), 0.0, 1.0) if _rolling else 0.0


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	if _rolling:
		_time += delta
		if _time >= float(_now["seconds"]) - 0.0001:  # 소수 계산 오차로 한 프레임 더 구르지 않게
			_finish()
		return
	if Input.is_action_just_pressed("dodge") and _can_start():
		_start()


func _can_start() -> bool:
	if _cooldown_left > 0.0:
		return false
	if _player.parry and _player.parry.is_parrying():
		return false
	if _player.health and _player.health.is_down():
		return false
	if _player.is_hidden() or _player.combat_locked_by_sneak():
		return false  # 앉아 있거나 숨어 있으면 구르지 않는다 (Space를 누르면 0.2초 만에 일어선 뒤 구른다, PlayerSteps)
	if _player.stamina and not _player.stamina.can_act():
		return false  # 숨 고르는 중
	if _player.attack and not _player.attack.can_cancel():
		return false  # 공격의 타격 프레임 전에는 끊고 구를 수 없다 (combo.cancel)
	return true


func _start() -> void:
	# 방향: 이동 키 쪽. 가만히 있으면 커서 반대쪽(적에게서 물러나기)
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_dir = input_dir.normalized() if input_dir != Vector2.ZERO else -_player.get_aim_direction()
	if _player.attack:
		_player.attack.reset_combo()
	if _player.stamina:
		_player.stamina.try_spend("dodge")  # 빵 기운 10
	_begin({"px": _distance_px * DrainPool.roll_mult(get_tree(), _player.global_position), "seconds": _seconds, "safe_s": _invincible_s, "cooldown": _cooldown_s})


## 기술이 시키는 구르기: 정한 거리·시간만큼. Space 구르기의 대기 시간은 건드리지 않는다.
## safe_s = 무적 시간 (안 적으면 끝까지). 대쉬 차징은 구르지 않고 달리므로 0
func roll(dir: Vector2, px: float, seconds: float, safe_s: float = -1.0) -> void:
	_dir = dir
	_begin({"px": px, "seconds": seconds, "safe_s": seconds if safe_s < 0.0 else safe_s, "cooldown": _cooldown_left})


## 여기서 멈춘다 (대쉬 차징이 벽이나 큰 적에게 막혔을 때)
func end_roll() -> void:
	if _rolling:
		_time = float(_now["seconds"])
		_finish()


func _finish() -> void:
	_rolling = false
	_cooldown_left = float(_now["cooldown"])
	_player.queue_redraw()
	rolled_out.emit()


func _begin(roll_now: Dictionary) -> void:
	_now = roll_now
	_rolling = true
	_time = 0.0
	_player.queue_redraw()
