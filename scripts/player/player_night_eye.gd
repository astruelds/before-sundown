class_name PlayerNightEye
extends Node
## 밤눈 포션의 효과 (2026-12-15, data/consumables.json night_eye_potion). 1-12c에 맞춘 효과만.
## 켜기·끄기·병 수·시간은 퀵슬롯(PlayerQuickItems)이 한다. 여기서는 켜져 있으면 효과 값을 알려 준다.
## - 효과(밤 시야 NightVision이 읽음): 빛 없는 시야 3m → 6m(흑백 그대로), 시야 밖 달빛 18% → 30%.
##   망자를 부르지 않는다. 잉크와 함께면 8m.

const ID := "night_eye_potion"


func is_on() -> bool:
	return not effect().is_empty()


## 효과 값 (켜져 있지 않으면 {})
func effect() -> Dictionary:
	var p := get_parent() as Player
	return p.quick.active_effect(ID) if p and p.quick else {}
