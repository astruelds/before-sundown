class_name SkillRules
extends RefCounted
## 기술 규칙 (data/player.json skills.list). 여기서는 읽고 셈하기만 한다. 쓰는 동작은 PlayerSkills.
## 배운 기술 = GameState.skills_known, 칸에 넣은 기술 = GameState.skill_slots ("1"~"3" → 기술 id)


static func info(id: String) -> Dictionary:
	for s: Dictionary in GameData.player.get("skills", {}).get("list", []):
		if s.get("id", "") == id:
			return s
	return {}


## 화면에 보이는 이름 = 테오가 지은 이름 (skill_calls.naming_ko)
static func title(id: String) -> String:
	return GameData.localized(info(id), "title")


## 지금 손에 든 것으로 쓸 수 있는가 (needs = 무기 계열 목록: axe·blunt·sword·shield)
static func fits_hand(id: String) -> bool:
	var needs: Variant = info(id).get("needs")
	if not needs is Array:
		return true
	var family := GameData.weapon_type_id(str(GameState.hand_gear().get("id", ""))).get_slice("_", 0)
	return family in (needs as Array)


## 손에 든 것이 안 맞을 때의 안내
static func wrong_gear_text(id: String) -> String:
	return TranslationServer.translate("SKILL_NEEDS_SHIELD" if info(id).get("needs") == ["shield"] else "SKILL_WRONG_WEAPON")


## 지금 단계의 값 (stages). 1단계는 배우면 바로, 2단계부터는 능력치 포인트와 장이 조건에 닿으면 저절로
static func stage(id: String) -> Dictionary:
	var best: Dictionary = {}
	for s: Dictionary in _by_hand(id).get("stages", []):
		var u: Dictionary = s.get("unlock", {})
		if best.is_empty() or (int(GameState.own_stats.get(str(u.get("stat", "")), 0)) >= int(u.get("points", 0)) \
				and GameState.chapter >= int(u.get("chapter", 0))):
			best = s
	return best


static func cooldown(id: String) -> float:
	return float(_by_hand(id).get("cooldown", 0.0))


## 방패를 들면 값이 다른 기술 (shield_variant, 플라잉 메테오)
static func _by_hand(id: String) -> Dictionary:
	var s := info(id)
	if s.has("shield_variant") and str(GameState.hand_gear().get("id", "")) in GameData.shields:
		return s["shield_variant"]
	return s
