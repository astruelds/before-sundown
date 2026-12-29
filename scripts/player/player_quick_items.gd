class_name PlayerQuickItems
extends Node
## 소모품 퀵슬롯 1~4 (2026-12-17 1단계, player.json quickslots.items, data/consumables.json).
## 상태: GameState.quick_items["1"~"4"] = {"id", "count", "left_s"(켜는 것), "on"(켜짐), "auto"(빵·약 자동 사용)}
## - 켜고 끄는 것(성수·성유·밤눈 포션, consumables.json): 숫자 키 또는 칸 클릭 = 켜기/끄기.
##   켜 있는 동안 실제 시간으로 seconds씩 줄고, 한 개를 다 쓰면 숫자 −1 후 다음 것이 이어서 탄다.
##   끄면 쓰던 것의 남은 시간은 남는다. 0개면 저절로 꺼진다.
## - 빵·약: 칸 클릭 = 자동 사용 켜기/끄기(칸 모서리 A). 숫자 키 = 바로 쓰기
## - 바로 쓰기 (2026-12-18 2단계, player.json vitals_2026_12_08.hp.eat, data/medicines.json):
##   음식: 공복률 100%면 못 먹음(말풍선, 칸 잠깐 흐리게). 공복률 += 배부름(넘치면 버림), HP += 배부름 × 0.25.
##         먹기 전 공복률 70% 이상이면 HP 없음, 싸우는 중(최근 5초)엔 HP 절반.
##   약·약초·붕대: HP 최대치의 heal_pct%를 over_seconds 동안 나눠 채움. 포션은 대기시간 8초를 함께 씀(칸에 원형 덮개).
##         포션을 마시면 빈 병이 가방에 남는다 (medicines.json bottle_return).
##   쓰는 동안(음식 0.5초, 약 use_seconds) 테오는 멈추고, 효과는 다 쓴 순간 들어간다.
## - 자동 사용 (2026-12-27, quickslots.items.auto_use): A를 켠 칸만. 약 = HP, 빵 = 공복률이 기준(기본 20%) 이하면 하나를 저절로 쓴다.
##   왼쪽 칸부터 보고, 한 번 쓰면 같은 종류는 3초 쉰다. 약은 이미 쓴 것이 마저 채울 HP까지 셈해서 넉넉하면 더 쓰지 않는다.
##   공격·구르기·막기·무기 바꾸기 중에는 끝날 때까지 기다린다 (쓰는 동안 멈추니까)
## - 숨어 있는 동안은 모두 멈춘다 (숫자 키·클릭 안 되고, 켜 둔 것의 시간도 흐르지 않음, quickslots.items.hiding_ko)

const SLOTS := ["1", "2", "3", "4"]

var _player: Player
var _med_cd_left: float = 0.0      # 포션들이 함께 쓰는 대기시간 남은 초 (medicines.json shared_cooldown_seconds)
var _using: Dictionary = {}        # 지금 먹는·마시는 중: {"slot", "id", "left"}
var _heals: Array = []             # 나눠 차는 회복: [{"per_s", "left"}]
var _auto_wait: Dictionary = {"food": 0.0, "medicine": 0.0}  # 자동 사용을 쉬는 남은 초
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
	var med: Dictionary = GameData.medicine_of(str(e.get("id", "")))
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
	elif not GameData.medicine_of(id).is_empty():
		var med := GameData.medicine_of(id)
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
		_drink(GameData.medicine_of(id))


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
	var fx: Dictionary = med.get("effect", {})
	if bool(fx.get("cure_poison", false)) and _player:
		_player.poison.cure(float(fx.get("poison_immune_s", 0)))  # 해독 포션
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
		Toast.say(get_tree(), tr("TOAST_AUTO_ON" if e["auto"] else "TOAST_AUTO_OFF").replace("{item}", GameData.item_name(str(e["id"]))))


# ---------------------------------------------------------------- 자동 사용

func _auto_rules() -> Dictionary:
	return GameData.player.get("quickslots", {}).get("items", {}).get("auto_use", {})


## 자동 사용 기준 (0.2 = 20%). 설정에서 고른 값이 있으면 그것을 (10~50%)
func auto_threshold(kind: String) -> float:
	var picked: float = Settings.auto_use_food if kind == "food" else Settings.auto_use_medicine
	if picked <= 0.0:
		return float(_auto_rules().get(kind, {}).get("threshold_default", 0.2))
	var lim: Dictionary = _auto_rules().get("threshold_setting", {})
	return clampf(picked, float(lim.get("min", 0.1)), float(lim.get("max", 0.5)))


## 지금 얼마나 찼나 (0~1). 약은 아직 나눠 차는 중인 몫까지 더한다 (허브 8초를 기다리지 않고 또 쓰지 않게)
func _gauge(kind: String) -> float:
	if kind == "food":
		return GameState.hunger / 100.0
	var coming := 0.0
	for h: Dictionary in _heals:
		coming += float(h["per_s"]) * float(h["left"])
	return (GameState.energy + coming) / GameState.energy_max


func _auto_use(dt: float) -> void:
	for kind: String in _auto_wait:
		_auto_wait[kind] = maxf(0.0, float(_auto_wait[kind]) - dt)
	var p := _player
	if is_using() or p.pose != "" or p.health.is_down() or p.health.is_pushed() or p.dodge.is_rolling() \
			or p.attack.is_attacking() or p.block.is_blocking() or p.parry.is_parrying() or p.swap.is_swapping():
		return
	for kind: String in ["medicine", "food"]:  # 목숨이 먼저
		if float(_auto_wait[kind]) > 0.0 or _gauge(kind) > auto_threshold(kind):
			continue
		for slot: String in SLOTS:
			if _auto_ready(slot, kind) and use_now(slot):
				_auto_wait[kind] = float(_auto_rules().get("repeat_block_seconds", 3))
				Toast.say(get_tree(), tr("TOAST_AUTO_USED").replace("{item}", GameData.item_name(str(entry(slot)["id"]))))
				return


## 이 칸을 지금 저절로 쓸 수 있나: A가 켜져 있고, 남아 있고, 그 종류이고, 약 대기시간이 아닐 때
func _auto_ready(slot: String, kind: String) -> bool:
	var e := entry(slot)
	var id := str(e.get("id", ""))
	if not bool(e.get("auto", false)) or int(e.get("count", 0)) <= 0:
		return false
	if kind == "food":
		return GameData.foods.has(id)
	var med: Dictionary = GameData.medicine_of(id)
	return float(med.get("heal_pct", 0)) > 0.0 and not (bool(med.get("cooldown", false)) and _med_cd_left > 0.0)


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
	_auto_use(dt)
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
