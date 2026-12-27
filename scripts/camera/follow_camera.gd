class_name FollowCamera
extends Camera2D
## 따라가는 카메라 (CLAUDE.md 7절).
## - 테오(target)를 부드럽게 따라간다 (position_smoothing).
## - 마우스 커서 쪽을 조금 더 보여 준다 (최대 look_ahead_max_m 미터).
## - 맵 밖이 보이지 않게 맵 끝(limit)에서 멈춘다.
## - 줌은 1.0 고정. 연출 장면에서는 follow = false로 두고 다른 곳으로 옮긴다.

## 따라갈 대상 (테오)
@export var target: Node2D
## 맵 크기를 잴 바닥 층. 이 층에 칠한 칸 전체가 카메라가 보여 줄 수 있는 넓이다.
@export var bounds_layer: TileMapLayer
## 커서 쪽으로 더 보여 주는 최대 거리 (미터). 1m = 32px.
@export_range(0.0, 2.0, 0.1) var look_ahead_max_m: float = 2.0
## 화면 가운데에서 커서까지 거리의 몇 배만큼 카메라를 옮길지. 0이면 커서를 따라가지 않는다.
@export_range(0.0, 0.5, 0.01) var look_ahead_ratio: float = 0.15
## 따라가는 빠르기. 클수록 바짝 붙고, 작을수록 느긋하게 따라온다.
@export var follow_speed: float = 5.0
## false면 따라가기를 멈춘다 (연출 장면에서 카메라를 다른 곳으로 옮길 때).
@export var follow: bool = true

# 화면 흔들림 (타격감). shake()로 시작한다.
var _shake_amp: float = 0.0
var _shake_hz: float = 0.0
var _shake_time: float = 0.0
var _shake_left: float = 0.0
var _shake_x_ratio: float = 0.5
var _last_punch_ms: int = -100000


func _ready() -> void:
	zoom = Vector2.ONE
	position_smoothing_enabled = true
	position_smoothing_speed = follow_speed
	_apply_limits()
	if target:
		global_position = target.global_position
		reset_smoothing()  # 처음에는 미끄러지지 않고 바로 테오 위에서 시작
	make_current()


func _process(delta: float) -> void:
	_update_shake(delta)
	if not follow or target == null:
		return
	global_position = target.global_position + _look_ahead()


## 화면 흔들림. 진폭(px)·빠르기(Hz)·시간(초)·가로 비율. 세로 위주로 흔들고, 끝으로 갈수록 제곱으로 줄어든다.
## 이미 흔들리는 중이면 더 센 쪽을 따른다. 설정의 흔들림 세기(Settings.screen_shake)를 곱한다.
func shake(amp_px: float, hz: float, time_s: float, x_ratio: float = 0.5) -> void:
	# Settings(전역)는 이름 대신 경로로 찾는다: 맵 생성 도구(--script)에서도 이 스크립트가 읽히게
	var settings := get_node_or_null("/root/Settings")
	if settings:
		amp_px *= float(settings.get("screen_shake"))
	if amp_px <= 0.0:
		return
	if _shake_left > 0.0 and _shake_amp * _shake_left / _shake_time > amp_px:
		return
	_shake_amp = amp_px
	_shake_hz = hz
	_shake_time = time_s
	_shake_left = time_s
	_shake_x_ratio = x_ratio


## 짧은 확대: 0.05초 다가갔다가 0.15초에 돌아온다. 2초 안에 다시 하지 않는다 (마지막 한 방 add는 늘 한다)
func punch(rule: Dictionary, add: float = 0.0) -> void:
	var now := Time.get_ticks_msec()
	if add <= 0.0 and now - _last_punch_ms < int(float(rule.get("cooldown_s", 2.0)) * 1000.0):
		return
	_last_punch_ms = now
	var k := 1.0 + (add if add > 0.0 else float(rule.get("zoom_add", 0.06)))
	var t := create_tween()
	t.tween_property(self, "zoom", Vector2.ONE * k, float(rule.get("in_s", 0.05)))
	t.tween_interval(float(rule.get("hold_s", 0.05)))
	t.tween_property(self, "zoom", Vector2.ONE, float(rule.get("out_s", 0.15)))


func _update_shake(delta: float) -> void:
	if _shake_left <= 0.0:
		offset = Vector2.ZERO
		return
	_shake_left = max(0.0, _shake_left - delta)
	var k := _shake_left / _shake_time
	var amp := _shake_amp * k * k  # 제곱 감쇠
	var t := (_shake_time - _shake_left) * _shake_hz * TAU
	# offset은 부드럽게 따라가기와 상관없이 화면만 옮긴다. 픽셀에 맞춰 반올림.
	offset = Vector2(sin(t * 1.3) * amp * _shake_x_ratio, sin(t) * amp).round()


## 커서 쪽으로 얼마나 더 보여 줄지 (픽셀).
## 화면 가운데 기준 마우스 위치를 쓴다 (맵 위치를 쓰면 카메라가 움직일 때마다 커서도 같이 밀려 계속 따라가 버린다).
func _look_ahead() -> Vector2:
	var vp := get_viewport()
	var from_center := vp.get_mouse_position() - vp.get_visible_rect().size / 2.0
	return (from_center * look_ahead_ratio).limit_length(look_ahead_max_m * NoiseBus.METER)


## 바닥 층에 칠한 칸 범위로 카메라 끝을 정한다.
func _apply_limits() -> void:
	if bounds_layer == null:
		return
	var used := bounds_layer.get_used_rect()  # 칸 단위
	var cell := Vector2(bounds_layer.tile_set.tile_size)
	var top_left := bounds_layer.to_global(Vector2(used.position) * cell)
	var bottom_right := bounds_layer.to_global(Vector2(used.end) * cell)
	limit_left = int(top_left.x)
	limit_top = int(top_left.y)
	limit_right = int(bottom_right.x)
	limit_bottom = int(bottom_right.y)
	limit_smoothed = true
