extends Node
## GameData — data/*.json을 읽어 두고, id로 찾아 주는 곳.
## 어디서든 GameData.get_weapon("club_wood") 처럼 부른다.
## 수치는 JSON이 기준이다 (코드에 숫자를 적지 않는다).

const DATA_DIR := "res://data/"

# id → 정보(Dictionary). 예: weapons["club_wood"]["damage"] == 6
var weapons: Dictionary = {}
var shields: Dictionary = {}
var armors: Dictionary = {}
var armors_all: Dictionary = {}   # data/armors.json 전체 (durability_rules, defense_cap …)
var accessories: Dictionary = {}
var foods: Dictionary = {}
var medicines: Dictionary = {}
var materials: Dictionary = {}
var throwables: Dictionary = {}
var consumables: Dictionary = {}  # 퀵슬롯에서 켜고 끄는 지속형 (성수·성유·밤눈 포션)
var undead: Dictionary = {}  # 종류(kind) → 정보. 예: undead["veil_farmer"]

# 목록이 아닌 규칙 묶음은 파일 통째로 둔다.
var player: Dictionary = {}       # data/player.json (시작값, 키, 시간 …)
var dialogue: Dictionary = {}     # data/dialogue.json (이야기 글자, 대사마다 ko·en)
var currency: Dictionary = {}     # data/currency.json (은화·동화)
var shops: Dictionary = {}        # data/shops.json (상점 종류·위치·팔기 규칙)
var junk: Dictionary = {}         # 잡동사니 (loot.json junk_items, 팔기 전용) id → 정보
var loot: Dictionary = {}         # data/loot.json (무덤·망자에게서 얻는 것)
var undead_all: Dictionary = {}   # data/undead.json 전체 (bosses, rules, stat_system …)
var weapons_all: Dictionary = {}  # data/weapons.json 전체 (combo, hit_feel …)
var shields_all: Dictionary = {}  # data/shields.json 전체 (block_rules …)
var medicines_all: Dictionary = {} # data/medicines.json 전체 (shared_cooldown_seconds, bottle_return …)
var progression: Dictionary = {}  # data/progression.json (장별 적 배율, 난이도 …)
var readables: Dictionary = {}   # 읽을거리 (data/readables.json, 편지·명령서·일지) id → 정보
var hunting: Dictionary = {}     # data/hunting.json 전체 (camp_cooking 모닥불 요리 …)
var quests_all: Dictionary = {}  # data/quests.json 전체 (mission_rating 별 평가 …)
var puzzles_all: Dictionary = {}  # data/puzzles.json 전체 (밀고 당기기 퍼즐)
var sfx_cues: Dictionary = {}     # data/sfx_cues.json 전체 (효과음 묶음: 순서와 간격)
var bgm: Dictionary = {}          # data/bgm.json 전체 (장면별 배경음)
var fx: Dictionary = {}           # data/fx.json 전체 (입자 효과: 흙먼지·불꽃·재 …)
var world_map: Dictionary = {}    # data/world_map.json (대륙 지도, 배·마차 이동 장면)
var terrain: Dictionary = {}     # data/terrain.json (밀밭·옥수수밭 같은 밭 구간, 2026-12-18)


## 자료를 읽는다. 편집기에서 장면 하나만 실행할 때도 그 장면보다 먼저 끝나도록 _enter_tree에서 한다
func _enter_tree() -> void:
	weapons_all = _load_json("weapons.json")
	weapons = _index_by_id(weapons_all)
	shields_all = _load_json("shields.json")
	shields = _index_by_id(shields_all)
	armors_all = _load_json("armors.json")
	armors = _index_by_id(armors_all)
	accessories = _index_by_id(_load_json("accessories.json"))
	foods = _index_by_id(_load_json("foods.json"))
	medicines_all = _load_json("medicines.json")
	medicines = _index_by_id(medicines_all)
	materials = _index_by_id(_load_json("materials.json"))
	throwables = _index_by_id(_load_json("throwables.json"))
	consumables = _index_by_id(_load_json("consumables.json"))
	player = _load_json("player.json")
	currency = _load_json("currency.json")
	loot = _load_json("loot.json")
	junk = _index_by_id(loot.get("junk_items", {}))
	shops = _load_json("shops.json")
	progression = _load_json("progression.json")
	terrain = _load_json("terrain.json")
	world_map = _load_json("world_map.json")
	readables = _index_by_id(_load_json("readables.json"))
	hunting = _load_json("hunting.json")
	quests_all = _load_json("quests.json")
	puzzles_all = _load_json("puzzles.json")
	sfx_cues = _load_json("sfx_cues.json")
	bgm = _load_json("bgm.json")
	fx = _load_json("fx.json")

	# undead.json은 맨 위에 망자 종류가 바로 있고, 그 사이에 규칙 묶음(bosses 등)이 섞여 있다.
	# "tier"(계층)가 있는 것만 망자 종류로 모은다.
	dialogue = _load_json("dialogue.json")
	undead_all = _load_json("undead.json")
	for kind: String in undead_all:
		var entry: Variant = undead_all[kind]
		if entry is Dictionary and entry.has("tier"):
			undead[kind] = entry


# ---------------------------------------------------------------- 찾기 함수

## 퍼즐 하나 (puzzles.json items)
func get_puzzle(id: String) -> Dictionary:
	for p: Dictionary in puzzles_all.get("items", []):
		if p.get("id", "") == id:
			return p
	return {}


## 든 무기 종류에 맞춰 하나만 나오는 자리 (loot.json caches.{자리}.match_hand): 종류 = sword·axe·blunt·shield·starter
func matched_gear(cache: String, hand_id: String) -> String:
	var table: Dictionary = loot.get("caches", {}).get(cache, {}).get("match_hand", {})
	return str(table.get(weapon_type_id(hand_id).get_slice("_", 0), table.get("starter", "")))


func puzzle_rules() -> Dictionary:
	return puzzles_all.get("rules", {})


## 포션들이 함께 쓰는 대기시간 (medicines.json shared_cooldown_seconds, 8초)
func medicines_all_cooldown() -> float:
	return float(medicines_all.get("shared_cooldown_seconds", 8))


## 마시면 남는 빈 병 규칙 (medicines.json bottle_return)
func medicines_bottle_return() -> Dictionary:
	return medicines_all.get("bottle_return", {})

func get_weapon(id: String) -> Dictionary:
	return _find(weapons, id, "무기")

func get_shield(id: String) -> Dictionary:
	return _find(shields, id, "방패")

func get_armor(id: String) -> Dictionary:
	return _find(armors, id, "갑옷")

func get_accessory(id: String) -> Dictionary:
	return _find(accessories, id, "장신구")

func get_food(id: String) -> Dictionary:
	return _find(foods, id, "음식")

func get_medicine(id: String) -> Dictionary:
	return _find(medicines, id, "약")

func get_material(id: String) -> Dictionary:
	return _find(materials, id, "재료")

func get_throwable(id: String) -> Dictionary:
	return _find(throwables, id, "던질 것")

func get_consumable(id: String) -> Dictionary:
	return _find(consumables, id, "지속형 소모품")


## 신성 옵션 (weapons.json holy_rule, 2026-12-15): 신성력 → 망자·망령 상대 공격·방어 +%.
## 표(holy_pct_table)에 있으면 그 값, 없으면 신성력 × holy_pct_per_power(25%). 밤·낮 비율은 쓰는 쪽에서 곱한다
func holy_pct(power: float) -> float:
	if power <= 0.0:
		return 0.0
	var hr: Dictionary = weapons_all.get("holy_rule", {})
	var table: Dictionary = hr.get("holy_pct_table", {})
	if table.has(str(power)):
		return float(table[str(power)])
	return power * float(hr.get("holy_pct_per_power", 0.25))


## 지금 신성 옵션에 곱할 비율: 밤 night_ratio(1.0), 낮 day_ratio(0.3)
func holy_time_ratio() -> float:
	var hr: Dictionary = weapons_all.get("holy_rule", {})
	return float(hr.get("night_ratio", 1.0)) if GameState.night_rules_on() else float(hr.get("day_ratio", 0.3))


func get_readable(id: String) -> Dictionary:
	return _find(readables, id, "읽을거리")


## 퀘스트 하나 (quests.json items). 없으면 빈 Dictionary
func get_quest(id: String) -> Dictionary:
	for q: Dictionary in quests_all.get("items", []):
		if q.get("id", "") == id:
			return q
	for q: Dictionary in quests_all.get("sub_quests", []):
		if q.get("id", "") == id:
			return q
	var siege: Dictionary = quests_all.get("siege_buddlemok", {})  # 6장 수성전은 따로 적혀 있다
	return siege if siege.get("id", "") == id else {}


## 지금 언어로 된 글자: 데이터의 name_ko·name_en, title_ko·title_en 같은 짝에서 고른다 (영어가 없으면 한국어)
func localized(entry: Dictionary, field: String) -> String:
	var en := str(entry.get(field + "_en", ""))
	if TranslationServer.get_locale().begins_with("en") and en != "":
		return en
	return str(entry.get(field + "_ko", ""))


## 지도에 새기는 땅 이름 (world_map.json places)
func map_name(place: Dictionary) -> String:
	return str(place.get("en" if TranslationServer.get_locale().begins_with("en") else "ko", ""))


## 가방에 든 물건의 이름 (음식·약·소모품·재료·던질 것을 차례로 찾는다)
func item_name(id: String) -> String:
	for table: Dictionary in [foods, medicines, consumables, materials, throwables, weapons, shields, armors, accessories, junk]:
		if table.has(id):
			return localized(table[id], "name")
	return id


## 이 물건을 걸치는 장비 칸 (GameState.equipment의 이름). 장비가 아니면 ""
func gear_slot_of(id: String) -> String:
	if weapons.has(id):
		return "hand_weapon"
	if shields.has(id):
		return "shield"
	return "armor" if armors.has(id) else ""


## 손에 드는 것의 종류 (weapons.json types). 방패는 크기에 따라 shield_mid·shield_long
func weapon_type_id(id: String) -> String:
	if shields.has(id):
		return "shield_" + str(shields[id].get("size", "mid"))
	return str(weapons[id].get("type", "")) if weapons.has(id) else ""


func weapon_type_of(id: String) -> Dictionary:
	return weapons_all.get("types", {}).get(weapon_type_id(id), {})


## 손에 든 것으로 칠 때의 무기 정보. 방패는 모서리로 치는 힘을 무기 모양으로 바꿔 준다 (shields.json bash)
func hand_gear(id: String) -> Dictionary:
	if not shields.has(id):
		return get_weapon(id)
	var s: Dictionary = shields[id]
	var t := weapon_type_of(id)
	return {"id": id, "type": weapon_type_id(id), "cooldown": t.get("cooldown", 0.7), "range_m": t.get("range_m", 1.3),
		"damage": shields_all.get("bash", {}).get("base_damage_by_tier", {}).get(str(int(s.get("tier", 0))), 6),
		"holy_power": s.get("holy_power", 0.0)}


## 가방 한 칸에 몇 개까지 겹치나 (player.json bag.slot_system: group_of로 무리를 찾아 stack_max)
func stack_max(id: String) -> int:
	var rule: Dictionary = player.get("bag", {}).get("slot_system", {})
	var group := str(rule.get("group_of", {}).get(id, ""))
	if group == "":
		if gear_slot_of(id) != "" or accessories.has(id):
			group = "equipment"
		elif foods.has(id):
			group = "food"
		elif medicines.has(id) or consumables.has(id):
			group = "herb"
		elif throwables.has(id):
			return int(throwables[id].get("stack", 10))
		elif junk.has(id):
			group = "junk"
		else:
			group = "material"
	return maxi(1, int(rule.get("stack_max", {}).get(group, 20)))


## 바르거나 마시는 약 한 가지. 약초 재료 가운데 바로 쓰는 것(해독 허브)도 약으로 친다. 없으면 {}
func medicine_of(id: String) -> Dictionary:
	if medicines.has(id):
		return medicines[id]
	var m: Dictionary = materials.get(id, {}) if materials is Dictionary else {}
	return m if bool(m.get("effect", {}).get("cure_poison", false)) else {}


## 소모품 퀵슬롯 1~4에 넣을 수 있는가: 음식·약·켜고 끄는 것(성수·성유·밤눈 포션) (player.json quickslots.items.accepts)
func is_quick_item(id: String) -> bool:
	if foods.has(id) or not medicine_of(id).is_empty():
		return true
	for c: Dictionary in consumables.values():
		if str(c.get("uses_item", c.get("id", ""))) == id:
			return true
	return false


func get_undead(kind: String) -> Dictionary:
	return _find(undead, kind, "망자")

## 장 정보 (권장 레벨, 적 체력·공격 배율 …). 없으면 빈 Dictionary.
## 능력치 포인트가 주는 효과 (소프트캡, player.json experience.stats.{이름}.bands).
## 예: 파괴력 60P → 50P × 1% + 10P × 0.5% = 0.55 (+55%). 방어력 60P → 50 × 0.2% + 10 × 0.1% = 0.11 (+11%p)
func stat_bonus(stat_name: String, points: int) -> float:
	var bands: Array = player.get("experience", {}).get("stats", {}).get(stat_name, {}).get("bands", [])
	var total := 0.0
	var from := 0
	for band: Dictionary in bands:
		var to: int = points if band.get("to") == null else mini(points, int(band["to"]))
		if to > from:
			total += float(to - from) * float(band.get("per_point", 0.0))
			from = to
		if from >= points:
			break
	return total


func get_chapter(n: int) -> Dictionary:
	for c: Dictionary in progression.get("chapters", []):
		if int(c.get("chapter", 0)) == n:
			return c
	return {}

## 난이도 수치 (enemy_damage, enemy_hp …). 이름: easy / normal / hard
func get_difficulty(level_name: String) -> Dictionary:
	return progression.get("difficulty", {}).get("levels", {}).get(level_name, {})


# ---------------------------------------------------------------- 안쪽 도우미

## JSON 파일 하나를 읽어 Dictionary로 돌려준다. 실패하면 빈 Dictionary + 오류 표시.
func _load_json(file_name: String) -> Dictionary:
	var path := DATA_DIR + file_name
	if not FileAccess.file_exists(path):
		push_error("GameData: 파일이 없다 — " + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("GameData: JSON을 읽지 못했다 (쉼표·괄호 확인) — " + path)
	return {}


## {"items": [ {...}, {...} ]} 를 {id: {...}} 로 바꾼다.
func _index_by_id(data: Dictionary) -> Dictionary:
	var by_id: Dictionary = {}
	for item: Variant in data.get("items", []):
		if item is Dictionary and item.has("id"):
			by_id[item["id"]] = item
	return by_id


func _find(table: Dictionary, id: String, what_ko: String) -> Dictionary:
	if table.has(id):
		return table[id]
	push_warning("GameData: 없는 %s id — %s" % [what_ko, id])
	return {}
