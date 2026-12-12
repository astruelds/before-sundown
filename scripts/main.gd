extends Node2D
## 빈 메인 장면. 지금은 Autoload가 데이터를 잘 읽는지 Output 창에 찍어 보는 시험만 한다.
## (1-1 테스트 맵을 만들면 이 시험 줄은 지운다.)


func _ready() -> void:
	var club: Dictionary = GameData.get_weapon("club_wood")
	var steel: Dictionary = GameData.get_weapon("steel_sword_1h")
	var shield: Dictionary = GameData.get_shield("shield_wood")
	var farmer: Dictionary = GameData.get_undead("veil_farmer")
	var bread: Dictionary = GameData.get_food("food_bread")

	print("--- 0-4 데이터 읽기 시험 ---")
	print("%s 공격력 %s, %s 공격력 %s" % [club["name_ko"], club["damage"], steel["name_ko"], steel["damage"]])
	print("%s 막기 %s, 내구도 %s" % [shield["name_ko"], shield["block"], shield["durability"]])
	print("%s 체력 %s, 공격력 %s" % [farmer["name_ko"], farmer["hp"], farmer["damage"]])
	print("%s 배부름 +%s, HP +%s" % [bread["name_ko"], bread["fullness"], bread["hp_restore"]])
	print("읽은 수: 무기 %d, 방패 %d, 갑옷 %d, 음식 %d, 망자 %d종" % [
		GameData.weapons.size(), GameData.shields.size(), GameData.armors.size(),
		GameData.foods.size(), GameData.undead.size()])
	print("%s — HP %d/%d, 공복률 %d, 손에 든 것: %s, 능력치: %s" % [
		GameState.player_name, GameState.energy, GameState.energy_max, GameState.hunger,
		GameState.equipment["hand_weapon"]["id"], GameState.own_stats])
	print("소리 8m = %d픽셀" % NoiseBus.meters_to_px(8.0))
