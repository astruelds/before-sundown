# ============================================================================
# 12-07 기준 옛 생성기. 실행하면 최신 JSON을 덮어쓰니 실행하지 말 것.
# (2026-12-12) 수치·데이터는 data/*.json이 기준이고, JSON을 직접 고친다.
# 이 파일은 옛 계산식을 참고하려고 남겨 둔다.
# ============================================================================
# -*- coding: utf-8 -*-
"""
해 지기 전에 — 게임 데이터(JSON) 만들기.
무기는 "종류 x 재료"로 계산해서 만든다. 숫자는 모두 시작값이고 나중에 조절한다.
실행: python3 tools/make_data.py  →  data/*.json, docs/data_tables.md
"""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
os.makedirs(DATA, exist_ok=True)

# ---------------------------------------------------------------- 무기 종류
# cooldown: 한 번 휘두르고 다음 공격까지 걸리는 초 (작을수록 빠름)
# dmg: 재료 기본 공격력에 곱하는 값 / range_m: 사거리(미터) / arc_deg: 베는 부채꼴 각도
# weight: 재료 기본 무게(kg)에 곱하는 값
TYPES = {
    "sword_1h":   {"ko": "한손검",   "en": "Sword",      "hands": 1, "cooldown": 0.45, "dmg": 1.00, "range_m": 1.2, "arc_deg": 90,  "weight": 1.0, "knockdown": 0.0,
                   "special": [], "note_ko": "균형이 좋다. 방패와 함께 쓴다"},
    "axe_1h":     {"ko": "도끼",     "en": "Axe",        "hands": 1, "cooldown": 0.60, "dmg": 1.25, "range_m": 1.1, "arc_deg": 70,  "weight": 1.2, "knockdown": 0.1,
                   "special": ["break_shield", "break_door"], "note_ko": "망자의 방패와 나무 문을 잘 부순다"},
    "mace":       {"ko": "메이스",   "en": "Mace",       "hands": 1, "cooldown": 0.60, "dmg": 1.10, "range_m": 1.1, "arc_deg": 70,  "weight": 1.3, "knockdown": 0.2,
                   "special": ["armor_pierce"], "note_ko": "갑옷 입은 기사 망자에게 강하다"},
    "greatsword": {"ko": "대검",     "en": "Greatsword", "hands": 2, "cooldown": 0.85, "dmg": 1.40, "range_m": 1.7, "arc_deg": 160, "weight": 2.0, "knockdown": 0.2,
                   "special": ["cleave"], "note_ko": "넓게 베어 여러 마리를 한꺼번에 친다"},
    "greataxe":   {"ko": "양손도끼", "en": "Great Axe",  "hands": 2, "cooldown": 0.95, "dmg": 1.80, "range_m": 1.4, "arc_deg": 80,  "weight": 2.2, "knockdown": 0.3,
                   "special": ["break_shield", "break_door"], "note_ko": "한 마리를 크게 벤다"},
    "warhammer":  {"ko": "워해머",   "en": "Warhammer",  "hands": 2, "cooldown": 1.15, "dmg": 2.10, "range_m": 1.3, "arc_deg": 80,  "weight": 2.6, "knockdown": 0.8,
                   "special": ["armor_pierce"], "note_ko": "가장 느리고 가장 강하다. 망자를 넘어뜨리고 판금도 뚫는다"},
}

# ---------------------------------------------------------------- 재료 단계
# 성수 강철은 낮에는 은합금과 같은 공격력(18), 밤에는 holy_power가 낮아 더 약하다
# holy_power: 밤에 망자에게 주는 힘 (0 = 성물 아님: 밤에는 넘어뜨리기만 하고 망자는 다시 일어난다)
MATERIALS = {
    "farm":        {"tier": 0, "ko": "농기구",   "base_dmg": 6,  "base_weight": 1.5, "holy_power": 0.0, "holy": False, "value": 2},
    "bronze":      {"tier": 1, "ko": "청동",     "base_dmg": 9,  "base_weight": 1.8, "holy_power": 0.0, "holy": False, "value": 8},
    "rusted_iron": {"tier": 2, "ko": "녹슨 철",  "base_dmg": 11, "base_weight": 1.7, "holy_power": 0.0, "holy": False, "value": 10},
    "steel":       {"tier": 3, "ko": "강철",     "base_dmg": 15, "base_weight": 1.6, "holy_power": 0.0, "holy": False, "value": 12},
    "holy_steel":  {"tier": 3, "ko": "성수 강철", "base_dmg": 18, "base_weight": 1.6, "holy_power": 0.6, "holy": True,  "value": 26},
    "silver":      {"tier": 4, "ko": "은합금",   "base_dmg": 18, "base_weight": 1.5, "holy_power": 1.0, "holy": True,  "value": 40},
    "mithril":     {"tier": 5, "ko": "미스릴",   "base_dmg": 24, "base_weight": 1.0, "holy_power": 1.3, "holy": True,  "value": 0},
    "holy_mithril":{"tier": 5, "ko": "성수 미스릴", "base_dmg": 26, "base_weight": 1.0, "holy_power": 1.6, "holy": True,  "value": 0},
}

# ---------------------------------------------------------------- 돈
# 돈은 은화와 동화. 은화 1 = 동화 10. 값을 정하는 기준: 은화 1 ≈ 1만 원, 동화 1 ≈ 1천 원 (게임에 "원"은 안 나온다)
# 데이터의 price(상점에서 사는 값)와 value(팔 때 기준 값)는 모두 "동화" 단위다. 팔면 value의 30%
CU = 10  # 은화 하나 = 동화 10
CURRENCY = {"copper_per_silver": CU, "unit_in_data": "copper", "won_reference": {"silver": 10000, "copper": 1000},
            "display_ko": "2은화 5동화", "sell_rate": 0.30, "note_ko": "은화만 은합금 재료가 된다. 동화는 장보기 돈"}
def fmt(cu):
    if not cu: return ""
    s_, c_ = divmod(cu, CU)
    return " ".join(x for x in [f"{s_}은화" if s_ else "", f"{c_}동화" if c_ else ""] if x)
# 상점 무기 값 (은화). 가장 싼 검 = 강철 한손검 20은화
SHOP_WEAPON_SILVER = {
    "steel":      {"sword_1h": 20, "axe_1h": 18, "mace": 22, "greatsword": 40, "greataxe": 36, "warhammer": 45},
    "holy_steel": {"sword_1h": 35},
    "silver":     {"sword_1h": 60, "axe_1h": 55, "mace": 65, "greatsword": 110, "greataxe": 100, "warhammer": 120},
}
# 팔 때 기준 값 (은화): 한손검 기준 x 종류 배율
LOOT_SWORD_SILVER = {"farm": 1, "bronze": 6, "rusted_iron": 8, "steel": 20, "holy_steel": 35, "silver": 60, "mithril": 0, "holy_mithril": 0}
TYPE_VALUE_MULT = {"sword_1h": 1.0, "axe_1h": 0.9, "mace": 1.1, "greatsword": 2.0, "greataxe": 1.8, "warhammer": 2.25}

def weapon_name(mat, typ):
    m = MATERIALS[mat]["ko"]
    if typ == "sword_1h":
        return {"bronze": "청동검", "rusted_iron": "녹슨 철검", "steel": "강철검", "holy_steel": "성수 강철검",
                "silver": "은합금검", "mithril": "미스릴검", "holy_mithril": "성수 미스릴검"}[mat]
    return f"{m} {TYPES[typ]['ko']}"

EN_MAT = {"bronze": "Bronze", "rusted_iron": "Rusted Iron", "steel": "Steel", "holy_steel": "Holy-Quenched Steel",
          "silver": "Silver-Alloy", "mithril": "Mithril", "holy_mithril": "Holy-Quenched Mithril"}

# 어떤 재료에 어떤 종류가 있는가, 어디서 얻는가
#   loot: 무덤·망자·폐허에서 줍는다 / shop: 도시 상점에서 판다 / craft: 대장간에서 만든다
WEAPON_SET = {
    "bronze":      (["sword_1h", "axe_1h", "mace"],                          ["loot"]),
    "rusted_iron": (list(TYPES),                                             ["loot"]),
    "steel":       (list(TYPES),                                             ["loot", "shop", "craft"]),
    "holy_steel":  (["sword_1h"],                                            ["shop", "craft"]),
    "silver":      (list(TYPES),                                             ["shop", "craft"]),
    "mithril":     (list(TYPES),                                             ["craft"]),
    "holy_mithril":(list(TYPES),                                             ["craft"]),
}

def mk_weapon(wid, name_ko, name_en, typ, mat, sources, dmg_override=None, extra=None):
    t, m = TYPES[typ], MATERIALS[mat]
    w = {
        "id": wid, "name_ko": name_ko, "name_en": name_en,
        "type": typ, "material": mat, "tier": m["tier"], "hands": t["hands"],
        "damage": dmg_override if dmg_override is not None else round(m["base_dmg"] * t["dmg"]),
        "cooldown": t["cooldown"], "range_m": t["range_m"], "arc_deg": t["arc_deg"],
        "knockdown": t["knockdown"], "special": list(t["special"]),
        "weight": round(m["base_weight"] * t["weight"], 1),
        "holy": m["holy"], "holy_power": m["holy_power"],
        "sources": sources,
        "price": SHOP_WEAPON_SILVER.get(mat, {}).get(typ, 0) * CU if "shop" in sources else 0,
        "value": (SHOP_WEAPON_SILVER.get(mat, {}).get(typ) or round(LOOT_SWORD_SILVER[mat] * TYPE_VALUE_MULT[typ])) * CU,
        "unique": False,
    }
    if extra:
        w.update(extra)
    return w

weapons = []
# 농기구 (0단계)
weapons.append(mk_weapon("farm_sickle", "낫", "Sickle", "sword_1h", "farm", ["start", "loot"]))
weapons.append(mk_weapon("farm_hatchet", "손도끼", "Hatchet", "axe_1h", "farm", ["start", "loot"]))
weapons.append(mk_weapon("farm_pitchfork", "쇠스랑", "Pitchfork", "greatsword", "farm", ["loot"],
                         extra={"note_ko": "양손 농기구. 길게 찌르듯 휘두른다"}))
for mat, (types, src) in WEAPON_SET.items():
    for typ in types:
        wid = f"{mat}_{typ}"
        en = f"{EN_MAT[mat]} {TYPES[typ]['en']}"
        weapons.append(mk_weapon(wid, weapon_name(mat, typ), en, typ, mat, src))

# 미스릴 십자검: 첫 번째 보스 보상 (장소를 정하지 않는 이야기 보상). 성수로 담금질하면 성수 미스릴 십자검
weapons.append(mk_weapon("mithril_cross_sword", "미스릴 십자검", "Mithril Cross Sword", "sword_1h", "mithril", ["boss"],
                         extra={"unique": True, "damage": 26, "note_ko": "날과 코등이가 십자가 모양인 옛 기사의 검. 첫 번째 보스 보상. 팔 수 없다"}))
weapons.append(mk_weapon("holy_mithril_cross_sword", "성수 미스릴 십자검", "Holy Mithril Cross Sword", "sword_1h", "holy_mithril", ["craft"],
                         extra={"unique": True, "damage": 28, "note_ko": "미스릴 십자검을 성수로 담금질. 가장 강한 성물"}))
# 이름 붙은 고유품 예시 (무덤 파밍). 고유품은 팔면 다시 구할 수 없다
weapons.append(mk_weapon("unique_knight_orlan_greatsword", "기사 오르란의 대검", "Sir Orlan's Greatsword",
                         "greatsword", "steel", ["unique"], extra={"unique": True, "knockdown": 0.5,
                         "note_ko": "망자를 넘어뜨리기 쉽다 (넘어뜨림 확률이 높다)"}))
weapons.append(mk_weapon("faded_holy_steel_sword", "빛바랜 성수 강철검", "Faded Holy Steel Sword",
                         "sword_1h", "holy_steel", ["dungeon"], extra={"unique": True, "damage": 14, "holy_power": 0.4,
                         "found_at": "ch5_seal_chamber", "guaranteed": True,
                         "note_ko": "5장 십자가 동굴, 봉인을 지키던 수도사의 유골 곁에서 반드시 얻는 첫 성물. 오래전 성수로 담금질했지만 세월이 지나 힘이 다소 미약해졌다. 성수로 다시 담금질하면 성수 강철검"}))
weapons.append(mk_weapon("unique_cross_engraved_sword", "십자가 새긴 기사의 검", "Cross-Engraved Knight's Sword",
                         "sword_1h", "rusted_iron", ["unique"], extra={"unique": True, "holy": True, "holy_power": 0.4,
                         "note_ko": "드문 성물. 녹슬었지만 십자가가 새겨져 있어 밤에도 조금 통한다"}))

# ---------------------------------------------------------------- 방패
# block: 막을 때 줄이는 피해 비율 / 밤에 성물이 아닌 방패는 block이 절반
# price / value 는 동화 단위 (은화 1 = 동화 10)
shields = [
    {"id": "shield_wood",        "name_ko": "나무 방패",       "tier": 0, "block": 0.40, "weight": 3.0, "holy": False, "sources": ["start", "loot", "craft"], "price": 0, "value": 20, "durability": 30},
    {"id": "shield_wood_leather","name_ko": "나무+가죽 방패",  "tier": 1, "block": 0.50, "weight": 3.5, "holy": False, "sources": ["loot", "craft"], "price": 0, "value": 40, "durability": 45},
    {"id": "shield_wood_iron",   "name_ko": "나무+철판 방패",  "tier": 2, "block": 0.60, "weight": 5.0, "holy": False, "sources": ["loot"], "price": 0, "value": 80},
    {"id": "shield_iron_plate",  "name_ko": "철판 방패",       "tier": 3, "block": 0.70, "weight": 6.0, "holy": False, "sources": ["loot", "shop", "craft"], "price": 150, "value": 150},
    {"id": "shield_silver",      "name_ko": "은합금 방패",     "tier": 4, "block": 0.80, "weight": 5.0, "holy": True,  "sources": ["shop", "craft"], "price": 450, "value": 450},
    {"id": "shield_mithril",     "name_ko": "미스릴 방패",     "tier": 5, "block": 0.90, "weight": 3.0, "holy": True,  "sources": ["boss", "craft"], "price": 0,
     "note_ko": "두 번째 보스 보상. 미스릴 조각으로도 만든다"},
]
WEAPON_GUARD_BLOCK = 0.25   # 방패가 없거나 양손 무기일 때 무기로 막기

# ---------------------------------------------------------------- 갑옷
# defense: 받는 피해를 줄이는 비율 / 밤에 성물이 아닌 갑옷은 defense가 절반
# 2026-12-04: 가죽 갑옷이면 이빨은 막는다. 대신 모든 갑옷에 내구도(durability)가 있고, 물림을 막을 때마다 무는 힘 × 5만큼 닳는다. 0이 되면 찢어져 방어 절반, 물림을 막지 못함
armors = [
    # 2026-12-04 확정: 천옷 → 가죽옷 → 가죽 갑옷 5등급(가죽 종류). 등급 차이는 그림에서 옷 색만 바꾼다 (armor_tint.py)
    # 쇠 갑옷은 기사의 전유물이라 평민은 살 수 없고, 남의 몸에 맞춘 크기·무게·고쳐 맞추는 시간 때문에 주워도 입지 못한다
    {"id": "armor_cloth",   "name_ko": "천옷",             "tier": 0, "defense": 0.00, "weight": 0.5, "durability": None, "holy": False, "sources": ["start"], "price": 0, "value": 0,
     "tint": {"shirt": None, "belt": None, "pants": None}},
    {"id": "armor_leather", "name_ko": "가죽옷",           "tier": 1, "defense": 0.08, "weight": 2.0, "durability": 30,  "holy": False, "sources": ["story", "shop"], "price": 30, "value": 30, "sold_at": ["village"],
     "tint": {"shirt": ["d8a878","c08a5a","9a6a40"], "belt": None, "pants": None}, "note_ko": "프롤로그에서 브람이 준다. 시골 상점에서도 판다"},
    {"id": "armor_cowhide", "name_ko": "소가죽 갑옷",       "tier": 2, "defense": 0.15, "weight": 3.0, "durability": 50,  "holy": False, "sources": ["shop", "loot"], "price": 80, "value": 80, "sold_at": ["village"],
     "tint": {"shirt": ["caa060","a87a3a","7e5626"], "belt": None, "pants": None}, "note_ko": "1부. 오크링 상점"},
    {"id": "armor_boar",    "name_ko": "멧돼지 가죽 갑옷",   "tier": 3, "defense": 0.22, "weight": 3.5, "durability": 70,  "holy": False, "sources": ["quest", "shop", "craft"], "price": 200, "value": 200, "sold_at": ["village", "riven", "fortress"],
     "tint": {"shirt": ["c2704a","9a4c30","6e3220"], "belt": None, "pants": None}, "note_ko": "2부. 7장 사냥꾼 보상, 버들목 가죽 장인(멧돼지 가죽 3)"},
    {"id": "armor_wolf",    "name_ko": "늑대 가죽 갑옷",     "tier": 4, "defense": 0.30, "weight": 3.5, "durability": 90,  "holy": False, "sources": ["shop", "craft"], "price": 500, "value": 500, "sold_at": ["fortress", "refugee_village"],
     "tint": {"shirt": ["a69a8a","7e7266","5a5048"], "belt": ["3a3640","26232c","16141a"], "pants": "black"}, "note_ko": "3부. 10장 늑대 가죽, 성채"},
    {"id": "armor_mutant",  "name_ko": "변이 짐승 가죽 갑옷", "tier": 5, "defense": 0.38, "weight": 4.0, "durability": 110, "holy": False, "sources": ["shop", "craft"], "price": 1200, "value": 1200, "sold_at": ["refugee_village"],
     "tint": {"shirt": ["8a62a8","64447e","442c58"], "belt": ["3a3640","26232c","16141a"], "pants": "black"}, "note_ko": "4부. 장막에 오염된 짐승의 질긴 가죽(보랏빛). 피난민 마을"},
    {"id": "armor_holy",    "name_ko": "성수 가죽 갑옷",     "tier": 6, "defense": 0.46, "weight": 3.5, "durability": 140, "holy": True,  "sources": ["shop"], "price": 2500, "value": 2500, "sold_at": ["monastery_ch14", "refugee_church_ch15"],
     "tint": {"shirt": ["55525e","3a3742","25222c"], "belt": ["f0d070","c89a38","8a6420"], "pants": "black"},
     "bite_wear_mult": 0.7, "spirit_drain_mult": 0.7,
     "note_ko": "변이 짐승 가죽을 성수에 사흘 담가 무두질하면 보라 기운이 빠지고 검게 굳는다 (더러운 것이 빠져나간 자리). 금색 허리끈은 수도사의 묵주 띠(작은 십자가 매듭). 14장 수도원에서 판다(수도사들이 미리 사흘 무두질해 둔 것, 250은화). 15장 피난민 마을 교회에서도 판다"},
]
# 쇠 갑옷: 기사의 전유물. 평민은 살 수도 없고 상점도 사지 않는다(기사의 것을 어디서 났느냐). 세상에는 있지만(망자·기사·병사가 입는다) 테오는 입지 못한다 — 남의 몸에 맞춘 크기, 무게, 고쳐 맞추는 데 드는 긴 시간. 주우면 팔거나 브람에게 녹인다
heavy_armor_loot = [
    {"id": "heavy_mail",    "name_ko": "사슬 갑옷",   "weight": 11.0, "wearable": False, "sell_copper": 0, "melt": {"iron_ingot": 2}, "note_ko": "무릎까지 오는 긴 사슬 갑옷. 너무 무거워 입고는 구를 수 없다"},
    {"id": "heavy_plate",   "name_ko": "판금 갑옷",   "weight": 20.0, "wearable": False, "sell_copper": 0, "melt": {"iron_ingot": 4}, "note_ko": "통으로 된 판금. 테오가 입으면 걷기도 버겁다"},
    {"id": "heavy_silver",  "name_ko": "은합금 갑옷", "weight": 16.0, "wearable": False, "sell_copper": 0, "melt": {"iron_ingot": 2, "coin_silver": 30}, "note_ko": "왕실 근위대의 갑옷. 녹이면 은화를 되찾는다"},
]

# ---------------------------------------------------------------- 장신구 (투구 대신, 2026-12-04)
# 머리에는 아무것도 쓰지 않는다. 장신구 칸은 하나. 그림에는 그리지 않고 빛 효과와 아이콘으로 보여 준다
accessories = [
    {"id": "acc_leather_cord",   "name_ko": "가죽 매듭 팔찌", "tier": 1, "effect": {"evasion_add": 0.03}, "effect_ko": "회피율 +3%",
     "weight": 0.1, "holy": False, "sources": ["loot", "craft"], "price": 0, "value": 20, "show_ko": "상태창 아이콘만"},
    {"id": "cross_necklace",     "name_ko": "십자가 목걸이", "tier": 2, "effect": {"holy_power_to_weapon": 0.3}, "effect_ko": "손에 든 성물이 아닌 무기에 신성력 0.3을 빌려준다",
     "weight": 0.1, "holy": True, "sources": ["loot", "quest"], "price": 0, "value": 150, "show_ko": "밤에 망자가 4m 안에 오면 가슴께가 희미하게 빛난다"},
    {"id": "acc_silver_ring",    "name_ko": "은반지",        "tier": 3, "effect": {"bite_wear_mult": 0.5}, "effect_ko": "물림을 막을 때 갑옷이 절반만 닳는다",
     "weight": 0.05, "holy": True, "sources": ["shop", "craft"], "price": 300, "value": 300, "show_ko": "은 무기로 벨 때 은빛 반짝임이 조금 더 난다"},
    {"id": "acc_tribal_cloth",   "name_ko": "부족의 천",     "tier": 4, "effect": {"breath_drain_mult": 0.7}, "effect_ko": "숨 게이지가 30% 덜 닳는다",
     "weight": 0.2, "holy": False, "sources": ["story"], "price": 0, "show_ko": "숨을 참을 때 숨 게이지가 천 무늬로 바뀐다", "note_ko": "20장 브람의 대장간에서. 21장 봉인문의 단서"},
    {"id": "acc_mithril_pendant","name_ko": "미스릴 펜던트", "tier": 5, "effect": {"spirit_damage_taken_mult": 0.7, "night_defense_keep": True}, "effect_ko": "망령에게 받는 피해 -30%, 밤에도 갑옷 방어가 줄지 않는다",
     "weight": 0.1, "holy": True, "sources": ["craft", "dungeon"], "price": 0, "show_ko": "밤에 은은한 푸른 빛"},
]
ACCESSORY_SLOTS = 1
# 방어는 갑옷 하나로 (최대 0.70)
DEFENSE_CAP = 0.70

# ---------------------------------------------------------------- 주운 장비의 품질과 감정
quality = {
    "grades": [
        {"id": "worn",   "name_ko": "낡은",   "mult": 0.80, "weight": 30},
        {"id": "normal", "name_ko": "보통",   "mult": 1.00, "weight": 45},
        {"id": "good",   "name_ko": "좋은",   "mult": 1.10, "weight": 18},
        {"id": "fine",   "name_ko": "뛰어난", "mult": 1.20, "weight": 7},
    ],
    "applies_to": ["damage", "block", "defense"],
    "item_weight_jitter": 0.10,
    "unappraised_label_ko": "감정 안 됨",
    "appraise_at": ["shelter", "forge"],
    "appraise_seconds": 2.0,
    "shop_items_grade": "normal",
    "note_ko": "주운 무기·방패·갑옷·장신구는 감정해야 품질과 수치가 보이고, 장착한 것과 ▲▼로 비교된다",
}

# ---------------------------------------------------------------- 음식
# energy: 에너지 회복 / fullness: 공복률(배부름) 회복 %
foods = [
    {"id": "food_berry",       "name_ko": "산딸기",     "energy": 5,  "fullness": 5,  "weight": 0.1, "cooked": False, "sources": ["forage"]},
    {"id": "food_apple",       "name_ko": "사과",       "energy": 8,  "fullness": 8,  "weight": 0.2, "cooked": False, "sources": ["forage", "shop"], "price": 1},
    {"id": "food_bread",       "name_ko": "딱딱한 빵",  "energy": 15, "fullness": 20, "weight": 0.3, "cooked": True,  "sources": ["loot", "shop"], "price": 1},
    {"id": "food_cheese",      "name_ko": "치즈",       "energy": 25, "fullness": 20, "weight": 0.4, "cooked": True,  "sources": ["loot", "grave_offering", "shop"], "price": 5},
    {"id": "food_smoked_meat", "name_ko": "훈제 고기",  "energy": 25, "fullness": 25, "weight": 0.4, "cooked": True,  "sources": ["loot", "grave_offering", "shop"], "price": 7},
    {"id": "food_raw_meat",    "name_ko": "날고기",     "energy": 10, "fullness": 15, "weight": 0.5, "cooked": False, "sources": ["hunt"], "cook_into": "food_roast_meat"},
    {"id": "food_roast_meat",  "name_ko": "구운 고기",  "energy": 30, "fullness": 30, "weight": 0.4, "cooked": True,  "sources": ["campfire"]},
    {"id": "food_stew",        "name_ko": "스튜",       "energy": 50, "fullness": 45, "weight": 0.6, "cooked": True,  "sources": ["campfire"],
     "buff": {"id": "well_fed", "seconds": 120, "dodge_cooldown_mult": 0.5}, "recipe": ["food_raw_meat", "food_apple", "food_bread"], "inn_price": 8},
]

# ---------------------------------------------------------------- 재료와 돈 (값은 동화 단위)
materials = [
    {"id": "coin_silver",    "name_ko": "은화",        "weight": 0.0,  "note_ko": "돈 (동화 10). 신이 내린 금속이라 정화의 힘이 있어 은합금의 재료도 된다"},
    {"id": "coin_copper",    "name_ko": "동화",        "weight": 0.0,  "note_ko": "장보기 돈. 은화 1 = 동화 10. 재료는 되지 않는다"},
    {"id": "plank",          "name_ko": "나무 판자",   "weight": 0.8,  "note_ko": "부서진 울타리·문·통에서 G로. 나무 방패·판자 갑옷 재료", "value": 1},
    {"id": "beast_hide",     "name_ko": "짐승 가죽",   "weight": 0.5,  "note_ko": "들개 등 짐승에게서. 나무+가죽 방패·가죽 갑옷 고치기 재료", "value": 5},
    {"id": "boar_hide",      "name_ko": "멧돼지 가죽", "weight": 0.8,  "note_ko": "변이 멧돼지에게서. 멧돼지 가죽 갑옷 재료 (3장)", "value": 10},
    {"id": "wolf_hide",      "name_ko": "늑대 가죽",   "weight": 0.6,  "note_ko": "늑대(보통·변이)에게서. 늑대 가죽 갑옷 재료 (4장)", "value": 15},
    {"id": "mutant_hide",    "name_ko": "변이 짐승의 질긴 가죽", "weight": 0.7, "note_ko": "4부 이후 변이 짐승에게서 드물게. 보랏빛. 변이 짐승 가죽 갑옷 재료 (4장)", "value": 30},
    {"id": "iron_scrap",     "name_ko": "쇳조각",      "weight": 0.5,  "note_ko": "부러진 무기를 분해해서 얻는다"},
    {"id": "hilt",           "name_ko": "칼자루",      "weight": 0.3,  "note_ko": "무기 만들 때 더하면 공격력 +1"},
    {"id": "leather_strap",  "name_ko": "가죽끈",      "weight": 0.1,  "note_ko": "풀무 고치기, 방패·갑옷 만들기. 변이 짐승 가죽에서도", "price": 5},
    {"id": "gem",            "name_ko": "보석",        "weight": 0.05, "note_ko": "무기 만들 때 더하면 공격력 +2, 또는 상점에 판다", "value": 100},
    {"id": "iron_ingot",     "name_ko": "쇳덩이",      "weight": 1.0,  "note_ko": "대장간에서 녹여 만든다. 강철·은합금의 바탕", "value": 30},
    {"id": "mithril_shard",  "name_ko": "미스릴 조각", "weight": 0.2,  "note_ko": "직속 부하·보스·던전에서 드물게. 모아서 옛 광산 용광로에서"},
    {"id": "holy_water",     "name_ko": "성수",        "weight": 0.5,  "note_ko": "교회 성수반, 사제, 퀘스트. 강철·미스릴 담금질. 교회 헌금 5은화", "price": 50},
    {"id": "firewood",       "name_ko": "장작",        "weight": 1.0,  "note_ko": "모닥불, 대장간 화로", "price": 2},
    {"id": "charcoal",       "name_ko": "숯",          "weight": 0.5,  "note_ko": "대장간 화로 (장작 3개와 같다)", "price": 5},
    {"id": "torch",          "name_ko": "횃불",        "weight": 0.5,  "slot": "light", "note_ko": "빛 칸에 단다. 시야 5m 컬러. 약 8분 탄다. 장작 1 + 천 1로 만들거나 상점에서", "price": 3},
    {"id": "lantern",        "name_ko": "등불",        "weight": 1.0,  "slot": "light", "note_ko": "3부부터 상점. 기름 한 병에 약 15분. 시야 7m 컬러", "price": 40},
    {"id": "miner_lamp",     "name_ko": "광부의 등잔", "weight": 0.6,  "slot": "light", "note_ko": "12장 서브 퀘스트(S17) 보상. 불빛을 가려 망자를 덜 부른다. 시야 6m 컬러", "value": 0},
    {"id": "lamp_oil",       "name_ko": "등잔 기름",   "weight": 0.3,  "note_ko": "등불·등잔 약 15분", "price": 5},
    {"id": "cloth",          "name_ko": "천",          "weight": 0.1,  "note_ko": "횃불 재료", "price": 1},
    {"id": "herb_cure",      "name_ko": "해독 약초",   "weight": 0.1,  "note_ko": "물린 동료의 보라 상처를 치료한다", "price": 20},
]

# ---------------------------------------------------------------- 대장간 만들기
# forge_level: 1 마을 대장간, 2 성채 대장간, 3 옛 광산 용광로. 대장간은 낮에만, 만드는 동안 망자가 몰려온다
# by: "theo" = 테오가 바로 / "bram" = 쉼터·여관에서 브람에게 맡기면 다음 날 아침에 받는다
# level: 브람이 만들 수 있는 단계 (1 처음부터, 2 11장 회색 성채부터, 3 S18 용광로 호위 뒤). fee: 삯 (동화)
def RC(id_, level, inp, out, fee, by="bram", note=None):
    r = {"id": id_, "by": by, "level": level, "in": inp, "out": out, "fee": fee}
    if note: r["note_ko"] = note
    return r
recipes = [
    RC("edge_farm_tool", 0, {"iron_scrap": 1}, {"upgrade": "farm_tool_damage_plus_3"}, 0, by="theo", note="농기구에 쇠날 덧대기. 테오가 어디서나 바로"),
    RC("make_torch",     0, {"firewood": 1, "cloth": 1}, {"torch": 1}, 0, by="theo", note="테오가 어디서나 바로"),
    # 1단계 — 시골 작업실 (나무·가죽, 내구도가 낮다)
    RC("wood_shield",         1, {"plank": 3}, {"shield_wood": 1}, 5),
    RC("wood_leather_shield", 1, {"plank": 3, "beast_hide": 2}, {"shield_wood_leather": 1}, 8),
    RC("leather_cord",        1, {"beast_hide": 1, "leather_strap": 1}, {"acc_leather_cord": 1}, 5),
    # 2단계 — 성채 대장간
    RC("steel_1h",          2, {"iron_ingot": 3}, {"steel_<1h type>": 1}, 50),
    RC("steel_2h",          2, {"iron_ingot": 5}, {"steel_<2h type>": 1}, 80),
    RC("iron_plate_shield", 2, {"iron_ingot": 4, "leather_strap": 1}, {"shield_iron_plate": 1}, 40),
    RC("boar_armor",        1, {"boar_hide": 3, "leather_strap": 2}, {"armor_boar": 1}, 20, by="leather_worker", note="버들목 가죽 장인"),
    RC("wolf_armor",        2, {"wolf_hide": 4, "leather_strap": 2}, {"armor_wolf": 1}, 40, by="leather_worker"),
    RC("mutant_armor",      2, {"mutant_hide": 4, "leather_strap": 3}, {"armor_mutant": 1}, 80, by="leather_worker"),
    RC("melt_heavy_armor",  2, {"any_heavy_armor": 1}, {"melt": "heavy_armor_loot[].melt"}, 10, note="입지 못하는 쇠 갑옷을 녹여 쇳덩이(은합금은 은화)로"),
    RC("silver_1h",         2, {"iron_ingot": 2, "coin_silver": 25}, {"silver_<1h type>": 1}, 80),
    RC("silver_2h",         2, {"iron_ingot": 3, "coin_silver": 40}, {"silver_<2h type>": 1}, 120),
    RC("silver_shield",     2, {"iron_ingot": 3, "coin_silver": 20}, {"shield_silver": 1}, 60),
    RC("silver_ring",       2, {"coin_silver": 10}, {"acc_silver_ring": 1}, 30),
    # 3단계 — 옛 광산 용광로 (S18에서 브람을 한 번 모셔 간 뒤)
    RC("mithril_1h",     3, {"mithril_shard": 8},  {"mithril_<1h type>": 1}, 150),
    RC("mithril_2h",     3, {"mithril_shard": 12}, {"mithril_<2h type>": 1}, 200),
    RC("mithril_shield", 3, {"mithril_shard": 6, "leather_strap": 1}, {"shield_mithril": 1}, 120),
    RC("mithril_pendant", 3, {"mithril_shard": 3}, {"acc_mithril_pendant": 1}, 80),
    # 고치기와 손보기
    RC("repair_wood",     1, {"broken_wood_gear": 1}, {"repaired": True}, 3, note="부서진 나무 장비를 고친다 (내구도 가득)"),
    RC("hone_rusted",     1, {"rusted_iron_weapon": 1, "iron_scrap": 1}, {"upgrade": "damage_plus_2"}, 5, note="녹슨 철 무기·체인 갑옷 손질"),
    RC("melt_scrap",      1, {"any_broken_or_rusted_weapon": 1}, {"iron_ingot": 1}, 2),
    RC("melt_iron_scrap", 1, {"iron_scrap": 3}, {"iron_ingot": 1}, 2),
    RC("service_armor",   1, {"looted_armor": 1}, {"washed_repaired_appraised": True}, 10, note="주운 갑옷을 빨고 말리고 손보고 감정"),
    RC("requench_faded",  2, {"faded_holy_steel_sword": 1, "holy_water": 1}, {"holy_steel_sword_1h": 1}, 20,
       note="빛바랜 성수 강철검을 다시 담금질하면 온전한 성수 강철검이 된다 (9장 리벤 이후 성수를 구하면)"),
    RC("holy_quench",     2, {"steel_sword_1h": 1, "holy_water": 1}, {"holy_steel_sword_1h": 1}, 50, note="성수의 힘은 영구"),
    RC("holy_quench_mithril", 3, {"any_mithril_weapon": 1, "holy_water": 2}, {"holy_mithril_<same type>": 1}, 100,
       note="미스릴 십자검 → 성수 미스릴 십자검. 20장에서는 이야기로 공짜"),
]
forge = {
    "model": "commission_to_bram",
    "rule_ko": "쉼터(또는 여관)에서 브람에게 다가가 G → 맡기기. 재료와 삯을 건네고 쉬면 다음 날 아침에 받는다. 브람은 밤사이 근처 대장간·작업실을 빌려 만든다. 삯 = 대장간 빌리는 값과 숯값",
    "max_per_night": 2, "ready": "next_morning_after_rest", "where": ["shelter", "inn"],
    "level_unlocks": {"1": "start", "2": "chapter_11", "3": "quest_S18_done"},
    "bonus_materials": {"hilt": 1, "gem": 2}, "crafted_grade": "normal",
    "materials_plus_fee_cheaper_than_shop": True,
}
# 쉼터와 여관. 먹을 것은 각자 구한다 (동료 양식은 없다). 여관은 일행이 방 하나를 같이 쓴다
lodging = {
    "shelter": {"cost": 0, "companions_feed_themselves": True},
    "inn": {"room": 30, "meal_per_person": 8, "meal_per_animal": 3, "show_total_only": True,
            "morning_buff": {"id": "inn_hearty", "name_ko": "든든함", "duration": "half_day", "game_minutes": 20, "damage_mult": 1.05, "attack_speed_mult": 1.05, "icon": "bread_next_to_item_bar"},
            "towns": [9, 11, 15], "example_ko": "일행 다섯(사람 셋, 짐승 둘): 30 + 8x3 + 3x2 = 60동화 = 6은화"},
}

# ---------------------------------------------------------------- 망자에게서, 무덤에서 얻는 것
# 싸우다 쓰러뜨린 망자가 장비를 떨어뜨릴 확률은 아주 낮다. 장비는 주로 무덤·던전·퀘스트·보스에서
loot = {
    "combat_drops": {
        "veil":   {"silver_chance": 0.30, "silver": [1, 1], "treasure_chance": 0.05, "gear_chance": 0.02},
        "beast":  {"silver_chance": 0.0,  "beast_hide_chance": 0.5, "leather_strap_chance": 0.25, "gear_chance": 0.0},
        "thrall": {"silver_chance": 0.50, "silver": [1, 2], "treasure_chance": 0.08, "gear_chance": 0.05, "mithril_shard_chance": 0.03},
        "spirit": {"silver_chance": 0.0, "holy_water_chance": 0.10, "gear_chance": 0.0},
        "human":  {"copper": "drops_copper", "silver_chance": 0.15, "silver": [1, 3], "gear_chance": 0.08, "food_chance": 0.30},
        "boss":   {"silver": [10, 20], "story_reward": True},
    },
    "graves": {
        "recent":  {"ko": "최근 망자 (이번 재앙에 죽은 병사)", "silver": [1, 3], "weapon_chance": 0.6, "weapons": ["steel_*"], "armor": ["heavy_mail"], "accessory_chance": 0.1, "accessory": ["acc_leather_cord"]},
        "old":     {"ko": "오래된 망자 (옛 묘지의 기사)", "silver": [1, 3], "weapon_chance": 0.6, "weapons": ["rusted_iron_*"], "broken_chance": 0.5,
                    "broken_gives": {"iron_scrap": [1, 3], "hilt_chance": 0.3, "leather_strap_chance": 0.3}},
        "ancient_order": {"ko": "고대 기사단 망자 (후반)", "silver": [2, 4], "mithril_shard": [0, 2], "armor_chance": 0.3, "armor": ["heavy_plate", "heavy_mail"], "accessory_chance": 0.1, "accessory": ["acc_silver_ring"], "needs_bram_service": True},
        "bronze_tribe":  {"ko": "청동기 부족 무덤·고대 무기고", "weapons": ["bronze_*"], "shield": ["shield_wood_leather"]},
        "monk":    {"ko": "수도사 무덤", "silver": [1, 2], "rare_holy_chance": 0.15, "rare_holy": ["cross_necklace"]},
    },
    "story_rewards": {
        "boss_1": ["mithril_cross_sword"],
        "boss_2": ["shield_mithril"],
        "ch16_crypt": {"silver": 150, "mithril_shard": 3},
        "note_ko": "미스릴은 장소를 정하지 않고 이야기 보상으로 준다. 어느 보스·던전인지는 story.md에서 정한다",
    },
}
rare_holy = [
    {"id": "cross_necklace", "name_ko": "십자가 목걸이", "weight": 0.1, "holy_power_to_weapon": 0.3,
     "note_ko": "장신구 칸에 차면 손에 든 성물이 아닌 무기에 신성력 0.3을 빌려준다 (성물 무기가 더 세면 그쪽을 쓴다). accessories.json에도 있다"},
]

# ---------------------------------------------------------------- 플레이어 기본값
player = {
    "energy_start": 100, "energy_max_cap": 200, "prayer_bonus": 10,
    "walk_speed_mps": 3.2, "sprint": {"key": "Shift", "hold": True, "speed_mult": 1.6, "uses": "breath_gauge", "breath_per_second": 1.0, "on_empty": "walk_and_gasp", "no_attack_block_hide": True, "bag_over_80_speed_mult": 1.3, "bag_full_no_sprint": True, "hunger_drain_mult": 2.0},
    "keys": {"auto_combat": "Z", "move": "WASD", "sprint": "Shift", "dodge": "Space", "hide": "Ctrl", "attack": "Mouse1", "block": "Mouse2", "swap_weapon": ["MouseWheel", "X"], "skills": ["Q", "E", "R", "F"], "interact": "G", "light": "T", "items": ["1", "2", "3", "4"], "menus": {"bag": "Tab", "equipment": "U", "status": "P", "skills": "K", "journal": "J", "bestiary": "B", "map": "M"}, "settings": "Esc", "never_use": ["Alt"]}, "dodge": {"distance_m": 2.5, "seconds": 0.35, "invincible_seconds": 0.25, "cooldown": 0.8},
    "slots": ["hand_weapon", "back_weapon", "shield", "armor", "accessory"],
    "defense_cap": DEFENSE_CAP,
    "bags": [
        {"id": "bag_old",      "name_ko": "낡은 가방",   "name_en": "Old Satchel",       "capacity_kg": 40, "price": 0,   "where": "start"},
        {"id": "bag_leather",  "name_ko": "가죽 배낭",   "name_en": "Leather Pack",      "capacity_kg": 50, "price": 80,  "where": "6장 버들목 가죽 장인"},
        {"id": "bag_travel",   "name_ko": "여행 배낭",   "name_en": "Traveler's Pack",   "capacity_kg": 60, "price": 250, "where": "9장 리벤 상점"},
        {"id": "bag_explorer", "name_ko": "원정 배낭",   "name_en": "Expedition Pack",   "capacity_kg": 70, "price": 600, "where": "15장 이후 상점"},
    ],
    "bag": {"start": "bag_old", "upgrade_note_ko": "가방은 바꾸는 것 (장비 칸이 아니라 한도만 바뀐다). 산 가방이 바로 쓰이고 옛 가방은 사라진다. 무게 0",
            "capacity_kg": 40.0, "slow_start": 0.80, "slowest_speed_mult": 0.55, "full_blocks_pickup": True, "counts_equipped": True},
    "carry": {"hand_weapon": 1, "back_weapon": 1, "swap_seconds": 0.4},
    "hunger": {
        "start": 100, "max": 100,
        "drain_per_minute_active": 1.0, "drain_per_rest": 20,
        "starving_at_or_below": 10,
        "starving": {"rest_restores_energy": False, "move_speed_mult": 0.80, "attack_speed_mult": 0.80, "damage_mult": 0.80},
        "note_ko": "공복률은 높을수록 배부름. 10% 이하면 굶주림: 쉬어도 에너지가 차지 않고 이동·공격 속도·파괴력이 낮아진다",
        "hud": {"where": "under_hp_bar_bottom_left", "icon": "bread", "color": "amber",
                "low_at": 30, "low_color": "orange", "low_line_ko": "배가 좀 고프네.",
                "warn_at": 10, "warn_color": "red_blink", "warn_message_ko": "굶주림 — 무언가 먹어야 한다. (이동·공격 속도와 파괴력이 떨어짐)",
                "warn_where": "top_center", "warn_repeat_seconds": 60, "status_icon": "starving"},
        "empty": {"hp_drain_per_minute": 2},
        "stomach_growl": {"below": 10, "noise_m": {"day": 0, "night": 2}, "every_seconds": [20, 40]},
    },
    "carriage": {
        "stations": [
            {"id": "oakring", "ko": "오크링", "open_ch": 4, "order": 1},
            {"id": "willowford", "ko": "버들목", "open_ch": 6, "order": 2},
            {"id": "river_ferry", "ko": "강가 나루", "open_ch": 8, "order": 3, "ferry_to": "riven"},
            {"id": "riven", "ko": "물의 도시 리벤", "open_ch": 9, "order": 4, "hub": True},
            {"id": "grey_fortress", "ko": "회색 성채", "open_ch": 11, "order": 5, "open_after_flag": "fortress_reentry"},
            {"id": "refugee_village", "ko": "피난민 마을", "open_ch": 15, "order": 6},
            {"id": "hasl_again", "ko": "다시 하슬", "open_ch": 20, "order": 7}],
        "unlock": "visit_and_talk_to_driver",
        "fare_silver": {"near_1": 3, "mid_2": 6, "far_3plus": 10},
        "time": {"near_1": 0.25, "mid_2": 0.5, "far_3plus": "overnight_inn_arrive_morning"},
        "day_only": True, "night_option_ko": "여관에서 자고 내일 아침 첫 마차",
        "warn_if_arrive_after_dusk": True,
        "veil_stage2_fare_mult": 1.5,
        "blocked": ["ch11_escape", "ch18_after", "ch19", "ch20_before_recapture", "ch21"],
        "companions_ride_free": True,
        "ride_scene_seconds": 2.0,
        "note_ko": "이미 가 본 정류장끼리만. 거리 = 정류장 order 차이. 먼 길은 중간 역참 여관에서 자고 다음 날 아침 도착(여관값 포함)"
    },
    "prayer": {
        "ending_ko": "예수님 이름으로 기도합니다. 아멘.",
        "ending_en": "In Jesus' name I pray. Amen.",
        "ending_en_group": "In Jesus' name we pray. Amen.",
        "rule_ko": "모든 기도 대사(쉼터, 컷신, 퀘스트, 사제, 기술 외침)의 마지막 줄. 반드시 붙인다",
        "anim": "pray"
    },
    "experience": {
        "note_ko": "레벨제(2026-12-04). 경험치가 차면 레벨이 오르고 SP 선물상자 1개가 가방에 들어온다. 다음 레벨까지 필요한 경험치는 50에서 시작해 레벨마다 15씩 늘어난다. 최대 30레벨. 원할 때 열면 S~D 등급으로 능력치 포인트(20~5)가 나오고, 원하는 능력에 직접 나눠 준다. 1포인트 = 고유 +1%",
        "xp_by_tier": {"veil": 5, "beast": 8, "thrall": 15, "spirit": 12, "human": 8, "boss": 100}, "xp_per_down": 1,
        "gauge": {"first": 50, "increase_per_fill": 15},
        "level": {"start": 1, "max": 30, "xp_to_next": "50 + 15 * (level - 1)", "total_xp_to_max": 7540, "on_level_up": {"anim": "jump_happy", "sp_box": 1, "toast_ko": "레벨 {n}!", "sound": "level_up"}, "at_max_ko": "30레벨이 되면 경험치 줄이 가득 찬 채 멈추고, 더는 상자가 나오지 않는다"},
        "sp_box": {
            "item_id": "sp_box", "name_ko": "SP 선물상자", "name_en": "SP Gift Box", "weight": 0, "stack": True, "sell": False,
            "on_gain": {"no_pause": True, "toast_ko": "SP 선물상자를 얻었다 (가방)", "sound": "soft_chime"},
            "hud": {"gauge_end_icon": "SP 글자가 쓰인 작은 선물상자, 경험치 줄 오른쪽 끝", "twinkle_from": 0.90, "twinkle_period_s": 0.8,
                    "on_fill": ["icon_pop_and_sparkle_0.2s", "fly_arc_to_bag_button_0.5s", "bag_button_bounce", "badge_plus_one"],
                    "new_icon_fades_in_at_gauge_end": True, "bag_new_tag": True},
            "open_from": ["bag_tab", "status_tab"], "open_all_button": True, "open_anim_seconds": 1.2,
            "result_decided_on_open": True, "note_ko": "등급은 상자를 여는 순간 정해진다. 열지 않은 상자는 등급이 없으니, 열기 전에 불러오기를 해도 불이익이 없다. 불운 보정 횟수(연속 C·D)는 저장 파일에 함께 남는다",
            "grades": [
                {"id": "S", "points": 20, "weight": 5},
                {"id": "A", "points": 15, "weight": 15},
                {"id": "B", "points": 10, "weight": 35},
                {"id": "C", "points": 7,  "weight": 30},
                {"id": "D", "points": 5,  "weight": 15},
            ],
            "expected_points": 9.6,
            "pity": {"after_d_or_c_in_row": 3, "guarantee_at_least": "B"},
            "pity_counter_saved": True,
        },
        "stats": {
            "damage":       {"ko": "파괴력",   "per_point": 0.01, "effect_ko": "무기 공격력 × 고유%"},
            "attack_speed": {"ko": "공격속도", "per_point": 0.01, "effect_ko": "무기 공격 간격 ÷ 고유% (가장 빨라도 0.2초)"},
            "evasion":      {"ko": "회피율",   "per_point": 0.01, "effect_ko": "기본 5% × 고유% (총합 최대 25%)"},
            "defense":      {"ko": "방어력",   "per_point": 0.01, "effect_ko": "갑옷 방어 × 고유% (총합 최대 75%)"},
            "vitality":     {"ko": "체력",     "per_point": 0.01, "effect_ko": "에너지(HP) 최대치 × 고유%"},
            "breath":       {"ko": "숨",       "per_point": 0.01, "effect_ko": "숨 참기 8초 × 고유% (최대 16초)"},
        },
        "own_stat_start": 1.00, "own_stat_max": 2.00, "max_points_per_stat": 100, "display": "points (예: 파괴력 24P). 효과는 1P = +1% (마우스를 올리면 '공격력 +24%')",
        "spend": {"where": "status_tab_anytime", "confirm_button": True, "unconfirmed_can_undo": True, "bank_unspent": True,
                  "notify_ko": "능력치 포인트 +{n} — 상태에서 나눠 주세요", "hud_mark": "status_new_tag_until_spent"},
        "respec": {"where": "church_priest", "cost_copper": 100, "cost_increase_copper": 50, "note_ko": "교회 사제에게 헌금하고 기도하면 포인트를 모두 돌려받는다. 할 때마다 5은화씩 비싸진다"},
        "builds_ko": {"싸움꾼": "파괴력·체력", "날쌘 검": "공격속도·회피율", "버티는 자": "방어력·체력", "그림자": "숨·회피율"},
        "fill_lines_ko": ["이제 좀 손에 익는다.", "몸이 먼저 움직인다.", "망자의 움직임이 읽힌다.", "이제 겁나지 않아."],
    },
    "status": {
        "note_ko": "상태창은 고유(포인트) / 장비 / 총합 세 줄. 총합 = 장비 값 × 고유 %",
        "base_evasion": 0.05,
        "total_caps": {"defense": 0.75, "evasion": 0.25, "attack_interval_min": 0.20},
    },
    "prompts": {
        "note_ko": "단축키를 몰라도 알 수 있게: 할 수 있는 것 가까이 가면 머리 위에 키 모양 안내, HUD 버튼에 마우스를 올리면 이름과 키",
        "world": {
            "hide_spot":  {"key": "Ctrl", "label_ko": "숨기",       "range_m": 1.2},
            "gear":       {"key": "G", "label_ko": "줍기",       "range_m": 1.2},
            "grave":      {"key": "G", "label_ko": "파기",       "range_m": 1.2},
            "chest":      {"key": "G", "label_ko": "열기",       "range_m": 1.2},
            "plank_src":  {"key": "G", "label_ko": "판자 뜯기",  "range_m": 1.2},
            "cross":      {"key": "G", "label_ko": "기도",       "range_m": 1.5, "anim": "pray"},
            "npc":        {"key": "G", "label_ko": "말 걸기",    "range_m": 1.5},
            "campfire":   {"key": "G", "label_ko": "모닥불",     "range_m": 2.0},
        },
        "look": "작은 키 모양 상자 [G] + 글자, 대상 머리 위에 살짝 위아래로 흔들림. 가장 가까운 하나만",
        "hide_when": ["enemy_chasing_hide_labels_keep_keys", "cutscene", "menu_open"],
        "mouse": {"hover_outline": True, "click_to_interact_in_range": True, "out_of_range_hint_ko": "더 가까이 가야 한다",
                  "cursor_changes": {"pickup": "hand", "talk": "speech", "dig": "shovel"}},
        "hud_tooltips": {"light": "빛 [T]", "quick": "아이템 [1~4]", "bag": "가방 [Tab]", "xp": "경험치 — 가득 차면 SP 선물상자",
                         "hunger": "공복률", "hp": "에너지", "time": "해 지기까지"},
        "setting": {"id": "show_key_prompts", "default": True, "label_ko": "행동 안내 보이기"},
    },
    "pickup": {
        "auto": ["coin_silver", "food", "material", "quest_item"],
        "prompt": ["weapon", "shield", "armor", "accessory"],
        "ground_look": {"light_items": "real_icon_32px", "gear": "silhouette_bundle_by_slot"},
        "gear_prompt_shows": ["name", "weight", "appraised_or_not", "bag_fill"],
        "containers": "list_window_auto_takes_light_items",
        "glow": {"holy": "white", "unique": "gold", "quest": "sky_blue"},
        "toast_seconds": 1.5,
        "full_bag_blocks_auto_pickup_except": ["coin_silver", "quest_item"],
        "coins": {"auto_on_touch": True, "magnet_m": 0.8, "fly_seconds": 0.25},
        "pet_fetch": {
            "note_ko": "발리나 잉크가 함께 있으면 주변 동전이 그 동물 쪽으로 날아가 물려 들어오듯 모인다",
            "barley": {"radius_m": 4.0, "takes": ["coin", "material"], "line_ko": "발리가 물어 왔다!"},
            "ink":    {"radius_m": 3.0, "takes": ["coin"], "line_ko": "잉크가 앞발로 끌어왔다"},
            "flow": "item_flies_to_pet_0.3s -> pet_hop -> into_bag_toast",
            "not_while": ["pet_downed", "pet_in_combat"],
        },
    },
    "shop": {"buy_back_rate": 0.30, "unique_warn": True, "currency": CURRENCY, "never_traded": ["mithril", "holy_mithril", "unique"],
             "services_copper": {"appraise": 5, "ferry_ch8": 150, "inn": "see lodging.json", "bram_fees": "see forge.json"}},
    "time": {
        "phases": ["day", "night"], "day_minutes": 40, "night_minutes": 30, "sky_transition_minutes": 1, "dusk_warning_before_night_minutes": 2,
        "sleep_at_shelter_at_night": "skip_to_morning",
        "pauses_in": ["dialogue", "menu", "cutscene"],
        "hud": {"time_widget": "mountain_sky_top_right", "size_px": [64, 28], "no_numbers": True, "sun_path": "rise_left_mountain_set_right_mountain", "moon_path": "same_arc_purple_moon",
                "sky_colors": {"morning": "pale_blue", "day_end": "red_with_small_bell", "night": "dark_purple_stars", "night_end": "ridge_turns_blue"},
                "dungeon": "dim_inside_stone_frame", "veil_stage2": "sun_tinted_purple", "final_chapter_timer": True}, "dusk_warning_line_ko": "해가 진다. 쉼터로 가야 해.",
        "shelter_rest_options": ["until_morning", "until_night"],
        "music": {"day": "region_day_theme", "day_last_2min": "slow_low_with_church_bell", "night": "minimal_wind_heartbeat", "shelter": "warm_theme", "combat": "layered_drums"},
    },
    # 밤·어두운 던전: 테오 중심 동그란 시야, 가장자리 그라데이션. 빛이 없으면 흑백, 빛 칸에 빛을 달면 컬러 + 더 넓게
    "night_vision": {"no_light": {"radius_m": 3.0, "color": False}, "edge_fade_m": 1.5, "outside": "black", "day": "full_color",
                     "applies_to": ["night", "dark_dungeon"]},
    "light_slot": {"key": "T", "toggle": True, "held_in_hand": False, "worn_at": "belt", "auto_refill_from_bag": True,
                   "lit_reveals_when_hiding": True,
                   "items": {
                       "torch":       {"radius_m": 5.0, "color": True, "attracts_undead_m": 10, "burn_minutes": 8,  "fuel": None},
                       "miner_lamp":  {"radius_m": 6.0, "color": True, "attracts_undead_m": 8,  "burn_minutes": 15, "fuel": "lamp_oil"},
                       "lantern":     {"radius_m": 7.0, "color": True, "attracts_undead_m": 9,  "burn_minutes": 15, "fuel": "lamp_oil"}}},
    "item_bar": {"position": "bottom_center", "slots": ["light", "quick_1", "quick_2", "quick_3", "quick_4"],
                 "bag_button": {"moved_to": "menu_bar", "key": "Tab", "opens": "bag_tab", "badge": "new_tag", "shows_fill_percent": True,
                                "fill_colors": {"normal": "white", "from_80": "yellow", "at_100": "red_blink"}, "icon_changes_with_bag": True},
                 "quick_accepts": ["food", "herb_cure", "holy_water"], "breath_gauge": "above_bar_while_holding",
                 "xp_gauge": "thin_line_above_bar", "xp_gauge_end_icon": "sp_box_small", "boss_hp_bar": "top_center", "time_widget": "top_right", "status_box": "bottom_left_corner (얼굴, 이름, 에너지 빨간 바, 공복률 바)", "top_left": "empty (화면을 넓게)", "settings_button": "top_right_after_time_widget", "edit_in": "bag_tab"},
    "skill_bar": {
        "note_ko": "화면 왼쪽 아래, 테오의 상태 바로 오른쪽에 기술 칸 4개. 칸 위에 단축키 글자. 클릭해도 쓴다",
        "slots": 4, "keys": ["Q", "E", "R", "F"], "position": "bottom_left_after_status_box", "slot_px": 64,
        "shows": ["key_label_on_top", "cooldown_dial", "disabled_gray_when_weapon_mismatch", "holy_water_count_for_prayer"],
        "assign": {"where": "window_tab:skills", "drag_and_drop": True, "click_swap": "기술을 클릭한 뒤 칸을 클릭 (또는 칸끼리 클릭해 맞바꾸기)",
                   "right_click_slot_clears": True, "change_anytime_window_open": True},
        "resource": "cooldown_only (기도는 성수 1개)",
        "naming_ko": "기술 이름은 설명 없이도 알 수 있게 쉬운 말로 (연속 베기, 세게 베기, 막 휘두르기)",
    },
    "hide_out": {
        "note_ko": "수색 버티기: 잠입 퀘스트 중 들키지 않은 채 정해진 시간 동안 숨어서 수색을 버티면 적이 흩어지고 길이 열린다",
        "used_in": {"M03": {"seconds": 40, "searchers": 3, "place_ko": "방앗간 헛간 (핍을 빼내기 전)"},
                    "M10": {"seconds": 60, "searchers": 4, "place_ko": "산적 야영지 (상인을 빼내기 전)"},
                    "M19": {"seconds": 90, "searchers": 6, "place_ko": "북쪽 가도 검문소 (부하 병사 순찰)"}},
        "searchers_carry": "lantern_cone (등불 부채꼴 4m, 천천히 좌우로 훑음)",
        "breath_rule": "숨 게이지 8초 + 숨 포인트. 등불이 지나간 뒤 잠깐 일어나 숨을 고르고 다른 숨을 곳으로 옮기며 버틴다 (숨 0P로도 깰 수 있게 설계, 숨을 올리면 쉬워짐)",
        "hud": {"timer_top_center": "등불 아이콘 + 남은 시간 (수색 0:40)", "searcher_cone_visible": True},
        "caught": "들키면 붉은 눈 → 그 구역 처음으로 (체크포인트), 또는 싸워서 뚫기 (어렵게)",
        "success_line_ko": {"M03": "망자들이 흩어졌다. 지금이다.", "M10": "산적들이 불가로 돌아갔다. 지금이다.", "M19": "순찰이 지나갔다. 지금이다."},
        "xp_bonus": 40,
    },
    "auto_combat": {
        "note_ko": "Z 한 번: 자동 공격 / 두 번: 자동 공격 + 자동 기술 / 세 번: 수동. 기술 칸 왼쪽의 작은 버튼으로도 바꾼다",
        "key": "Z", "cycle": ["manual", "auto_attack", "auto_attack_and_skills"],
        "hud_button": {"position": "left_of_skill_bar", "labels_ko": {"manual": "수동", "auto_attack": "자동", "auto_attack_and_skills": "자동+기술"}, "tooltip_ko": "자동 전투 [Z]"},
        "click_enemy_still_works": True,
        "auto_attack": {"targets": "nearest_enemy_in_weapon_reach_plus_m", "reach_plus_m": 1.0, "moves_player": False, "note_ko": "이동은 늘 플레이어가 한다. 무기가 닿는 적만 자동으로 친다"},
        "auto_skills": {"use_when_off_cooldown": True, "area_skills_need_enemies": 2, "skip_costly": ["sk_prayer_light", "sk_snare"], "per_skill_toggle_in_skills_tab": True},
        "pauses_when": ["hiding", "sprinting", "blocking", "dodging", "dialogue", "menu_open", "carrying_person"],
        "never_breaks_stealth": "숨어 있을 때와 아직 들키지 않은 적에게는 자동으로 치지 않는다 (먼저 치면 들킨다)",
        "default": "manual", "remember_choice": True,
    },
    "skills": {
        "unlock": {"rule_ko": "기술은 스킬서나 수련 없이, 그 능력치에 넣은 포인트가 조건에 닿으면 저절로 풀린다. 화면에는 %가 아니라 포인트(P)로 보여 준다",
                   "on_unlock": {"toast_ko": "새 기술: {name} — 기술 탭에서 칸에 넣으세요", "skills_button_new_tag": True, "sound": "soft_chime"},
                   "mastery": "조건 +30포인트에서 숙련 2, +60포인트에서 숙련 3 (최대 100포인트). 숙련마다 위력 +15% 또는 대기 -10%",
                   "below_requirement": "능력치를 다시 나눠(교회) 조건 아래로 내려가면 그 기술은 회색으로 잠긴다",
                   "show_everywhere": {"status_tab": "능력치마다 0~100P 막대에 기술 아이콘을 조건 자리에 꽂아 둔다 (안 풀림 = 흐림, 풀림 = 밝게, 숙련 2·3 자리는 작은 점)",
                                       "preview_on_plus": "[+]로 미리 올리면 '확정하면 새 기술: 연속 베기'를 보여 준다",
                                       "skills_tab": "안 풀린 기술도 모두 보이고 '공격속도 20P에서 풀림 (지금 12P)'",
                                       "hover": "아이콘에 마우스를 올리면 기술 설명, 쓰려면 필요한 것, 쿨타임"}},
        "list": [
            {"id": "sk_combo",        "ko": "연속 베기",     "needs": ["sword_1h", "axe_1h", "mace"], "cooldown": 6, "unlock": {"stat": "attack_speed", "points": 20}, "desc_ko": "빠르게 세 번 벤다. 마지막 한 번은 ×1.5"},
            {"id": "sk_whirl",        "ko": "막 휘두르기",   "needs": ["sword_1h", "greatsword", "axe_2h"], "cooldown": 10, "unlock": {"stat": "attack_speed", "points": 40}, "desc_ko": "제자리에서 한 바퀴 크게 휘두른다, 둘레 1.8m"},
            {"id": "sk_cleave_armor", "ko": "내려찍기",   "needs": ["axe_1h", "axe_2h"], "cooldown": 8,  "unlock": {"stat": "damage", "points": 40}, "desc_ko": "내려찍어 8초 동안 그 적의 방어·방패를 없앤다"},
            {"id": "sk_quake",        "ko": "땅 내려치기",     "needs": ["mace", "warhammer"], "cooldown": 12, "unlock": {"stat": "vitality", "points": 30}, "desc_ko": "둘레 2.5m 넘어뜨리기. 해골에 두 배"},
            {"id": "sk_charge_slash", "ko": "세게 베기",  "needs": ["greatsword", "axe_2h"], "cooldown": 9, "unlock": {"stat": "damage", "points": 20}, "desc_ko": "누르고 있다 놓기. 최대 1.5초, 최대 피해 ×2.5"},
            {"id": "sk_reap",         "ko": "다리 걸기",        "needs": "farm_tool",         "cooldown": 5,  "unlock": "start", "desc_ko": "다리를 걸어 넘어뜨린다. 첫 기술"},
            {"id": "sk_shield_bash",  "ko": "방패 밀치기",   "needs": "shield",            "cooldown": 6,  "unlock": {"stat": "defense", "points": 15}, "desc_ko": "밀치고 1초 기절"},
            {"id": "sk_parry",        "ko": "받아치기",      "needs": "shield",            "cooldown": 4,  "unlock": {"stat": "defense", "points": 35}, "desc_ko": "0.3초 안에 막으면 적이 비틀거리고 반격 ×2"},
            {"id": "sk_prayer_light", "ko": "기도의 빛",     "needs": "holy_water",        "cooldown": 20, "unlock": {"stat": "breath", "points": 30}, "cost": {"holy_water": 1}, "desc_ko": "둘레 4m 망자를 밀어내고 5초 동안 일어나지 못하게", "shout_ko": "주여, 지켜 주소서! 예수님 이름으로 기도합니다. 아멘.", "shout_en": "Lord, protect us! In Jesus' name I pray. Amen."},
            {"id": "sk_throw",        "ko": "던지기",        "needs": "weapon_in_hand",    "cooldown": 3,  "unlock": {"stat": "evasion", "points": 10},
             "desc_ko": "손에 든 무기가 빙글빙글 돌며 날아가 앞의 첫 적을 친다. 칼날 무기는 적에게 박혀 그 적을 쓰러뜨리면 떨어지고, 둔기는 맞고 그 자리에 떨어진다. 못 맞히면 끝에서 바닥에 박힌다",
             "range_m": {"one_hand": 8, "two_hand": 5, "farm_tool": 7},
             "damage_mult": {"axe_1h": 1.3, "sword_1h": 1.0, "mace": 1.2, "greatsword": 1.5, "axe_2h": 1.5, "warhammer": 1.4, "farm_tool": 0.9},
             "after_throw": {"has_back_weapon": "등의 무기를 바로 손에 든다 (0.4초)", "no_other_weapon": "맨손으로 싸운다 (공격력 3, 0.5초, 밤의 망자는 넘어뜨리기만)"},
             "flight": {"spins": True, "stops_at_first_enemy": True},
             "on_hit": {"blade_sticks_in_enemy": ["sword_1h", "axe_1h", "greatsword", "axe_2h", "farm_tool"], "blunt_drops_at_feet": ["mace", "warhammer"], "stuck_drops_when": ["enemy_dies", "enemy_knocked_down", "after_20s"], "stuck_marker": "박힌 적 머리 위에 내 무기 아이콘"},
             "on_miss": "stick_in_ground_at_max_range",
             "retrieve": {"walk_over_auto_pickup": True, "marker": "떨어진 무기가 은은하게 빛나고, 화면 밖이면 가장자리에 화살표", "weight_counts_while_thrown": False},
             "holy_counts": True, "noise_at_landing_m": {"day": 3, "night": 6}, "lure_ko": "들키지 않았을 때 빈 곳에 던지면 쇠 부딪히는 소리로 망자를 꾀어낼 수 있다 — 대신 무기를 되찾으러 가야 한다",
             "auto_use": "auto 모드에서는 쓰지 않는다 (무기를 잃을 수 있어서)"},
            {"id": "sk_snare",        "ko": "덫 놓기",       "needs": None,                "cooldown": 15, "unlock": {"stat": "evasion", "points": 20}, "cost": {"plank": 1}, "desc_ko": "발밑에 덫. 밟은 적 3초 묶임"},
            {"id": "sk_whistle",      "ko": "휘파람",        "needs": "animal_companion",  "cooldown": 10, "unlock": "start", "desc_ko": "발리·잉크가 커서 쪽 적에게 달려들거나 숨은 것을 찾는다"},
            {"id": "sk_holy_edge",    "ko": "성스러운 칼날", "needs": "holy_weapon",       "cooldown": 15, "unlock": {"stat": "damage", "points": 60}, "desc_ko": "8초 동안 신성력 +0.3"},
        ],
    },
    "menu_bar": {
        "note_ko": "화면 오른쪽 아래 작은 그림 버튼 줄. 클릭해도, 단축키를 눌러도 열린다. 마우스를 올리면 이름과 키",
        "position": "bottom_right", "button_px": 40, "gap_px": 4,
        "buttons": [
            {"id": "bag",       "ko": "가방",      "key": "Tab", "opens": "window_tab:bag",       "extra": ["fill_percent", "new_tag"]},
            {"id": "equipment", "ko": "장비",      "key": "U",   "opens": "window_tab:equipment"},
            {"id": "status",    "ko": "상태",      "key": "P",   "opens": "window_tab:status",    "extra": ["new_tag"]},
            {"id": "skills",    "ko": "기술",      "key": "K",   "opens": "window_tab:skills",    "extra": ["new_tag"]},
            {"id": "journal",   "ko": "수첩",      "key": "J",   "opens": "window_tab:journal",   "extra": ["new_tag"]},
            {"id": "bestiary",  "ko": "망자 도감", "key": "B",   "opens": "window_tab:bestiary",  "extra": ["new_tag"]},
            {"id": "map",       "ko": "지도",      "key": "M",   "opens": "map_screen"},
        ],
        "window": {"one_window_six_tabs": ["equipment", "bag", "status", "skills", "journal", "bestiary"], "tab_labels_show_keys": True,
                   "same_key_closes": True, "esc_closes": True, "pauses_game": True},
        "new_tag": {
            "note_ko": "확인 안 한 새 것이 있으면 버튼 귀퉁이에 작은 NEW 글자. 개수는 세지 않는다",
            "text": "NEW", "color": "gold", "anim": "soft_pulse",
            "triggers": {
                "bag": ["sp_box", "quest_reward", "new_item_kind", "bram_order_ready", "appraised_gear"],
                "status": ["unspent_points"],
                "journal": ["quest_new_or_updated", "bram_news", "clue", "letter_piece"],
                "bestiary": ["first_meet_enemy", "new_weakness_learned"],
            },
            "item_level": "가방·수첩·도감 안의 새 칸에도 작은 NEW. 마우스를 올리거나 그 탭을 닫으면 지워진다",
            "button_clears_when": "all_new_items_in_tab_seen",
            "status_clears_when": "points_spent_to_zero",
            "toast_on_gain": True,
        },
        "esc_order": ["close_open_window", "clear_attack_target", "open_pause_menu"],
        "pause_menu": ["계속하기", "환경 설정", "이야기", "저장하고 끄기", "시작 화면으로", "게임 끝내기"],
        "settings_button": {"position": "top_right_after_time_widget", "icon": "gear", "key": "Esc", "tooltip_ko": "설정 [Esc]", "opens": "pause_menu", "button_px": 40},
        "settings_items": {"소리": ["배경음", "효과음", "목소리·환경음"], "화면": ["창/전체 화면", "화면 흔들림 켜기/끄기", "밝기"],
                           "조작": ["키 바꾸기", "조작 안내 그림", "행동 안내 보이기"], "언어": ["한국어", "English"]},
        "quit_rules_ko": "저장하고 끄기 = 지금 자리 중단 저장(불러오면 지워짐). 게임 끝내기 = 확인 창 '마지막 이야기 나누기 이후 진행은 사라집니다'",
        "pause_window": {"opens_as": "화면 가운데 새 창 (게임 멈춤, 뒤 화면은 어둡게)", "items_only_in_window": True, "first_focus": "계속하기",
                         "close_with": ["Esc", "계속하기", "창 밖 클릭"],
                         "confirm": {"저장하고 끄기": "지금 이 자리를 저장하고 끝낼까요?",
                                     "시작 화면으로": "마지막 이야기 나누기 이후의 진행은 사라집니다. 시작 화면으로 갈까요?",
                                     "게임 끝내기": "마지막 이야기 나누기 이후의 진행은 사라집니다. 게임을 끝낼까요?"},
                         "confirm_default": "취소", "confirm_enter_does_not_accept": True, "confirm_esc_cancels": True,
                         "danger_buttons_apart": "시작 화면으로·게임 끝내기는 아래쪽에 띄워 놓고 붉은 글씨",
                         "open_delay_in_combat_s": 0.0},
        "tooltip": {"delay_s": 0.3, "format_ko": "{ko} [{key}]"},
        "rebind": {"in_settings": True, "reserved": ["W", "A", "S", "D", "Space", "Mouse1", "Mouse2"]},
    },
    "noise_m": {
        "walk":        {"day": 1.0, "night": 5.0},
        "sprint":      {"day": 3.0, "night": 8.0},
        "hidden":      {"day": 0.0, "night": 0.0, "note": "숨을 곳 뒤에 앉으면 저절로 숨을 참는다"},
        "dodge":       {"day": 3.0, "night": 6.0},
        "attack_block":{"day": 4.0, "night": 8.0},
        "breathing_still": {"day": 0.0, "night": 1.5},
        "holding_breath":  {"day": 0.0, "night": 0.0},
        "gasp":        {"day": 2.0, "night": 4.0},
        "armor_mult":  {"armor_cloth": 1.0, "armor_leather": 1.0, "armor_cowhide": 1.0, "armor_boar": 1.0, "armor_wolf": 1.0, "armor_mutant": 1.0, "armor_holy": 0.9},
    },
    "breath": {"hold_seconds": 8.0, "recover_seconds": 4.0, "auto_when_hidden": True, "key": None,
               "on_empty": {"force_stand": True, "gasp": True, "nearby_undead_alerted_m": 6, "note_ko": "숨이 다하면 무조건 일어나 헉헉 → 근처 망자가 알아챈다 → 도망쳐야 한다"}},
    "crouch": {"key": "Ctrl", "only_at_hiding_spot": True, "toggle": True, "stand_on_move": True, "no_attack_or_block": True, "shape_size_mult": 0.5,
               "note_ko": "숨을 곳 옆에서 Ctrl → 앉아 숨고 저절로 숨을 참는다. 다시 Ctrl이나 움직이면 조용히 일어선다"},
    "hiding": {
        "rule_ko": "망자는 움직이는 흐릿한 형체와 소리로만 알아챈다. 사물 뒤에서 가만히 있고 소리를 내지 않으면 들키지 않는다 (밤에는 숨까지 참아야)",
        "crouch_spots": ["bush", "haystack", "barrel", "cart_under", "wardrobe", "low_wall"],
        "cover_spots": ["wall", "pillar", "tree", "crate"],
        "torch_lit_reveals": True,
        "awareness_icons": {"suspicious": "half_open_yellow_eye", "alerted": "red_eye"},
        "alerted_look": {"note_ko": "알아챈 망자·짐승은 몸에서 눈이 붉게 빛나고 보라 기운이 피어오른다. 그림은 평소 모습만 그리고 나머지는 코드로",
                         "eye_glow_layer": "프레임마다 눈 위치에 붉은 점 2개 (따로 그린 겹침 그림, 흑백 시야 셰이더 위에 그려 밤에도 빨갛게 보임)",
                         "body_tint": "셰이더로 어둡게 + 보라 그늘 (0.3초에 걸쳐)", "aura": "보라 연기 파티클 (몸 둘레, 위로)",
                         "eye_light": "작은 PointLight2D 붉은빛 (반경 0.5m)", "calm_down_s": 1.0},
    },
    "save": {
        "manual": {"where": "shelter_talk", "slots": 3, "auto_to_current_slot": True, "copy_to_other_slot": True},
        "checkpoints": ["dungeon_entrance", "between_dungeon_floors", "before_boss_door"],
        "respawn": "last_checkpoint_or_shelter", "death_penalty": None,
        "suspend": {"anywhere_from_menu": True, "deleted_on_load": True},
        "lock_random_on_gain": ["sp_box_grade", "gear_quality"],
        "file": "user://save_<slot>.json", "suspend_file": "user://suspend.json",
    },
    "hunting_grounds": {
        "note_ko": "빈민가: 은화 없이 묻힌 사람이 많아 망자가 자주 나오는 경험치 사냥터. 레벨은 없고 경험치 게이지·슬롯만",
        "places": [{"id": "riven_slum", "name_ko": "리벤 빈민가", "from_chapter": 9}, {"id": "refugee_slum", "name_ko": "피난민 마을 바깥 빈민촌", "from_chapter": 15}],
        "respawn": "next_day", "bodies": ["adult_male", "adult_female"],
        "day": {"count": [4, 6], "xp_mult": 1.0}, "night": {"count": [8, 12], "xp_mult": 1.5, "revive_unless_holy": True},
        "silver_chance": 0.03, "heirloom_chance": 0.01,
        "outbreak": {"note_ko": "빈민가 습격: 주민들이 교회에서 성문(리벤은 다리)까지 탈출하는 동안 일행이 길목을 막고 버틴다",
                     "first_as_quest": {"riven_slum": "S29", "refugee_slum": "S30"}, "repeat_every_days": [2, 3],
                     "announced_by": "bram_news_rumor", "undead_mult": 2.0, "residents": [12, 20],
                     "goal": "hold_chokepoints_while_residents_escape", "chokepoints": [2, 3], "whole_party_joins": True,
                     "assign_before_start": True, "theo_free_to_move": True, "chokepoint_hp_bar": True,
                     "companion_roles": {"sera": "holds_longest", "pip": "heals_and_slows", "bari": "warns_next_wave", "ink": "finds_lost_residents", "bram": "leads_the_column_no_fight"},
                     "reward": {"xp_per_escaped": 10, "all_escaped_bonus_xp": 80, "items": ["food", "herb_cure"], "coins_chance": 0.3},
                     "skip_penalty": None},
    },
    "camp": {
        "note_ko": "노숙: 십자가 없는 임시 야영지. 쉼터가 없는 긴 길(7장 어둠숲, 10장 망루, 19장 가도)에서 밤을 버틴다",
        "chapters": [7, 10, 19], "talk_and_save": True, "sleep_skip_to_morning": False,
        "goal": "keep_fire_and_slay_until_dawn", "fire_draws_monsters": True,
        "keep_fire": True, "firewood_per_wave": 1, "barricade_from": "plank", "barricade_gaps": [3, 4], "waves": [3, 4],
        "fire_out_effect": "night_vision_only_and_party_in_danger", "xp": "per_kill_plus_dawn_bonus", "dawn_bonus_xp": 50,
        "tip_ko": "밤에 쓰러뜨린 망자는 성물이 아니면 다시 일어나니, 5장에서 얻은 빛바랜 성수 강철검으로 마무리한다",
        "ends_at": "dawn",
    },
    "shelter_menu": {"key": "G (모닥불 앞)", "items": ["talk", "sleep", "load"], "bram_and_companions": "walk_up_and_press_G",
                     "sleep_without_talk_asks": True},
    "shelter_talk": {"once_per_day": True, "repeat_same_day": "save_only", "skippable": True, "eat_one_food": True, "no_food_ok": True,
                     "lines": [2, 4], "uses": "GameState.today_log",
                     "bram_news": {"max_lines": 3, "priority": ["main_quest_progress", "missable_warning", "next_main_path", "rumor"],
                                   "rumor_per_day": 1, "rumor_marks_map": True, "logged_in_journal": True,
                                   "when_bram_absent": "present_companion_tells",
                                   "note_ko": "브람은 낮에 쉼터 근처 생존자·나그네·교회 사람에게 소식을 모으고, 밤에는 맡긴 물건을 만든다"}, "companion_story_chance": 0.25,
                     "unique_lines_for": "main_quests", "template_ko": "오늘은 {quest}를 했구나", "inn_variant": "table_scene_meal_included"},
    "days": {"advance_on": "shelter_rest", "note_ko": "하루는 쉼터에서 쉴 때만 지나간다"},
    "rest": {"shelter": "full", "camp_per_second": 2, "camp_noise_radius_m": 6, "camp_light_radius_m": 6},
}

# ---------------------------------------------------------------- 적 (부류와 장소)
# tier: veil 장막 망자 / beast 변이 짐승 / thrall 직속 부하 / spirit 망령 / human 사람 / boss
# bite: 무는 힘. 가죽 갑옷이 막지만 막을 때마다 갑옷 내구도가 bite × 5 닳는다 (찢어진 갑옷은 못 막음). 망령·사람은 물지 않음(0)
# day_weakness: 낮에 속도·공격력에 곱함. 사람은 1.0(낮밤 같음)
# holy_only: 성물(holy_power>0)이 아니면 피해를 줄 수 없음 (망령)
# places: 나오는 장 번호
def E(id_, tier, name, hp, dmg, bite, sd, sn, dw, places, **kw):
    d = {"tier": tier, "name_ko": name, "hp": hp, "damage": dmg, "bite": bite,
         "speed_day_mps": sd, "speed_night_mps": sn, "day_weakness": dw, "places": places}
    d.update(kw); return id_, d

enemy_list = [
    # 장막 망자
    E("veil_farmer",    "veil", "농부 망자",        30, 10, 1, 1.0, 2.6, 0.6, [1, 2, 3, 20]),
    E("veil_villager",  "veil", "우는 망자",        25, 8,  1, 1.0, 2.6, 0.6, [1, 2, 4, 20], calls_others=True, note_ko="울음·신음으로 주변 망자를 부른다. 남녀 몸 모두 쓴다 (울음형은 성별 공식이 아니다)"),
    E("veil_old_grave", "veil", "묘지의 옛 망자",    35, 11, 1, 0.8, 2.2, 0.6, [1, 2], note_ko="오래된 무덤에서 일어남. 녹슨 무기를 들기도 함"),
    E("beast_dog",      "beast", "변이 들개",       18, 7,  1, 1.8, 3.6, 0.6, [1, 2], note_ko="짐승은 영이 없어 망자가 되지 않는다. 오염된 살을 먹고 변했다. 쓰러뜨리면 다시 일어나지 않는다"),
    E("veil_wheat",     "veil", "밀밭 망자",        30, 10, 1, 0.9, 2.4, 0.6, [3], ambush=True, note_ko="허수아비 사이에 서 있다가 다가오면 움직임"),
    E("veil_miller",    "veil", "방앗간 일꾼 망자",  40, 12, 1, 0.9, 2.4, 0.6, [3]),
    E("veil_drowned",   "veil", "물에 불은 망자",    45, 10, 1, 0.7, 2.0, 0.6, [4, 8], from_water=True),
    E("veil_digger",    "veil", "발굴꾼 망자",      40, 13, 1, 0.9, 2.4, 0.6, [5], weapon="pickaxe"),
    E("veil_bronze",    "veil", "청동기 전사 망자",  60, 16, 1, 0.9, 2.4, 0.6, [5, 21], shield_front=True, note_ko="청동 검과 방패"),
    E("veil_hunter",    "veil", "사냥꾼 망자",      35, 9,  1, 1.0, 2.6, 0.6, [7], ranged="bow", note_ko="활을 쏘는 망자. 화살은 막기로 막는다"),
    E("veil_sewer",     "veil", "하수도 망자",      35, 11, 1, 1.0, 2.6, 0.6, [9]),
    E("veil_soldier",   "veil", "병사 망자",        45, 13, 1, 1.0, 2.6, 0.6, [11], shield_front=True),
    E("veil_knight",    "veil", "기사 망자",        60, 15, 1, 0.9, 2.2, 0.6, [11], armored=True),
    E("veil_miner",     "veil", "광부 망자",        45, 14, 1, 0.9, 2.4, 0.6, [12], weapon="pickaxe"),
    E("veil_blast_miner","veil", "화약 광부 망자",  25, 30, 1, 1.2, 2.8, 0.6, [12], explodes=True, note_ko="가까이 와서 터진다. 멀리서 쓰러뜨려야 함. 가스에 불이 붙으면 위험"),
    E("veil_giant_miner","veil", "거대 광부",       120, 24, 1, 0.7, 1.8, 0.6, [12], knockback=True),
    E("veil_bog",       "veil", "늪 망자",          40, 12, 1, 0.8, 2.2, 0.6, [13], from_water=True),
    E("veil_monk",      "veil", "수도사 망자",      35, 10, 1, 1.0, 2.4, 0.6, [14], calls_others=True, note_ko="기도문을 웅얼거리는 소리로 주변 망자를 부른다"),
    E("veil_nun",       "veil", "수녀 망자",        30, 8,  1, 1.0, 2.4, 0.6, [14], note_ko="기도하던 자세 그대로 일어나 회랑을 천천히 돈다"),
    E("veil_priest",    "veil", "신부 망자",        40, 9,  1, 0.9, 2.2, 0.6, [14], raises_dead=True, note_ko="쓰러진 망자를 다시 일으킨다. 먼저 노린다"),
    E("veil_ghoul",     "veil", "구울",            40, 14, 2, 2.0, 3.8, 0.7, [16], note_ko="시체를 먹는 빠른 망자. 쓰러진 망자를 먹고 회복"),
    E("veil_skeleton",  "veil", "해골 병사",        35, 12, 1, 1.0, 2.4, 0.6, [16], resist_slash=True, note_ko="베기보다 메이스·워해머가 잘 듣는다"),
    E("veil_royal",     "veil", "왕실 망자",        40, 11, 1, 1.0, 2.6, 0.6, [16]),
    E("veil_apprentice","veil", "망자가 된 주술사 제자", 35, 14, 1, 1.0, 2.4, 0.6, [17], ranged="curse"),
    E("veil_neighbor",  "veil", "망자가 된 이웃",    45, 13, 1, 1.0, 2.6, 0.6, [19, 20]),
    # 변이 짐승
    E("beast_crow",  "beast", "변이 까마귀",  8,  4,  1, 3.0, 4.5, 0.8, [3, 10, 19], flying=True),
    E("beast_bat",   "beast", "변이 박쥐",    8,  4,  1, 3.0, 4.5, 0.8, [5, 12], flying=True),
    E("beast_boar",  "beast", "변이 멧돼지",  35, 14, 2, 1.6, 3.5, 0.8, [7], charge=True),
    E("beast_wolf_plain", "beast", "늑대",    22, 7,  1, 2.0, 2.4, 1.0, [6, 7, 10], pack=True, fears_fire=True, flees_below_hp=0.3, drops={"food_raw_meat": 1.0, "beast_hide": 0.6},
      note_ko="변하지 않은 보통 늑대. 낮에도 나온다. 불과 횃불을 무서워해 빛 안으로 잘 들어오지 않고, 많이 다치면 달아난다. 7장 노숙에서는 불빛 밖을 맴돈다. 고기와 가죽"),
    E("beast_wolf",  "beast", "변이 늑대",    25, 9,  2, 2.2, 4.0, 0.8, [7, 10], pack=True, fears_fire=False, red_eyes_always=True, drops={"beast_hide": 0.5},
      note_ko="오염된 살을 먹고 뒤틀린 늑대. 불을 무서워하지 않고 불빛을 보고 달려든다. 털 빠진 몸, 보라 종기, 늘 붉은 눈. 고기는 먹을 수 없다"),
    E("beast_rat",   "beast", "변이 쥐 떼",   6,  3,  1, 2.6, 3.6, 0.8, [9], swarm=True),
    E("bog_ooze",    "beast", "늪 진흙덩이",  25, 6,  0, 0.8, 1.8, 1.0, [13], sticky_slow=0.6, splits_into=2,
      note_ko="늪의 망령이 진흙을 부려 움직이는 덩어리. 진흙에는 영이 없어 다시 일어나지 않는다. 닿으면 2초 동안 60% 속도. 크게 베면 작은 덩이 둘로 갈라진다 (작은 덩이는 갈라지지 않음). 근처 망령을 먼저 쓰러뜨리면 모두 무너진다"),
    E("beast_toad",  "beast", "변이 두꺼비",  30, 9,  2, 1.2, 2.2, 0.8, [13], poison=True, ranged="spit"),
    # 직속 부하
    E("thrall_black_knight", "thrall", "검은 기사",   80, 20, 3, 1.2, 2.5, 0.85, [12], armored=True, smart=True),
    E("thrall_soldier",      "thrall", "부하 병사",   50, 15, 3, 1.3, 2.8, 0.85, [15, 18, 19, 20], shield_front=True, smart=True),
    E("thrall_knight",       "thrall", "부하 기사",   80, 20, 3, 1.2, 2.5, 0.85, [18], armored=True, smart=True),
    E("thrall_priest",       "thrall", "부하 사제",   40, 8,  3, 1.0, 2.2, 0.85, [18], raises_dead=True, smart=True),
    E("thrall_guard",        "thrall", "왕실 근위 망자", 90, 22, 3, 1.2, 2.4, 0.85, [18], armored=True, shield_front=True, smart=True),
    # 망령 (성물만 통함)
    E("spirit_bog",    "spirit", "늪의 망령",     30, 8, 0, 1.4, 2.4, 0.9, [13], holy_only=True, through_walls=True, drains=["energy", "hunger"]),
    E("spirit_wisp",   "spirit", "도깨비불",      10, 0, 0, 1.6, 2.0, 0.9, [13], holy_only=True, lures=True, note_ko="따라가면 독 늪으로 이끈다"),
    E("spirit_bell",   "spirit", "종지기 망령",   40, 10, 0, 1.2, 2.0, 0.9, [14], holy_only=True, through_walls=True),
    E("spirit_crypt",  "spirit", "묘지의 망령",   35, 10, 0, 1.4, 2.4, 0.9, [16], holy_only=True, through_walls=True, drains=["energy", "hunger"]),
    E("spirit_tower",  "spirit", "탑의 망령",     40, 12, 0, 1.4, 2.4, 0.9, [17], holy_only=True, through_walls=True),
    E("spirit_ruin",   "spirit", "유적의 망령",   45, 14, 0, 1.4, 2.4, 0.9, [21], holy_only=True, through_walls=True),
    # 사람
    E("human_looter",    "human", "약탈자",       40, 10, 0, 1.6, 1.6, 1.0, [4, 15], drops_copper=[5, 20]),
    E("human_river_thief","human", "나루 강도",   40, 11, 0, 1.6, 1.6, 1.0, [8], drops_copper=[5, 20]),
    E("human_bandit",    "human", "산적",         50, 13, 0, 1.6, 1.6, 1.0, [10], drops_copper=[10, 30]),
    E("human_bandit_archer","human", "산적 궁수", 35, 9,  0, 1.6, 1.6, 1.0, [10], ranged="bow", drops_copper=[5, 20]),
    E("human_inquisitor_guard","human", "심문관의 병사", 60, 14, 0, 1.6, 1.6, 1.0, [11, 14], shield_front=True),
]
bosses = {
    "boss_headman":     {"name_ko": "망자가 된 이장 하몬", "chapter": 2},
    "boss_mill_giant":  {"name_ko": "방앗간의 거대 망자", "chapter": 3},
    "boss_looter_chief":{"name_ko": "약탈자 두목", "chapter": 4},
    "boss_bronze_warrior": {"name_ko": "무기고를 지키는 청동기 전사", "chapter": 5},
    "boss_boar_king":   {"name_ko": "변이 대장 멧돼지", "chapter": 7},
    "boss_bloated":     {"name_ko": "수로의 부풀어 오른 망자", "chapter": 9},
    "boss_wolf_alpha":  {"name_ko": "늑대 우두머리", "chapter": 10},
    "boss_bandit_chief":{"name_ko": "산적 두목", "chapter": 10},
    "boss_grave_flee":  {"name_ko": "그레이브 (도망치기)", "chapter": 11},
    "boss_black_knight":{"name_ko": "검은 기사", "chapter": 12, "reward": "mithril_cross_sword"},
    "boss_bog_warden":  {"name_ko": "늪의 파수꾼", "chapter": 13},
    "boss_grave_fight": {"name_ko": "그레이브 (싸움)", "chapter": 14},
    "boss_soldier_captain": {"name_ko": "부하 병사장", "chapter": 15},
    "boss_crypt_keeper":{"name_ko": "묘지기", "chapter": 16, "reward": {"silver": 150, "mithril_shard": 3}},
    "boss_high_priest": {"name_ko": "부하 사제장", "chapter": 18, "reward": "shield_mithril"},
    "boss_escort":      {"name_ko": "호송대장", "chapter": 19},
    "boss_kaleb":       {"name_ko": "네크로맨서 칼렙", "chapter": 21, "final": True},
}
undead = {k: v for k, v in enemy_list}
# 보스 공격 패턴. 난이도 선택은 없다: 모든 공격에 예고(0.5~1초)와 소리, 큰 공격 뒤 2~3초 빈틈, 체력 50%에서 2단계
BOSS_RULES = {"single_difficulty": True, "telegraph_seconds": [0.5, 1.0], "punish_window_seconds": [2.0, 3.0], "phase2_at_hp": 0.5,
              "checkpoint_at_door": True, "hint_after_losses": 3, "hp_bar": "bottom_with_name"}
P = lambda attacks, phase2, weakness: {"attacks": attacks, "phase2": phase2, "weakness_ko": weakness}
patterns = {
    "boss_headman": P(["staff_slam(raise)", "grab_and_bite(arms_open)", "ring_bell_call_2_villagers"], "bell_more_often", "종탑 밧줄을 끊으면 부르지 못한다"),
    "boss_mill_giant": P(["double_slam(circle_shock)", "roll_millstone(line)", "throw_flour_sack(white_cloud_blinds)"], "windmill_shadow_sweeps_floor", "내려찍은 뒤 2초 손이 박힌다"),
    "boss_looter_chief": P(["three_hit_combo", "shield_bash(breaks_block)", "oil_pot(fire_floor)"], "calls_2_looters_fire_arrows", "사람이라 밤에도 보통 무기. 3연속 마지막 뒤 빈틈"),
    "boss_bronze_warrior": P(["spear_thrust_x3(line)", "shield_charge", "floor_glyphs_light_in_order"], "drops_shield_faster", "도끼로 방패를 부순다. 문양 순서를 외운다"),
    "boss_boar_king": P(["scrape_then_charge(line)", "ram_combo", "squeal_calls_piglets"], "double_charge", "나무·바위 앞에서 피하면 부딪혀 3초 기절"),
    "boss_bloated": P(["vomit_poison(cone)", "roll_crush", "swell_and_burst(3s, poison_cloud)"], "water_rises_slow", "터진 뒤 작아진 몸을 친다. 수문 손잡이로 물을 뺀다"),
    "boss_wolf_alpha": P(["howl_3_wolves_surround", "leap_bite", "retreat_and_flank"], "alone_faster", "울부짖는 2초가 빈틈. 발리가 무리를 흩는다"),
    "boss_bandit_chief": P(["greatsword_wide_sweep", "throw_net(mash_to_escape)", "tower_archers_cover"], "oil_pot_fire_arrows", "망루 사다리로 올라가 궁수부터"),
    "boss_grave_flee": P(["chase_chain_throw(line)", "collapsing_path"], None, "싸우지 않고 성채 문까지 달아난다. 세라가 길을 연다"),
    "boss_black_knight": P(["double_slash", "ground_strike_purple_flame(line)", "shield_stance(parry_grab)"], "veil_aura_dash", "방패 자세일 때 뒤로. 성물로 쳐야 다시 안 일어난다"),
    "boss_bog_warden": P(["vanish_in_fog_ripple_reappear", "breath_drain(breath_gauge)", "summon_wisps"], "wisps_lead_to_poison_bog", "망령은 숨을 느낀다: 숨을 곳 뒤에 숨으면(H) 놓치고 다가온다. 나타날 때 성물로"),
    "boss_grave_fight": P(["chain_wide_swing", "purifying_fire_pot", "brand_thrust(heats_shield)"], "faster", "사람. 체력 30%에서 싸움이 끝나고 화해"),
    "boss_soldier_captain": P(["spear_line_3_soldiers", "horn_reform_line", "big_blade_slam"], "steps_forward", "대열 옆으로. 나팔 든 손을 치면 나팔을 떨어뜨린다"),
    "boss_crypt_keeper": P(["shovel_slam", "coffin_lid_shield", "wake_skeletons"], "lamps_out_own_light_only", "등불 받침을 다시 켜면 해골이 멈춘다. 잉크가 위치를 알려 준다"),
    "boss_high_priest": P(["three_homing_orbs", "revive_fallen(2s_cast)", "inverted_cross_veil_floor(slow)"], "floats_veil_clouds", "되살리는 주문을 쳐서 끊는다. 세라가 앞을 막는다"),
    "boss_escort": P(["mounted_charge", "chain_pull", "human_shield(do_not_hit)"], "dismount_great_axe", "19장에서 구한 사람이 많을수록 방패로 쓸 사람이 준다"),
    "boss_kaleb": {"phases": [
        {"at_hp": 1.0, "attacks": ["blood_spikes(red_circle)", "summon_past_enemies", "mirror_beam_sweep"]},
        {"at_hp": 0.5, "attacks": ["hide_in_mirror", "3_mirror_shards_break_with_holy", "endless_undead"]},
        {"at_hp": 0.2, "attacks": ["veil_darkness_grayscale_only", "teleport_hunts_by_breath_sound", "morvane_spell_clears_veil_window"]}],
        "phase3_damage_mult_unless_holy_mithril": 0.5, "sunset_timer": True, "fail": "ending_endless_night"},
}
for k, v in patterns.items():
    bosses[k]["pattern"] = v
undead["boss_rules"] = BOSS_RULES
# 보스는 이야기의 고비에만 8명. 나머지는 강한 적(새 그림 없음)이나 사건으로
BOSS_KEEP = ["boss_headman", "boss_bronze_warrior", "boss_bloated", "boss_black_knight", "boss_bog_warden", "boss_crypt_keeper", "boss_high_priest", "boss_kaleb"]
ELITES = {
    "boss_mill_giant":   {"chapter": 3, "body": "adult_male", "scale": 1.5, "note_ko": "방앗간 거대 망자. 보스가 아니라 강한 적. 3장은 잠입으로 핍을 빼낸다"},
    "boss_looter_chief": {"chapter": 4, "body": "adult_male", "scale": 1.2, "note_ko": "약탈자 우두머리. 4장은 새벽까지 교회를 지키면 끝"},
    "boss_boar_king":    {"chapter": 7, "body": "boar", "scale": 1.5, "note_ko": "강한 멧돼지"},
    "boss_bandit_chief": {"chapter": 10, "body": "adult_male", "scale": 1.2, "note_ko": "산적 우두머리. 10장은 잠입으로 상인을 빼낸다"},
}
EVENTS = {
    "boss_grave_flee":  {"chapter": 11, "kind": "chase", "note_ko": "그레이브에게 쫓기는 탈출 사건 (보스 아님)"},
    "boss_grave_fight": {"chapter": 14, "kind": "duel", "sprite": "npc_grave", "note_ko": "짧은 이야기 대결. 그레이브 NPC 그림을 그대로 씀"},
}
for k in list(bosses):
    if k not in BOSS_KEEP:
        v = bosses.pop(k)
        if k in EVENTS: EVENTS[k]["pattern"] = v.get("pattern")
undead["elites"] = ELITES
undead["story_fights"] = EVENTS
# 적의 몸(뼈대): 같은 몸에 옷·색·소품만 바꿔 여러 적으로 쓴다
BODIES = {
    "adult_male": ["veil_farmer", "veil_wheat", "veil_miller", "veil_neighbor", "veil_miner", "veil_blast_miner", "veil_giant_miner", "veil_hunter", "veil_apprentice", "human_looter", "human_river_thief", "human_bandit", "human_bandit_archer", "human_inquisitor_guard"],
    "adult_female": ["veil_villager"],
    "skeleton": ["veil_old_grave", "veil_digger", "veil_bronze", "veil_skeleton"],
    "bloated": ["veil_drowned", "veil_sewer", "veil_bog"],
    "robe": ["veil_monk", "veil_nun", "veil_priest", "thrall_priest"],
    "armored": ["veil_soldier", "veil_knight", "veil_royal", "thrall_soldier", "thrall_knight", "thrall_guard", "thrall_black_knight"],
    "ghoul": ["veil_ghoul"],
    "ghost": ["spirit_bog", "spirit_bell", "spirit_crypt", "spirit_tower", "spirit_ruin"],
    "wisp": ["spirit_wisp"],
    "quadruped": ["beast_dog"], "wolf": ["beast_wolf_plain"], "wolf_mutated": ["beast_wolf"],
    "boar": ["beast_boar"], "bird": ["beast_crow", "beast_bat"], "rats": ["beast_rat"], "toad": ["beast_toad"], "ooze": ["bog_ooze"],
}
for b, ids in BODIES.items():
    for i in ids:
        if i in undead: undead[i]["body"] = b
undead["bodies"] = {"note_ko": "NPC도 같은 사람 뼈대(adult_male, adult_female, child, elder, robe, armored)를 쓴다", "list": BODIES}
undead["bosses"] = bosses
undead["rules"] = {
    "day": {"dies_at_zero_hp": True},
    "night": {"normal_weapon": "knockdown_then_revive", "revive_seconds": 4.0, "holy_weapon": "damage_x_holy_power_and_dies",
              "non_holy_armor_defense_mult": 0.5, "non_holy_shield_block_mult": 0.5,
              "applies_to_tiers": ["veil", "beast", "thrall"]},
    "spirit": {"holy_only": True, "damage": "damage_x_max(holy_power, 0.5) — 성물이면 낮에도 밤에도 같은 계산", "necklace_partial": 0.3},
    "human": {"night_rule": "없음 (보통 무기로 쓰러뜨리고 다시 일어나지 않음)", "enters_shelter": False},
    "cross_radius_m": 6.0,
    "senses": "sound_and_light",
    "perception": {
        "sees": "moving_shapes_only", "sight_day_m": 6, "sight_night_m": 4,
        "hearing_mult": {"day": 0.5, "night": 1.0},
        "states": ["unaware", "suspicious", "alerted", "chase", "search", "give_up"],
        "spirit_senses": "breath", "human_senses": "eyes_need_light_at_night",
    },
    "region_mult": {"part1": 1.0, "part2": 1.3, "part3": 1.6, "part4": 1.9, "part5": 2.0},
    "sight_day_m": 6, "sight_night_m": 4,
}

# ---------------------------------------------------------------- 동료
# 동료는 쉼터에 머물고, 쉼터를 떠날 때 한 명(한 마리)만 데려간다. 기본은 발리
companions = {
    "default": "bari", "max_following": 1, "choose_at": "shelter",
    "story_party": {"note_ko": "이야기에 따라 여럿이 함께 다닌다. 이때는 이야기가 동료를 정한다. 빈민가 습격 사건에는 쉼터의 동료가 모두 함께 간다", "chapters": {"11": ["sera"], "18": ["sera", "pip"], "20": "all", "21": "all"}},
    "gear": {"player_can_equip": False, "fixed_unique": True, "upgrades_by_story": True,
             "items": {"pip": ["herb_pouch", "throw_flask", "short_dagger"],
                       "sera": {"11": "steel_sword_shield", "15": "silver_sword_shield", "21": "mithril_sword_shield"},
                       "bram": ["smith_hammer_no_fight"], "bari": [], "ink": []}},
    "items": [
        {"id": "bari",  "name_ko": "발리 (개)", "name_en": "Barley", "name_note_ko": "보리(barley)에서 온 이름. 보리 이삭처럼 누런 털",      "joins_chapter": 0,  "fights": False, "can_be_infected": False,
         "perks": ["undead_scent_warning", "fetch_drops", "find_hidden_graves"]},
        {"id": "ink", "name_ko": "잉크 (고양이)", "name_en": "Ink", "name_note_ko": "먹물(ink)처럼 새까만 털", "joins_chapter": 10, "fights": False, "can_be_infected": False,
         "perks": ["dark_pathfinding", "dungeon_reveal_radius_6m", "night_sight"]},
        {"id": "pip",   "name_ko": "핍",            "joins_chapter": 3,  "fights": True,  "can_be_infected": True,
         "perks": ["cure_bite_instantly", "heal_potion", "throw_flask"]},
        {"id": "sera",  "name_ko": "세라",          "joins_chapter": 11, "fights": True,  "can_be_infected": True,
         "perks": ["shield_guard_front", "teach_skills"]},
        {"id": "bram",  "name_ko": "브람",          "joins_chapter": 0,  "fights": False, "can_be_infected": True,
         "perks": ["smith_at_far_forge"], "must_rescue_ch1": True,
         "note_ko": "1장에서 다리를 다쳐 반드시 부축해 교회(쉼터)로 데려간다. 죽지 않고 끝까지 함께 간다. 쉼터 옆 대장간에서는 데려가지 않아도 만든다. 옛 광산 용광로만 호위해 간다"},
    ],
    "never_die": True, "downed": "retreat_to_nearest_shelter", "purple_wound": {"effect": "slow_move_and_attack", "cure": ["shelter_rest", "herb_cure", "pip"]},
    "note_ko": "동료는 죽지 않는다. 체력이 다하면 쓰러져 가장 가까운 쉼터로 물러나고, 쉼터에서 다시 데려간다",
}

# ---------------------------------------------------------------- 장막 단계 (이야기 진행)
veil = {
    "stages": [
        {"id": 1, "name_ko": "얇은 장막", "day_sky": "normal", "undead_day_weakness_mult": 1.0},
        {"id": 2, "name_ko": "짙은 장막", "day_sky": "purple_haze", "undead_day_weakness_mult": 1.3,
         "note_ko": "낮에도 망자가 덜 약해진다 (day_weakness에 곱하고 최대 1.0)"},
        {"id": 3, "name_ko": "완전한 장막", "day_sky": "none", "note_ko": "배드 엔딩. 해가 뜨지 않는다"},
    ],
    "final_ritual": {"rescued_reduces_boss_power_per_person": 0.02, "max_reduction": 0.30, "time_limit_until_sunset": True},
}

# ---------------------------------------------------------------- 퀘스트
# main: 반드시 진행, 끝내면 다음 길이 열린다 / sub: 선택 / companion: 동료 이야기
# type: rescue 구출, fetch 찾아오기, deliver 전달, slay 처치, defend 지키기, escort 호위, investigate 조사
# missable: 그 장이 끝나면 사라짐 / letter: 왕비의 편지 조각 번호
def Q(id_, kind, ch, giver, title, type_, reward, **kw):
    d = {"id": id_, "kind": kind, "chapter": ch, "giver_ko": giver, "title_ko": title, "type": type_, "reward_ko": reward}
    d.update(kw); return d

quests = [
    Q("M01","main",1,"이장 하몬","다친 브람을 부축해 교회로 피난하라","escort","첫 밤을 넘김"),
    Q("M02","main",2,"브람","우물에 숨은 아이를 구하고 이장의 지도를 찾아라","rescue","지도, 단서 1, 마을 밖 길", unlocks=["has_map"]),
    Q("M03","main",3,"(방앗간)","방앗간에 갇힌 약초꾼 소녀를 구하라","rescue","동료 핍", unlocks=["companion_pip"]),
    Q("M04","main",4,"종지기 노인","밤새 교회를 지켜라","defend","성수, 동굴 이야기"),
    Q("M05","main",5,"오크링 아이들의 부모","보물 동굴에 들어간 아이 셋을 데려와라","rescue","청동 무기, 빛바랜 성수 강철검 (첫 성물), 단서 2, 숲길"),
    Q("M06","main",6,"사냥꾼 마을 촌장","숲에서 돌아오지 않는 사냥꾼들을 찾아라","investigate","어둠숲 입구"),
    Q("M07","main",7,"사냥꾼 마을 촌장","사냥꾼들을 구하고 숲 속에서 밤을 버텨라","hold_the_night","나루로 가는 길"),
    Q("M08","main",8,"선장","선장의 부탁을 들어주거나 뱃삯을 내라","rescue","배 (리벤)", alt={"pay_silver": 15, "wait_days": 1}),
    Q("M09","main",9,"리벤 교회","지하 수로에 갇힌 사제를 구해라","rescue","단서 3, 성수, 북문"),
    Q("M10","main",10,"(산길의 상인)","산적에게 붙잡힌 상인을 구하고 망루를 되찾아라","rescue","동료 잉크, 성채 길", unlocks=["companion_ink"]),
    Q("M11","main",11,"오렐리아 수녀","오렐리아 수녀를 만나라 → 성채를 탈출하라","investigate","동료 세라, 출생의 비밀", unlocks=["companion_sera"]),
    Q("M12","main",12,"광부 예배당 관리인","갱도에 갇힌 광부들을 구해라","rescue","미스릴 십자검, 용광로, 산 너머 길"),
    Q("M13","main",13,"(늪의 표지)","마녀 니나의 오두막으로 가는 길을 찾아라","investigate","달의 탑 열쇠"),
    Q("M14","main",14,"순례자","서고에서 수도사들의 기록을 찾아라","investigate","단서 4, 그레이브 화해"),
    Q("M15","main",15,"피난민 마을 대표","왕도 지하 묘지의 열쇠를 구해라","defend","묘지 길"),
    Q("M16","main",16,"(묘지 입구)","묘지에 숨은 왕도 생존자들을 구해라","rescue","미스릴 갑옷, 왕도 안"),
    Q("M17","main",17,"니나","탑 꼭대기의 모르베인에게 가라","investigate","모든 진실"),
    Q("M18","main",18,"모르베인","왕에게 닿아라","slay","미스릴 방패, 칼렙 추격"),
    Q("M19","main",19,"모르베인","끌려가는 사람들을 구해라","rescue","남쪽 길", counts="rescued"),
    Q("M20","main",20,"브람","브람의 대장간을 되찾아라","slay","마지막 담금질, 부족의 천"),
    Q("M21","main",21,"(유적 동굴)","해 지기 전에 제단에 닿아라","slay","엔딩", timer="until_sunset"),
    Q("S01","sub",0,"빵집 할머니","수확제 밀가루를 방앗간에서 받아 와라","deliver","딱딱한 빵 3", missable=True),
    Q("S02","sub",2,"닭장 주인 아이","닭장을 노리는 망자 개를 쫓아라","slay","치즈 2"),
    Q("S03","sub",2,"늙은 묘지기","잠긴 옛 묘실의 열쇠를 찾아 무덤을 열어라","fetch","은화 3, 가죽끈"),
    Q("S04","sub",3,"농부의 아내","밀밭에 떨어뜨린 결혼 목걸이를 찾아 달라","fetch","사과 5, 은화 2"),
    Q("S05","sub",4,"종지기 노인","기침약 약초 3개를 핍과 함께 구해 와라","fetch","성수 1"),
    Q("S06","sub",4,"떠돌이 음식 상인","갈림길 십자가 탑까지 지켜 달라","escort","이후 마을마다 음식 상인", unlocks=["food_merchant"]),
    Q("S07","sub",5,"수도사의 유골","수도사의 묵주를 입구 십자가에 걸어 줘라","deliver","십자가 목걸이", reward_item="cross_necklace"),
    Q("S08","sub",6,"가죽 장인","변이 여우 가죽 5장을 모아 와라","fetch","가죽 매듭 팔찌", reward_item="acc_leather_cord"),
    Q("S09","sub",6,"사냥꾼의 아내","숲에서 남편의 활을 찾아 와라","fetch","날고기 3, 사냥터 표시"),
    Q("S10","sub",8,"늙은 선원","물에 빠진 사물함을 건져 와라","fetch","은화 5"),
    Q("S11","sub",9,"여관 주인","창고의 변이 쥐 떼를 없애라","slay","스튜 3, 여관 하룻밤 무료"),
    Q("S12","sub",9,"시장 상인","소매치기를 잡아라","slay","훔친 은화, 편지 조각 1", letter=1),
    Q("S13","sub",9,"말콤","동료들의 무덤에 은화를 물려 주고 와라 (속죄 1)","deliver","말콤의 속죄가 이어짐", chain="malcolm"),
    Q("S14","sub",10,"구해 준 상인","흩어진 짐수레 짐 4개를 모아 와라","fetch","상인 할인, 훈제 고기 3"),
    Q("S15","sub",11,"식량 담당 수사","식량 창고의 쥐와 망자를 몰아내라","slay","훈제 고기 5, 치즈 3", missable=True),
    Q("S16","sub",11,"늙은 기사","성벽 밖에서 쓰러진 기사 오르란을 묻어 주어라","deliver","기사 오르란의 대검", reward_item="unique_knight_orlan_greatsword"),
    Q("S17","sub",12,"구해 낸 광부","갱도에 두고 온 동료의 도시락통을 찾아 와라","fetch","은화 4, 광부의 등잔"),
    Q("S18","sub",12,"브람","미스릴 조각을 모아 나를 용광로로 데려가라","escort","미스릴 장비 만들기", unlocks=["mithril_forge"]),
    Q("S19","sub",13,"니나","약초 바구니를 채워 와라","fetch","해독 약초 5, 해독약 만드는 법"),
    Q("S20","sub",14,"수녀원장의 망령","숨겨 둔 편지를 왕도의 사람에게 전해 다오","deliver","편지 조각 2", letter=2),
    Q("S21","sub",15,"굶주린 아이들","음식 3개를 나눠 주어라","deliver","은화 3, 마을의 감사 (엔딩 등장)"),
    Q("S22","sub",15,"딸을 잃은 어머니","지하 묘지에서 딸을 찾아 데려와라","rescue","편지 조각 3", letter=3),
    Q("S23","sub",15,"대장장이 견습","약탈자 은신처에서 도둑맞은 은을 되찾아라","slay","은화 10"),
    Q("S24","sub",16,"왕실 기록관의 망령","기록관의 열쇠를 찾아 서랍을 열어라","fetch","편지 조각 4", letter=4, missable=True),
    Q("S25","sub",17,"모르베인","탑 아래층에 흩어진 연구 노트를 모아라","fetch","편지 조각 5, 망령에 대한 지식", letter=5),
    Q("S26","sub",18,"말콤","왕성 문을 함께 열자 (속죄 2)","escort","말콤의 속죄 완료 (진 엔딩 조건)", chain="malcolm"),
    Q("S27","sub",19,"행렬 속 하슬 사람","행렬에서 하슬 이웃들을 먼저 구해라","rescue","20장에 이웃들이 도움"),
    Q("S28","sub",20,"빵집 할머니","수확제 빵을 다시 구워 보자","fetch","편지 조각 6, 에필로그 장면 변화", letter=6),
    Q("S29","sub",9,"빈민가 교회지기","리벤 빈민가 사람들의 탈출을 도와라","hold_the_line","경험치 많이, 음식·약초 (이후 2~3일마다 다시 일어나는 습격 사건)"),
    Q("S30","sub",15,"빈민촌 노파","빈민촌 사람들의 탈출을 도와라","hold_the_line","경험치 많이, 음식·약초 (이후 2~3일마다 다시 일어나는 습격 사건)"),
    Q("C01","companion",9,"핍","망자가 된 핍의 가족을 쉬게 해 주어라","slay","핍의 회복 약 강화"),
    Q("C02","companion",14,"세라","세라의 옛 동료 기사들을 찾아라","investigate","방패로 튕겨내기 기술"),
    Q("C03","companion",3,"발리","발리가 냄새로 찾은 숨은 무덤 셋을 열어라","fetch","발리의 무덤 찾기 강화"),
    Q("C04","companion",12,"잉크","잉크가 물어 온 열쇠의 주인을 찾아라","investigate","잉크의 지도 밝히기 강화"),
    Q("C05","companion",14,"그레이브","심문관의 명부를 불태우게 해 달라","escort","21장에 그레이브가 도우러 옴"),
]
quest_markers = {
    "main_available": {"symbol": "!", "color": "gold", "size": "large", "glow": True},
    "main_ready":     {"symbol": "?", "color": "gold", "size": "large", "glow": True},
    "sub_available":  {"symbol": "!", "color": "sky_blue", "size": "small"},
    "sub_ready":      {"symbol": "?", "color": "sky_blue", "size": "small"},
    "in_progress":    {"symbol": "?", "color": "gray", "size": "small"},
    "missable":       {"symbol": "!", "color": "sky_blue", "outline": "red", "size": "small"},
    "note_ko": "색만이 아니라 크기와 빛으로도 메인과 서브를 구분한다. 지도에도 같은 표시",
}
true_ending = {"defeat": "boss_kaleb", "before_sunset": True, "letters": 6, "chain_malcolm": ["S13", "S26"],
               "note_ko": "동료는 죽지 않으므로 동료 생존 조건은 없다. 엔딩: 새벽의 들판(진), 남겨진 왕(보통), 끝나지 않은 밤(해가 짐)"}

def dump(name, obj):
    with open(os.path.join(DATA, name), "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, indent=2)

dump("currency.json", CURRENCY)
dump("lodging.json", lodging)
dump("weapons.json", {"types": TYPES, "materials": MATERIALS, "weapon_guard_block": WEAPON_GUARD_BLOCK, "items": weapons})
dump("shields.json", {"weapon_guard_block": WEAPON_GUARD_BLOCK, "items": shields})
dump("armors.json", {"durability_rules": {"hit": 1, "bite_blocked": "bite * 5", "at_zero": {"name_suffix_ko": " (찢어짐)", "defense_mult": 0.5, "blocks_bite": False}, "repair_bram": {"leather_hide": 1, "leather_strap": 1, "fee_copper": 20, "restores": "full", "overnight": True}, "patch_field": {"leather_strap": 1, "restores": 0.25, "seconds": 3, "not_in_combat": True}, "warn_at": 0.25}, "items": armors, "defense_cap": DEFENSE_CAP, "heavy_armor_loot": heavy_armor_loot, "shop_rule_ko": "가죽 갑옷은 상점에서 산다: 시골 마을 = 가죽옷·소가죽, 리벤 = +멧돼지, 회색 성채 = 늑대 가죽까지, 피난민 마을 = +변이 짐승, 14장 수도원·15장 피난민 교회 = 성수 가죽(250은화). 멧돼지·늑대·변이 짐승은 가죽 장인에게 가죽을 가져가 만들 수도 있다. 쇠 갑옷은 기사의 전유물이라 어디서도 팔지 않고 사지도 않는다", "note_ko": "테오는 가죽 갑옷만. 쇠 갑옷은 남의 몸에 맞춘 크기·무게·고쳐 맞추는 시간 때문에 입지 못하고 팔거나 녹인다"})
dump("accessories.json", {"items": accessories, "slots": ACCESSORY_SLOTS, "note_ko": "투구 대신 장신구. 그림에 그리지 않고 빛 효과·아이콘으로만 보인다"})
dump("quality.json", quality)
dump("foods.json", {"items": foods})
dump("materials.json", {"items": materials, "rare_holy": rare_holy})
dump("forge.json", {"forge": forge, "recipes": recipes})
dump("loot.json", loot)
dump("player.json", player)
dump("undead.json", undead)
dump("companions.json", companions)
dump("veil.json", veil)
UNLOCK = {"M01": "구출", "M02": "보스", "M03": "잠입", "M04": "지키기", "M05": "보스", "M06": "단서", "M07": "지키기", "M08": "수집",
          "M09": "보스", "M10": "잠입", "M11": "잠입", "M12": "보스", "M13": "보스", "M14": "단서", "M15": "수집", "M16": "보스",
          "M17": "장치", "M18": "보스", "M19": "잠입", "M20": "지키기", "M21": "최종 보스"}
for q_ in quests:
    if q_["id"] in UNLOCK: q_["unlock_by"] = UNLOCK[q_["id"]]
dump("quests.json", {"markers": quest_markers, "true_ending": true_ending, "items": quests})

# ---------------------------------------------------------------- 사람이 읽는 표
def yesno(b): return "예" if b else ""
SRC = {"church": "교회(사흘)", "quest": "퀘스트", "story": "이야기", "start": "시작", "loot": "파밍", "shop": "상점", "craft": "대장간", "unique": "고유품", "boss": "보스 보상", "dungeon": "던전"}
lines = ["# 데이터 표 (자동 생성)", "", "> `tools/make_data.py`가 `data/*.json`과 함께 만든다. 숫자를 바꿀 때는 스크립트를 고치고 다시 실행한다.", ""]
lines += ["## 무기", "", "| 이름 | 종류 | 손 | 공격력 | 공격 간격(초) | 사거리(m) | 무게(kg) | 성물 | 신성력 | 얻는 곳 | 값 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
for w in weapons:
    lines.append(f"| {w['name_ko']} | {TYPES[w['type']]['ko']} | {w['hands']} | {w['damage']} | {w['cooldown']} | {w['range_m']} | {w['weight']} | {yesno(w['holy'])} | {w['holy_power'] or ''} | {', '.join(SRC[s] for s in w['sources'])} | {fmt(w['price'])} |")
lines += ["", "## 방패", "", "| 이름 | 단계 | 막기 | 무게(kg) | 성물 | 얻는 곳 | 값 |", "|---|---|---|---|---|---|---|"]
for s in shields:
    lines.append(f"| {s['name_ko']} | {s['tier']} | {int(s['block']*100)}% | {s['weight']} | {yesno(s['holy'])} | {', '.join(SRC[x] for x in s['sources'])} | {fmt(s['price'])} |")
lines.append(f"\n방패가 없거나 양손 무기일 때 무기로 막기: {int(WEAPON_GUARD_BLOCK*100)}%. 밤에는 성물이 아닌 방패의 막기가 절반.\n")
lines += ["## 갑옷", "", "| 이름 | 단계 | 방어 | 무게(kg) | 내구도 | 성물 | 얻는 곳 | 값 |", "|---|---|---|---|---|---|---|---|"]
for a in armors:
    lines.append(f"| {a['name_ko']} | {a['tier']} | {int(a['defense']*100)}% | {a['weight']} | {a['durability'] or '–'} | {yesno(a['holy'])} | {', '.join(SRC[x] for x in a['sources'])} | {fmt(a['price'])} |")
lines += ["", "## 장신구 (투구 대신, 그림에 그리지 않음)", "", "| 이름 | 단계 | 효과 | 보이는 방법 | 무게(kg) | 성물 | 얻는 곳 | 값 |", "|---|---|---|---|---|---|---|---|"]
for h in accessories:
    lines.append(f"| {h['name_ko']} | {h['tier']} | {h['effect_ko']} | {h['show_ko']} | {h['weight']} | {yesno(h['holy'])} | {', '.join(SRC.get(x,x) for x in h['sources'])} | {fmt(h['price'])} |")
lines.append(f"\n장신구 칸은 {ACCESSORY_SLOTS}개. 갑옷은 상반신만, 머리에는 아무것도 쓰지 않는다. 방어는 갑옷 하나로 (최대 {int(DEFENSE_CAP*100)}%).\n")
lines += ["## 적", "", "| 이름 | 부류 | 체력 | 공격력 | 무는 힘 | 낮 속도 | 밤 속도 | 나오는 장 |", "|---|---|---|---|---|---|---|---|"]
TIER_KO = {"veil": "장막 망자", "beast": "변이 짐승", "thrall": "직속 부하", "spirit": "망령 (성물만)", "human": "사람"}
for k, u in enemy_list:
    lines.append(f"| {u['name_ko']} | {TIER_KO[u['tier']]} | {u['hp']} | {u['damage']} | {u['bite']} | {u['speed_day_mps']} | {u['speed_night_mps']} | {', '.join(str(x) for x in u['places'])} |")
lines.append("\n지역 배율: 1부 ×1.0, 2부 ×1.3, 3부 ×1.6, 4부 ×1.9, 5부 ×2.0 (체력, 공격력)\n")
lines += ["", "## 음식", "", "| 이름 | 에너지 | 공복률 | 무게(kg) | 요리됨 | 비고 |", "|---|---|---|---|---|---|"]
for f_ in foods:
    note = ""
    if "cook_into" in f_: note = "모닥불에서 구우면 구운 고기"
    if "buff" in f_: note = "120초 동안 구르기 대기시간 절반 (지치지 않음)"
    lines.append(f"| {f_['name_ko']} | {f_['energy']} | +{f_['fullness']}% | {f_['weight']} | {yesno(f_['cooked'])} | {note} |")
with open(os.path.join(ROOT, "docs", "data_tables.md"), "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print(len(accessories), "accessories;", len(weapons), "weapons;", len(shields), "shields;", len(armors), "armors;", len(foods), "foods")
