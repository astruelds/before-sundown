class_name PlayerQuickItems
extends Node
## 소모품 퀵슬롯 1~4 (2026-12-17 1단계, player.json quickslots.items, data/consumables.json).
## 상태: GameState.quick_items["1"~"4"] = {"id", "count", "left_s"(켜는 것), "on"(켜짐), "auto"(빵·약 자동 사용)}
## - 켜고 끄는 것(성수·성유·밤눈 포션, consumables.json): 숫자 키 또는 칸 클릭 = 켜기/끄기.
##   켜 있는 동안 실제 시간으로 seconds씩 줄고, 한 개를 다 쓰면 숫자 −1 후 다음 것이 이어서 탄다.
##   끄면 쓰던 것의 남은 시간은 남는다. 0개면 저절로 꺼진다.
## - 빵·약: 칸 클릭 = 자동 사용 켜기/끄기(칸 모서리 A). 숫자 키 = 바로 쓰기 → 2단계(먹기 규칙)에서. 자동 사용 → 3단계
## - 숨어 있는 동안은 모두 멈춘다 (숫자 키·클릭 안 되고, 켜 둔 것의 시간도 흐르지 않음, quickslots.items.hiding_ko)

const SLOTS := ["1", "2", "3", "4"]

var _player: Player


func _ready() -> void:
	_player = get_parent() as Player


## 소모품 칸에 든 물건 id에 맞는 켜고 끄는 효과 (consumables.json). 없으면 {} (빵·약)
## 성수는 가방 물건 id가 holy_water이고, 효과는 holy_water_anoint (uses_item)
static func consumable_for(id: String) -> Dictionary:
	for c in GameData.consumables.values():
		if c is Dictionary and (str(c.get("id", "")) == id or str(c.get("uses_item", "")) == id):
			return c
	return {}


func entry(slot: String) -> Dictionary:
	return GameState.quick_items.get(slot, {}) if slot in SLOTS else {}


func is_toggle_item(slot: String) -> bool:
	return not consumable_for(str(entry(slot).get("id", ""))).is_empty()


## 켜 둔 것의 지나간 비율 (0 = 새것, 1 = 다 씀). 꺼져 있고 쓰던 게 없으면 0
func elapsed_ratio(slot: String) -> float:
	var e := entry(slot)
	var c := consumable_for(str(e.get("id", "")))
	var full := float(c.get("seconds", 0))
	var left := float(e.get("left_s", 0.0))
	if full <= 0.0 or left <= 0.0:
		return 0.0
	return clampf(1.0 - left / full, 0.0, 1.0)


## 지금 켜져 있는 효과 중 이 id의 것 (없으면 {})
func active_effect(id: String) -> Dictionary:
	for slot in SLOTS:
		var e := entry(slot)
		if str(e.get("id", "")) == id and bool(e.get("on", false)):
			return consumable_for(id).get("effect", {})
	return {}


func _paused() -> bool:
	return _player != null and _player.is_hidden()


## 숫자 키 1~4: 켜는 것은 켜기/끄기, 빵·약은 바로 쓰기 (2단계)
func press(slot: String) -> void:
	if _paused():
		return
	var e := entry(slot)
	if e.is_empty():
		return
	if is_toggle_item(slot):
		toggle(slot)
	else:
		print("퀵슬롯 %s: %s 바로 쓰기는 다음 단계(먹기 규칙)에서" % [slot, e.get("id", "")])


## 칸 클릭: 켜는 것은 켜기/끄기, 빵·약은 자동 사용 켜기/끄기
func click(slot: String) -> void:
	if _paused():
		return
	var e := entry(slot)
	if e.is_empty():
		return
	if is_toggle_item(slot):
		toggle(slot)
	else:
		e["auto"] = not bool(e.get("auto", false))
		print("퀵슬롯 %s: 자동 사용 %s" % [slot, "켬" if e["auto"] else "끔"])


func toggle(slot: String) -> void:
	var e := entry(slot)
	var c := consumable_for(str(e.get("id", "")))
	if int(e.get("count", 0)) <= 0:
		e["on"] = false
		print("퀵슬롯 %s: 남은 것이 없다" % slot)
		return
	e["on"] = not bool(e.get("on", false))
	if e["on"] and float(e.get("left_s", 0.0)) <= 0.0:
		e["left_s"] = float(c.get("seconds", 60))
	print("%s: %s (%d개, 이번 것 %.0f초 남음)" % [c.get("id", ""), "켬" if e["on"] else "끔", e["count"], e["left_s"]])


func _process(delta: float) -> void:
	for i in SLOTS.size():
		if Input.is_action_just_pressed("item_%d" % (i + 1)):
			press(SLOTS[i])
	if _paused():
		return  # 숨어 있는 동안 켜 둔 것의 시간도 멈춘다
	var dt := TimeFx.real_delta(delta)  # 실제 시간으로 준다 (패링 슬로우와 상관없이)
	for slot in SLOTS:
		var e := entry(slot)
		if e.is_empty() or not bool(e.get("on", false)):
			continue
		e["left_s"] = float(e.get("left_s", 0.0)) - dt
		if e["left_s"] > 0.0:
			continue
		var c := consumable_for(str(e.get("id", "")))
		e["count"] = int(e.get("count", 0)) - 1
		if e["count"] > 0:
			e["left_s"] = float(c.get("seconds", 60))
			print("%s: 다음 것 (%d개 남음)" % [c.get("id", ""), e["count"]])
		else:
			e["count"] = 0
			e["left_s"] = 0.0
			e["on"] = false
			print("%s: 다 썼다" % c.get("id", ""))
