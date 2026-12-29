class_name Shop
extends RefCounted
## 상점 규칙 (data/shops.json, docs/game_data.md 7-1·7-2). 무엇을 팔고 사 주는지, 값이 얼마인지만 셈한다.
## 창은 ShopWindow, 상인은 FoodMerchant. 값은 모두 동화 단위.
## 아직 데이터에 물건 이름표(id)가 없는 미끼, "가끔" 파는 최상급 회복 포션은 팔지 않는다.


static func type_of(shop: String) -> Dictionary:
	return GameData.shops.get("types", {}).get(shop, {})


## 파는 물건 id들. sells의 "food" = foods.json에서 상점(shop)에서 얻는다고 적힌 음식, 나머지는 물건 id
static func goods(shop: String) -> Array[String]:
	var out: Array[String] = []
	for what: String in type_of(shop).get("sells", []):
		if what == "food":
			for id: String in GameData.foods:
				if "shop" in GameData.foods[id].get("sources", []) and base_price(id) > 0:
					out.append(id)
		elif what == "potion_up_to_local_tier":
			for place: Dictionary in GameData.shops.get("places", []):
				if str(place.get("chapter")).to_int() == GameState.chapter:
					for n in range(1, int(place.get("potion_tier", 1)) + 1):
						if base_price("potion_%d" % n) > 0:
							out.append("potion_%d" % n)
		elif base_price(what) > 0:
			out.append(what)
	return out


## 데이터에 적힌 값 (price, 없으면 value). 값이 없으면 0 = 사고팔 수 없다
static func base_price(id: String) -> int:
	for table: Dictionary in [GameData.foods, GameData.medicines, GameData.consumables, GameData.materials, GameData.throwables, GameData.junk]:
		if table.has(id):
			var e: Dictionary = table[id]
			var p: Variant = e.get("price")
			return int(p if p != null else e.get("value", 0))
	return 0


## 하나 사는 값: 데이터 값 × 상점 배율(행상 1.2), 반올림, 적어도 1동화
static func buy_price(shop: String, id: String) -> int:
	return maxi(1, roundi(base_price(id) * float(type_of(shop).get("price_mult", 1.0)) * discount()))


## 깎아 주는 비율: 리벤에서 마르타가 말해 두었으면 10% (quests.json B09)
static func discount() -> float:
	return 0.9 if GameState.chapter == 9 and QuestBook.is_done("B09") else 1.0


## 하나 파는 값: 잡동사니 = 제값, 빈 병 = sell_price, 나머지 = 30% (적어도 1동화). 이 상점이 안 사 주면 0
static func sell_price(shop: String, id: String) -> int:
	var buys: Array = type_of(shop).get("buys", [])
	if GameData.junk.has(id):
		return base_price(id) if "junk" in buys else 0
	if id == "empty_bottle":
		return int(GameData.materials[id].get("sell_price", 1)) if id in buys else 0
	if not (GameData.foods.has(id) and "food" in buys) or base_price(id) <= 0:
		return 0
	return maxi(1, roundi(base_price(id) * float(GameData.currency.get("sell_rate", 0.3))))


## 돈 글자: "2은화 5동화"
static func money_text(copper: int) -> String:
	var per := int(GameData.currency.get("copper_per_silver", 10))
	var parts := PackedStringArray()
	@warning_ignore("integer_division")
	var silver := copper / per
	var root := (Engine.get_main_loop() as SceneTree).root
	if silver > 0:
		parts.append(root.tr("MONEY_SILVER").replace("{n}", str(silver)))
	if copper % per > 0 or silver == 0:
		parts.append(root.tr("MONEY_COPPER").replace("{n}", str(copper % per)))
	return " ".join(parts)
