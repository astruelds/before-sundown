class_name PlayerQuickItems
extends Node
## 소모품 퀵슬롯 1~4 (2026-12-17 1단계, player.json quickslots.items, data/consumables.json).
## 상태: GameState.quick_items["1"~"4"] = {"id", "count", "left_s"(켜는 것), "on"(켜짐), "auto"(빵·약 자동 사용)}
## - 켜고 끄는 것(성수·성유·밤눈 포션, consumables.json): 숫자 키 또는 칸 클릭 = 켜기/끄기.
##   켜 있는 동안 실제 시간으로 seconds씩 줄고, 한 개를 다 쓰면 숫자 −1 후 다음 것이 이어서 탄다.
##   끄면 쓰던 것의 남은 시간은 남는다. 0개면 저절로 꺼진다.
## - 빵·약: 칸 클릭 = 자동 사용 켜기/끄기(칸 모서리 A). 숫자 키 = 바로 쓰기 (2단계, 아래). 자동 사용 → 3단계
## - 바로 쓰기 (2026-12-18 2단계, player.json vitals_2026_12_08.hp.eat, data/medicines.json):
##   음식: 공복률 100%면 못 먹음(말풍선, 칸 잠깐 흐리게). 공복률 += 배부름(넘치면 버림), HP += 배부름 × 0.25.
##         먹기 전 공복률 70% 이상이면 HP 없음, 싸우는 중(최근 5초)엔 HP 절반.
##   약·약초·붕대: HP 최대치의 heal_pct%를 over_seconds 동안 나눠 채움. 포션은 대기시간 8초를 함께 씀(칸에 원형 덮개).
##         포션을 마시면 빈 병이 가방에 남는다 (medicines.json bottle_return).
##   쓰는 동안(음식 0.5초, 약 use_seconds) 테오는 멈추고, 효과는 다 쓴 순간 들어간다.
## - 숨어 있는 동안은 모두 멈춘다 (숫자 키·클릭 안 되고, 켜 둔 것의 시간도 흐르지 않음, quickslots.items.hiding_ko)

const SLOTS := ["1", "2", "3", "4"]

var _player: Player
var _med_cd_left: float = 0.0      # 포션들이 함께 쓰는 대기시간 남은 초 (medicines.json shared_cooldown_seconds)
var _using: Dictionary = {}        # 지금 먹는·마시는 중: {"slot", "id", "left"}
var _heals: Array = []             # 나눠 차는 회복: [{"per_s", "left"}]
var _refused: Dictionary = {}      # 칸 → 흐리게 보일 남은 초 (못 먹을 때)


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


## 칸의 원형 덮개 비율: 켠 것은 지나간 시간, 포션은 함께 쓰는 대기시간 (0이면 덮개 없음)
func wipe_ratio(slot: String) -> float:
	var e := entry(slot)
	if bool(e.get("on", false)):
		return elapsed_ratio(slot)
	var med: Dictionary = GameData.medicines.get(str(e.get("id", "")), {})
	if _med_cd_left > 0.0 and bool(med.get("cooldown", false)):
		var full := float(GameData.medicines_all_cooldown())
		return clampf(1.0 - _med_cd_left / full, 0.0, 1.0) if full > 0.0 else 0.0
	return 0.0


## 못 먹어서 잠깐 흐리게 보일 칸인가
func is_refused(slot: String) -> bool:
	return float(_refused.get(slot, 0.0)) > 0.0


## 먹는·마시는 중인가 (그동안 테오는 멈춘다)
func is_using() -> bool:
	return not _using.is_empty()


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
		use_now(slot)


func _eat_rules() -> Dictionary:
	return GameData.player.get("vitals_2026_12_08", {}).get("hp", {}).get("eat", {})


## 빵·약 바로 쓰기: 쓸 수 있으면 쓰기 시작하고 true (효과는 다 쓴 순간 _finish_use에서)
func use_now(slot: String) -> bool:
	if is_using() or (_player and _player.swap and _player.swap.is_swapping()) or (_player and _player.health and _player.health.is_down()):
		return false
	var e := entry(slot)
	var id := str(e.get("id", ""))
	if int(e.get("count", 0)) <= 0:
		print("퀵슬롯 %s: 남은 것이 없다" % slot)
		return false
	var seconds := 0.0
	if GameData.foods.has(id):
		if GameState.hunger >= float(_eat_rules().get("cannot_eat_at", 100)):
			_refused[slot] = float(_eat_rules().get("refused_flash_s", 0.4))
			SpeechBubble.say(_player, "bark_too_full")
			return false
		seconds = float(_eat_rules().get("food_use_seconds", 0.5))
	elif GameData.medicines.has(id):
		var med: Dictionary = GameData.medicines[id]
		if bool(med.get("cooldown", false)) and _med_cd_left > 0.0:
			_refused[slot] = float(_eat_rules().get("refused_flash_s", 0.4))
			print("퀵슬롯 %s: 약 대기시간 %.1f초 남음" % [slot, _med_cd_left])
			return false
		seconds = float(med.get("use_seconds", 0.5))
	else:
		return false
	_using = {"slot": slot, "id": id, "left": seconds}
	return true


## 다 먹었다·다 마셨다: 숫자 −1, 효과 넣기
func _finish_use() -> void:
	var slot := str(_using.get("slot", ""))
	var id := str(_using.get("id", ""))
	_using = {}
	var e := entry(slot)
	if str(e.get("id", "")) != id or int(e.get("count", 0)) <= 0:
		return
	e["count"] = int(e["count"]) - 1
	if GameData.foods.has(id):
		_eat(GameData.foods[id])
	else:
		_drink(GameData.medicines[id])


func _eat(food: Dictionary) -> void:
	var r := _eat_rules()
	var before := GameState.hunger
	var full := float(food.get("fullness", 0))
	GameState.hunger = minf(100.0, before + full)  # 넘치는 공복률은 버린다
	var hp := full * float(r.get("hp_from_fullness", 0.25))
	var why := ""
	if before >= float(r.get("no_hp_if_fullness_at_least", 70)):
		hp = 0.0
		why = " (배가 불러 HP 없음)"
	elif _player and _player.health and _player.health.in_combat(float(r.get("combat_window_s", 5))):
		hp *= float(r.get("combat_hp_mult", 0.5))
		why = " (싸우는 중이라 절반)"
	_add_hp(hp)
	print("%s 먹음: 공복률 %.0f → %.0f, HP +%.1f%s" % [food.get("id", ""), before, GameState.hunger, hp, why])


func _drink(med: Dictionary) -> void:
	var total := GameState.energy_max * float(med.get("heal_pct", 0)) / 100.0
	var over := float(med.get("over_seconds", 0))
	if over > 0.0:
		_heals.append({"per_s": total / over, "left": over})
	else:
		_add_hp(total)
	if bool(med.get("cooldown", false)):
		_med_cd_left = float(GameData.medicines_all_cooldown())
	var bottle: Dictionary = GameData.medicines_bottle_return()
	if str(med.get("id", "")) in bottle.get("applies_to", []):
		GameState.bag_add(str(bottle.get("on_drink", "empty_bottle")))  # 빈 병이 남는다
	print("%s 씀: HP %.0f%% (%.0f)를 %.1f초 동안" % [med.get("id", ""), float(med.get("heal_pct", 0)), total, over])


func _add_hp(hp: float) -> void:
	if hp <= 0.0:
		return
	GameState.energy = minf(GameState.energy_max, GameState.energy + hp)
	if _player and _player.health:
		_player.health.hp_changed.emit(GameState.energy, GameState.energy_max)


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
	var dt := TimeFx.real_delta(delta)  # 실제 시간으로 준다 (패링 슬로우와 상관없이)
	for slot in _refused.keys():
		_refused[slot] = float(_refused[slot]) - dt
		if _refused[slot] <= 0.0:
			_refused.erase(slot)
	# 나눠 차는 회복 (약초 8초, 붕대 5초, 포션 1초). 이미 먹은 것이라 숨어 있어도 이어서 찬다
	for h: Dictionary in _heals:
		var step := minf(dt, float(h["left"]))
		h["left"] = float(h["left"]) - step
		_add_hp(float(h["per_s"]) * step)
	_heals = _heals.filter(func(h: Dictionary) -> bool: return float(h["left"]) > 0.0)
	if _paused():
		return  # 숨어 있는 동안 켜 둔 것의 시간도, 약 대기시간도 멈춘다
	_med_cd_left = maxf(0.0, _med_cd_left - dt)
	if is_using():
		_using["left"] = float(_using["left"]) - dt
		if _using["left"] <= 0.0:
			_finish_use()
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
