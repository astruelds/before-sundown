extends Node
## GameState — 지금 이 게임의 "기억". 저장할 때 이 값들을 그대로 적는다.
## 시작값은 data/player.json에서 읽는다 (GameData가 먼저 등록돼 있어야 한다).

## 몸에 걸친 장비가 바뀌었다 (가방에서 갈아 들기, 다시 시작하며 되돌리기). 무기를 읽어 둔 곳(PlayerAttack)이 다시 읽는다
signal equipment_changed
signal leveled_up(new_level: int)

## 데모판 마지막 장. 0 = 제한 없음(본편). 데모 내보내기(feature tag "demo")에서만 켠다.
const DEMO_LAST_CHAPTER := 2

# ---------------------------------------------------------------- 주인공
var player_name: String = "테오"   # 플레이어가 정한다. 대사에는 {name}으로 쓴다

# HP: 화면에는 "HP", 데이터 이름은 energy (CLAUDE.md 4절)
var energy: float = 100.0
var energy_max: float = 100.0
var hunger: float = 100.0          # 공복률(배부름) 0~100 = 빵 막대의 진한 부분
var vigor: float = 100.0           # 지금 쓸 수 있는 기운 (HP 아래 노란 막대, 최대 100, 공복률과 따로)

# 돈은 동화 하나로만 센다 (은화 1 = 동화 10). 화면에 보일 때만 "2은화 5동화"로 나눈다.
var money_copper: int = 0

# ---------------------------------------------------------------- 장비
# 칸 이름은 player.json "slots"와 같다. 빈 칸은 {}.
# 들어 있으면 {"id": "club_wood", "quality": "normal", "appraised": true}
var equipment: Dictionary = {
	"hand_weapon": {},
	"back_weapon": {},
	"shield": {},
	"armor": {},
	"accessory": {},
	"light": {},       # 빛 칸 (허리): {"id": "torch", "burn_left_s": 남은 초}
}
var quick_items: Dictionary = {}   # 소모품 퀵슬롯 1~4: 칸 → {"id", "count", "left_s", "on"} (가방·아이템 바 단계에서 채운다)
var bag: Array = []                # 가방 칸 목록 [{"id", "count"}]. 한 원소 = 한 칸 (겹치기 한도 GameData.stack_max)
var bag_id: String = "bag_old"     # 지금 쓰는 가방 (player.json bags: 칸 수·그림)

var readables: Array = []          # 주운 읽을거리 id (주운 차례대로). 칸을 차지하지 않고, 버리거나 팔 수 없다

# ---------------------------------------------------------------- 성장
var level: int = 1
var xp: int = 0
var unopened_sp_boxes: int = 0
var own_stats: Dictionary = {}     # 능력치 이름 → 나눈 포인트(P). 효과는 GameData.stat_bonus (소프트캡)

# ---------------------------------------------------------------- 이야기와 하루
var skills_known: Array = []       # 배운 기술 id (player.json skills.list)
var skill_slots: Dictionary = {}   # 기술 칸 "1"~"3"(Q·E·R) → 기술 id
var chapter: int = 1               # 장 진행은 여기 한 곳에서만
var difficulty: String = "normal"  # easy / normal / hard (시작할 때 고름, 적에게만 적용)
var day: int = 1
var is_night: bool = false
var veil_stage: int = 0            # 장막 단계
var rescued_count: int = 0
var today_log: Array = []          # 오늘 한 일 (브람에게 이야기 나눌 때 씀)
var current_companion: String = "" # 지금 데려가는 동료
var joined_companions: Array = []
var quests: Dictionary = {}        # 퀘스트 id → 상태
var quest_log: Dictionary = {}     # 퀘스트 목록(L): id → {"goals": 지나온 목표들, "done", "closed", "stars", "xp", "silver"} (QuestBook)
var followed_quest: String = ""    # 목록에서 "따라가기"로 고른 퀘스트. 비면 이야기 퀘스트
var flags: Dictionary = {}         # 이야기 표시 (예: "met_bram": true)
var prayed_shelters: Array = []
var opened_caches: Array = []      # 연 버려진 짐 (cache_id, 다시 못 연다)
var repaired_forges: Array = []

var demo_last_chapter: int = 0     # 0이면 제한 없음


## 새 게임 준비. 편집기에서 장면 하나만 실행하면 장면이 _enter_tree에서 장과 퀘스트를 적으므로, 그보다 먼저 끝나야 지워지지 않는다
func _enter_tree() -> void:
	if OS.has_feature("demo"):
		demo_last_chapter = DEMO_LAST_CHAPTER
	new_game()


## 새 게임 시작값. 숫자는 data/player.json, data/companions.json에서 읽는다.
func new_game() -> void:
	var p: Dictionary = GameData.player
	energy_max = float(p.get("energy_start", 100))
	energy = energy_max
	hunger = float(p.get("hunger", {}).get("start", 100))
	vigor = float(p.get("vitals_2026_12_08", {}).get("stamina", {}).get("separate_bar", {}).get("max", 100))
	money_copper = 0
	level = int(p.get("experience", {}).get("level", {}).get("start", 1))
	xp = 0

	own_stats.clear()
	for stat_name: String in p.get("experience", {}).get("stats", {}):
		own_stats[stat_name] = 0

	for slot: String in equipment:
		equipment[slot] = {}
	# 시제품 시작 장비: 브람이 쥐여 주는 몽둥이 + 가죽옷 (CLAUDE.md 10절, armors.json armor_leather "프롤로그에서 브람이 준다")
	equipment["hand_weapon"] = {"id": "club_wood", "quality": "normal", "appraised": true}
	equipment["armor"] = {"id": "armor_leather", "quality": "normal", "appraised": true}
	# 시험용 (1-12c): 빛 칸에 횃불 하나. 이야기에서 언제 얻는지는 1장을 만들 때 정한다
	equipment["light"] = {"id": "torch"}
	# 시험용 (1-12c): 퀵슬롯 4번에 밤눈 포션 2병. 4 키로 켜고 끔
	# 시험용 퀵슬롯 (기본 배치 1 빵 · 2 약 · 3 성수, 4 = 밤눈 포션, quickslots.items.default_layout)
	quick_items = {"1": {"id": "food_bread", "count": 3, "auto": true},
		"2": {"id": "potion_1", "count": 2, "auto": true},
		"3": {"id": "holy_water", "count": 2, "left_s": 0.0, "on": false},
		"4": {"id": "night_eye_potion", "count": 2, "left_s": 0.0, "on": false},
		"5": {"id": "throw_stone", "count": 3}}  # 5번 = 던질 것 (시험용 돌 3개)
	# 시험용 (2026-12-16 빛과 기름): 가방에 횃불 2자루, 등잔 기름 2병
	bag_id = str(p.get("bag", {}).get("start", "bag_old"))
	bag = [{"id": "torch", "count": 2}, {"id": "lamp_oil", "count": 2}]

	skills_known.clear()
	skill_slots.clear()
	chapter = 1
	day = 1
	is_night = false
	current_companion = ""
	joined_companions.clear()
	quests.clear()
	quest_log.clear()
	followed_quest = ""
	flags.clear()
	readables.clear()
	today_log.clear()
	prayed_shelters.clear()
	opened_caches.clear()
	repaired_forges.clear()


## 햇빛이 들지 않는 땅 밑 (9장 수로): 낮이라도 밤처럼 망자가 다시 일어나고, 신성 옵션이 밤만큼 든다. 맵이 켜고 끈다
var sunless: bool = false


## 지금 밤 규칙(다시 일어나기·신성 옵션)인가
func night_rules_on() -> bool:
	return is_night or sunless


## 기술을 배운다. 빈 기술 칸이 있으면 저절로 들어간다. 이미 아는 기술이면 false
func learn_skill(id: String) -> bool:
	if id in skills_known:
		return false
	skills_known.append(id)
	for slot: String in ["1", "2", "3"]:
		if not skill_slots.has(slot):
			skill_slots[slot] = id
			break
	return true


# ---------------------------------------------------------------- 돈

func add_money(copper: int) -> void:
	money_copper = max(0, money_copper + copper)

func get_silver() -> int:
	@warning_ignore("integer_division")  # 나머지는 버리는 나눗셈이 맞다
	return money_copper / _copper_per_silver()

func get_copper_rest() -> int:
	return money_copper % _copper_per_silver()

func _copper_per_silver() -> int:
	return int(GameData.currency.get("copper_per_silver", 10))


## 경험치를 얻는다. 게이지가 차면 레벨이 오르고 SP 선물상자가 하나 생긴다. 오른 레벨 수를 돌려준다
## 부마다 레벨 상한(progression.json part_level_cap)에 닿으면 게이지가 가득 찬 채 멈추고 넘친 경험치는 버린다
func add_xp(n: int) -> int:
	var ups := 0
	xp += maxi(0, n)
	while xp >= xp_to_next():
		if level >= level_cap():
			xp = xp_to_next()
			break
		xp -= xp_to_next()
		level += 1
		unopened_sp_boxes += 1
		ups += 1
	if ups > 0:
		leveled_up.emit(level)
		UiSfx.play("level_up")
	return ups


## 지금 장이 든 부의 레벨 상한 (1부 8 · 2부 13 · 3부 18 · 4부 26 · 5부 30)
func level_cap() -> int:
	var parts: Dictionary = GameData.progression.get("parts", {})
	for part: String in parts:
		if chapter >= int(parts[part][0]) and chapter <= int(parts[part][1]):
			return int(GameData.progression.get("part_level_cap", {}).get("caps", {}).get(part, 30))
	return 30


## 다음 레벨까지 필요한 경험치. 식은 data/player.json experience.level.xp_to_next ("50 + 15 * (level - 1)")
func xp_to_next() -> int:
	var formula := str(GameData.player.get("experience", {}).get("level", {}).get("xp_to_next", "50"))
	var e := Expression.new()  # 글자로 적힌 식을 계산해 주는 Godot 도구
	if e.parse(formula, ["level"]) != OK:
		return 50
	return int(e.execute([level]))


# ---------------------------------------------------------------- 가방 (칸: player.json bag.slot_system)

## 읽을거리를 얻는다. 이미 있으면 그대로 (false)
func add_readable(id: String) -> bool:
	if id in readables:
		return false
	readables.append(id)
	return true


func bag_count(id: String) -> int:
	var n := 0
	for e: Dictionary in bag:
		if e.get("id", "") == id:
			n += int(e.get("count", 0))
	return n


## 지금 가방의 정보 (player.json bags)
func bag_info() -> Dictionary:
	for b: Dictionary in GameData.player.get("bags", []):
		if b.get("id", "") == bag_id:
			return b
	return {}


func bag_slots() -> int:
	return int(bag_info().get("slots", 18))


## 빈 칸 수 (넘쳤으면 0)
func bag_free() -> int:
	return maxi(0, bag_slots() - bag.size())


## 다 찼는가 → 걸음 80%, 달리기 안 됨, 새 칸이 필요한 것은 못 주움 (when_full)
func bag_full() -> bool:
	return bag_free() == 0


## 이 물건을 몇 개나 더 주울 수 있나 (겹칠 자리 + 빈 칸)
func bag_room(id: String) -> int:
	var top := GameData.stack_max(id)
	var room := bag_free() * top
	for e: Dictionary in bag:
		if e.get("id", "") == id:
			room += maxi(0, top - int(e.get("count", 0)))
	return room


## 넣는다: 있는 칸에 한도까지 겹치고, 남으면 새 칸으로.
## 여기서는 막지 않는다 (보상이 사라지지 않게, 넘치면 19/18). 땅에서 줍는 쪽이 bag_room을 먼저 본다
func bag_add(id: String, n: int = 1) -> void:
	var top := GameData.stack_max(id)
	for e: Dictionary in bag:
		if n > 0 and e.get("id", "") == id:
			var put := clampi(top - int(e.get("count", 0)), 0, n)
			e["count"] = int(e.get("count", 0)) + put
			n -= put
	while n > 0:
		bag.append({"id": id, "count": mini(n, top)})
		n -= top
	QuestBook.recount()  # 물건을 모으는 부 퀘스트


## n개를 꺼낸다 (뒤 칸부터). 모자라면 꺼내지 않고 false
func bag_take(id: String, n: int = 1) -> bool:
	if bag_count(id) < n:
		return false
	for i in range(bag.size() - 1, -1, -1):
		var e: Dictionary = bag[i]
		if n > 0 and e.get("id", "") == id:
			var take := mini(n, int(e.get("count", 0)))
			e["count"] = int(e["count"]) - take
			n -= take
	bag = bag.filter(func(e: Dictionary) -> bool: return int(e.get("count", 0)) > 0)
	return true


## 가방 한 칸을 통째로 버린다 (사라진다)
func bag_discard(entry: Dictionary) -> void:
	var at := bag.find(entry)
	if at >= 0:
		bag.remove_at(at)


# ---------------------------------------------------------------- 가방에서 장비 갈아 들기

## 가방의 장비 하나(bag 안의 칸)를 몸에 걸친다. 못 걸치면 false
## 테오는 하나만 든다: 무기든 방패든 손에 하나, 등에 하나 (game_data.md "테오는 하나만 든다", 11절)
## - 손에 들기: 들고 있던 것은 등이 비었으면 등으로, 아니면 가방으로
## - to_back = 등에 메기: 등에 있던 것은 가방으로
func equip_from_bag(entry: Dictionary, to_back: bool = false) -> bool:
	var slot := GameData.gear_slot_of(str(entry.get("id", "")))
	var at := bag.find(entry)
	if slot == "" or at < 0 or gear_too_heavy(str(entry["id"])):
		return false
	bag.remove_at(at)
	var worn := entry.duplicate(true)
	worn.erase("count")
	worn.erase("gear_key")  # 7~9에 등록해 둔 것이면 그 칸은 빈다
	if slot == "armor":
		_to_bag(equipment["armor"])
		equipment["armor"] = worn
	elif to_back:
		_to_bag(equipment["back_weapon"])
		equipment["back_weapon"] = worn
	else:
		var old := hand_gear()
		if equipment["back_weapon"].is_empty():
			equipment["back_weapon"] = old
		else:
			_to_bag(old)
		_set_hand(worn)
	equipment_changed.emit()
	return true


## 등에 멘 것을 가방으로
func back_to_bag() -> void:
	_to_bag(equipment["back_weapon"])
	equipment["back_weapon"] = {}
	equipment_changed.emit()


## 손에 든 것 ↔ 등에 멘 것 (PlayerSwap)
func swap_hand_and_back() -> void:
	var hand := hand_gear()
	_set_hand(equipment["back_weapon"])
	equipment["back_weapon"] = hand
	equipment_changed.emit()


# 장비 퀵슬롯 7~9: 가방 칸에 "gear_key" 이름표를 붙이는 방식이라 물건은 가방에 그대로 있다.
# 되돌리기(다시 시작)와 저장에도 가방과 함께 저절로 따라간다.

## 이 숫자 칸("7"~"9")에 등록한 가방 물건. 없으면 {}
func gear_at_key(key: String) -> Dictionary:
	for e: Dictionary in bag:
		if str(e.get("gear_key", "")) == key:
			return e
	return {}


## 가방의 무기·방패를 숫자 칸에 등록한다. 이미 그 칸에 등록돼 있으면 등록을 푼다. 한 칸에 하나만
func toggle_gear_key(entry: Dictionary, key: String) -> void:
	var slot := GameData.gear_slot_of(str(entry.get("id", "")))
	if not slot in ["hand_weapon", "shield"] or gear_too_heavy(str(entry["id"])):
		return
	if str(entry.get("gear_key", "")) == key:
		entry.erase("gear_key")
		return
	gear_at_key(key).erase("gear_key")
	entry["gear_key"] = key


## 손에 든 것 ↔ 숫자 칸의 것. 손에 있던 것이 그 가방 자리와 그 숫자를 물려받는다
func swap_with_key(key: String) -> void:
	var entry := gear_at_key(key)
	if entry.is_empty():
		return
	var at := bag.find(entry)
	var old := hand_gear()
	bag.remove_at(at)
	if not old.is_empty():
		_to_bag(old)
		var back: Dictionary = bag.pop_back()
		back["gear_key"] = key
		bag.insert(at, back)
	entry.erase("count")
	entry.erase("gear_key")
	_set_hand(entry)
	equipment_changed.emit()


## 지금 손에 든 것 (무기 또는 방패). 빈손이면 {}
func hand_gear() -> Dictionary:
	return equipment["shield"] if equipment["hand_weapon"].is_empty() else equipment["hand_weapon"]


func _set_hand(e: Dictionary) -> void:
	equipment["hand_weapon"] = {}
	equipment["shield"] = {}
	if not e.is_empty():
		equipment[GameData.gear_slot_of(str(e["id"]))] = e


func _to_bag(e: Dictionary) -> void:
	if e.is_empty():
		return
	var back := e.duplicate(true)  # 내구도·품질을 그대로 가지고 돌아간다
	back["count"] = 1
	bag.append(back)


## 아직 무거워 못 드는가: 긴 무기·큰 방패는 9장부터 (weapons.json types.{종류}.from_chapter)
func gear_too_heavy(id: String) -> bool:
	return chapter < int(GameData.weapon_type_of(id).get("from_chapter", 1))


# ---------------------------------------------------------------- 퀵슬롯 1~4에 넣고 빼기

## 가방의 물건을 퀵슬롯 칸에 넣는다 (한 칸 한도까지, 나머지는 가방에). 그 칸에 있던 것은 가방으로. 못 넣으면 false
## 같은 물건이 이미 다른 칸에 있으면 그 칸에서 옮겨 와 합친다
func quick_put(id: String, slot: String) -> bool:
	if not GameData.is_quick_item(id) or bag_count(id) <= 0:
		return false
	var auto := bool(quick_items.get(slot, {}).get("auto", false))  # 자동 사용(A)은 칸에 남는다
	if str(quick_items.get(slot, {}).get("id", "")) != id:
		quick_take_out(slot)
	for other: String in ["1", "2", "3", "4"]:
		if other != slot and str(quick_items.get(other, {}).get("id", "")) == id:
			quick_take_out(other)
	var have := int(quick_items.get(slot, {}).get("count", 0))
	var n := mini(GameData.stack_max(id) - have, bag_count(id))
	if n <= 0:
		return false
	var left := float(quick_items.get(slot, {}).get("left_s", 0.0))
	var on := bool(quick_items.get(slot, {}).get("on", false))
	for e: Dictionary in bag:
		if e.get("id", "") == id:
			left = maxf(left, float(e.get("left_s", 0.0)))  # 쓰던 병의 남은 시간을 가져온다
			e.erase("left_s")
	bag_take(id, n)
	quick_items[slot] = {"id": id, "count": have + n, "left_s": left, "on": on, "auto": auto}
	return true


## 퀵슬롯 칸을 비우고 든 것을 가방으로 (켜 둔 것은 끄고, 쓰던 것의 남은 시간은 그대로)
func quick_take_out(slot: String) -> void:
	var e: Dictionary = quick_items.get(slot, {})
	quick_items.erase(slot)
	if int(e.get("count", 0)) <= 0:
		return
	bag_add(str(e["id"]), int(e["count"]))
	if float(e.get("left_s", 0.0)) > 0.0:
		for b: Dictionary in bag:
			if b.get("id", "") == e["id"]:
				b["left_s"] = e["left_s"]
				break


## 테오 왼팔의 모습 (docs/script_review.md 1·4·5장): "" = 아직 안 물림,
## "blood" = 피 묻은 붕대 (1장에서 물린 뒤 ~ 4장 밤), "clean" = 깨끗한 붕대 (4장 아침 우물가부터 계속)
func arm_state() -> String:
	if chapter >= 5 or flags.get("ch4_arm_clean", false):
		return "clean"
	return "blood" if chapter >= 2 or flags.get("ch1_arm_bitten", false) else ""
