class_name PlayerSwap
extends Node
## 손에 든 것을 바꿔 든다 (game_data.md 10-9 "장비 퀵슬롯", 11절).
## - 마우스 휠 또는 X = 등에 멘 것과, 숫자 7~9 = 그 칸에 등록한 것과 맞바꾼다.
## - 걸리는 시간은 player.json quickslots.gear.swap_seconds (0.4초). 다 지난 순간 바뀐다.
## - 바꾸는 동안 공격·막기·패링·구르기·던지기를 못 한다 (Player.combat_locked_by_sneak). 걷기는 된다.
## - 휘두르는 중이면 타격 프레임이 지난 뒤부터 바꿀 수 있다 (막기로 끊는 것과 같은 규칙).
## 무엇이 어디로 가는지는 GameState.swap_hand_and_back·swap_with_key가 정한다.

const GEAR_KEYS := ["7", "8", "9"]

## 휠은 한 번 굴려도 신호가 여러 개 온다. 이만큼 조용했다가 온 것만 새로 굴린 것으로 본다 (초)
@export var wheel_gap_s: float = 0.2

var _player: Player
var _left: float = 0.0
var _key: String = ""   # 무엇과 바꾸는 중인가: "" = 등, "7"~"9" = 숫자 칸
var _wheel_quiet: float = 99.0


func _ready() -> void:
	_player = get_parent() as Player


func is_swapping() -> bool:
	return _left > 0.0


## 바꾸는 동안 0 → 1 (HUD 덮개용)
func progress() -> float:
	return 1.0 - _left / _seconds() if is_swapping() else 0.0


func _seconds() -> float:
	return float(GameData.player.get("quickslots", {}).get("gear", {}).get("swap_seconds", 0.4))


func _input(event: InputEvent) -> void:
	for key: String in GEAR_KEYS:
		if event.is_action_pressed("gear_" + key):
			start(key)
			return
	if not event.is_action_pressed("swap_weapon"):
		return
	if event is InputEventMouseButton:
		var fresh := _wheel_quiet >= wheel_gap_s
		_wheel_quiet = 0.0
		if not fresh:
			return
	start()


## 바꾸기 시작 (key: "" = 등에 멘 것, "7"~"9" = 숫자 칸). 지금 못 바꾸거나 그 자리가 비었으면 false
func start(key: String = "") -> bool:
	var p := _player
	var other: Dictionary = GameState.equipment["back_weapon"] if key == "" else GameState.gear_at_key(key)
	if is_swapping() or other.is_empty():
		return false
	if p.pose != "" or p.is_hidden() or p.health.is_down() or p.health.is_pushed() or p.dodge.is_rolling() \
			or p.block.is_blocking() or p.parry.is_parrying() or p.quick.is_using() or not p.attack.can_cancel():
		return false
	p.attack.reset_combo()
	_key = key
	_left = _seconds()
	p.queue_redraw()
	return true


func _physics_process(delta: float) -> void:
	_wheel_quiet += TimeFx.real_delta(delta)
	if _left <= 0.0:
		return
	_left -= delta
	if _player.health.is_down():
		_left = 0.0  # 바꾸다 쓰러졌다: 그만둔다
	elif _left <= 0.0:
		if _key == "":
			GameState.swap_hand_and_back()
		else:
			GameState.swap_with_key(_key)
		Toast.say(get_tree(), GameData.item_name(str(GameState.hand_gear().get("id", ""))))
	_player.queue_redraw()
