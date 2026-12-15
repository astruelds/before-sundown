class_name PlayerNightEye
extends Node
## 밤눈 포션 (2026-12-15, data/consumables.json night_eye_potion). 1-12c에 맞춘 효과만.
## - 퀵슬롯 칸(지금은 시험용으로 4번, 숫자 키 4)을 누르면 켜기/끄기.
## - 켜 있는 동안 한 병에 실제 시간 3분씩 줄고, 다 쓰면 병 수가 1 줄며 다음 병이 저절로 이어진다.
##   끄면 쓰던 병의 남은 시간은 남는다. 0병이면 저절로 꺼진다.
## - 효과(밤 시야 NightVision이 읽음): 빛 없는 시야 3m → 6m(흑백 그대로), 시야 밖 달빛 18% → 30%.
##   망자를 부르지 않는다. 잉크와 함께면 ×1.5.
## 퀵슬롯 화면(시계 테두리)과 가방은 아이템 바·가방 단계에서. 숨어 있을 때 멈추기는 숨기(1-12-1)에서.
## 상태: GameState.quick_items["4"] = {"id": "night_eye_potion", "count": 병 수, "left_s": 쓰던 병의 남은 초, "on": 켜짐}

const ID := "night_eye_potion"
## 시험용으로 포션을 둔 퀵슬롯 칸과 그 키
@export var slot: String = "4"
@export var key_action: String = "item_4"


func _data() -> Dictionary:
	return GameData.get_consumable(ID)


func _entry() -> Dictionary:
	var e: Dictionary = GameState.quick_items.get(slot, {})
	return e if e.get("id", "") == ID else {}


func is_on() -> bool:
	return bool(_entry().get("on", false))


## 효과 값 (켜져 있지 않으면 {})
func effect() -> Dictionary:
	return _data().get("effect", {}) if is_on() else {}


func toggle() -> void:
	var e := _entry()
	if e.is_empty() or int(e.get("count", 0)) <= 0:
		print("밤눈 포션이 없다")
		return
	e["on"] = not bool(e.get("on", false))
	if e["on"] and float(e.get("left_s", 0.0)) <= 0.0:
		e["left_s"] = float(_data().get("seconds", 180))
	print("밤눈 포션: %s (%d병, 이 병 %.0f초 남음)" % ["켬" if e["on"] else "끔", e["count"], e["left_s"]])


func _process(delta: float) -> void:
	if Input.is_action_just_pressed(key_action):
		toggle()
	var e := _entry()
	if e.is_empty() or not e.get("on", false):
		return
	var player := get_parent() as Player
	if player and player.is_hidden():
		return  # 숨어 있는 동안은 퀵슬롯 시간이 멈춘다 (CLAUDE.md "숨어 있으면 모두 멈춤")
	# 실제 시간으로 준다 (패링 슬로우와 상관없이). 게임이 멈추면(창·대화) 이 노드도 멈춘다
	e["left_s"] = float(e.get("left_s", 0.0)) - TimeFx.real_delta(delta)
	if e["left_s"] <= 0.0:
		e["count"] = int(e.get("count", 0)) - 1
		if e["count"] > 0:
			e["left_s"] = float(_data().get("seconds", 180))
			print("밤눈 포션: 다음 병 (%d병 남음)" % e["count"])
		else:
			e["count"] = 0
			e["left_s"] = 0.0
			e["on"] = false
			print("밤눈 포션을 다 썼다")
