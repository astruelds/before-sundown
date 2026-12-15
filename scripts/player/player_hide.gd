class_name PlayerHide
extends Node2D
## 숨기 (1-12-1 2단계). 테오(Player)의 자식 노드 "Hide" (Player._ready에서 만든다).
## 규칙 (docs/game_data.md "숨기", data/player.json hiding):
##   - 숨을 곳(HidingSpot) 옆에서 Ctrl(crouch)을 누르면 그 뒤에 앉는다 (테오 자리가 숨을 곳 뒤로 옮겨짐)
##   - 숨어 있는 동안: 움직이지 못하고, 공격·막기·패링·구르기·G를 못 한다. 몸이 어두워진다 (modulate 0.8, CLAUDE.md)
##   - 앉으면 형체가 작아진다 (그림은 반쯤 낮게, 망자 눈에 보이는 크기도 절반 — 4단계에서 씀)
##   - 다시 Ctrl, 또는 이동 키를 누르면 조용히 일어선다 (소리 없음)
##   - 숨 참기(8초)는 3단계, 망자가 못 보는 것은 4단계에서 붙인다

## 숨어 있는 동안 몸 밝기 (CLAUDE.md "숨기 중: 테오 modulate 0.8로 어둡게")
@export var hidden_brightness: float = 0.8
## 앉은 몸 키 배율 (그림·형체 크기)
@export var crouch_height: float = 0.5

var spot: HidingSpot = null   # 지금 숨어 있는 곳 (없으면 null)
var _player: Player
var _just_hid: bool = false   # 숨은 그 프레임에는 같은 Ctrl로 바로 일어서지 않게


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true  # 일어서기 안내를 세상 좌표로 그린다
	z_index = 50


func is_hidden() -> bool:
	return spot != null


## 숨는다: 숨을 곳 뒤 자리로 옮겨 앉는다
func hide_in(s: HidingSpot) -> void:
	if is_hidden() or not _can_hide():
		return
	spot = s
	_just_hid = true
	_player.global_position = s.hide_point()
	_player.velocity = Vector2.ZERO
	_player.modulate = Color(hidden_brightness, hidden_brightness, hidden_brightness, _player.modulate.a)
	if _player.attack:
		_player.attack.reset_combo()
	_player.queue_redraw()
	print("숨음: %s 뒤" % s.name)


## 조용히 일어선다
func stand_up() -> void:
	if not is_hidden():
		return
	spot = null
	_player.modulate = Color(1, 1, 1, _player.modulate.a)
	_player.queue_redraw()
	print("일어섬")


## 숨을 수 있는 때: 쓰러지거나 구르거나 공격 중이 아닐 때 (달리던 중이면 멈추고 숨는다)
func _can_hide() -> bool:
	var p := _player
	if p.health and p.health.is_down():
		return false
	if p.dodge and p.dodge.is_rolling():
		return false
	if p.attack and p.attack.is_attacking():
		return false
	return p.pose == ""


func _physics_process(_delta: float) -> void:
	if not is_hidden():
		return
	if _just_hid:
		_just_hid = false
	elif Input.is_action_just_pressed("crouch") \
			or Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		stand_up()
		return
	if not is_instance_valid(spot) or (_player.health and _player.health.is_down()):
		stand_up()  # 숨을 곳이 없어졌거나 쓰러졌다
		return
	queue_redraw()


## 숨어 있는 동안 머리 위에 "[Ctrl] 일어서기"
func _draw() -> void:
	if not is_hidden():
		return
	PlayerInteract.draw_prompt(self, "crouch", tr("PROMPT_STAND_UP"),
		_player.global_position + Vector2(0, -_player.body_size.y * crouch_height - 30), 18)
