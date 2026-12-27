class_name SkillTestBoard
extends Interactable
## 시험용 팻말: G = 정한 기술을 배우고, 맞는 무기가 없으면 하나 받는다. 본편 맵에는 놓지 않는다.


@export var skill: String = CreekTumble.SKILL
@export var gear: String = "bronze_mace"
@export var text: String = "기술"


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TEST_SKILL"
	prompt_offset = Vector2(0, -60)


func _on_interact(_player: Player) -> void:
	GameState.learn_skill(skill)
	if not SkillRules.fits_hand(skill):
		GameState.bag_add(gear)
		GameState.equip_from_bag(GameState.bag.back())
	Toast.say(get_tree(), tr("TOAST_NEW_SKILL").replace("{name}", SkillRules.title(skill)) \
		.replace("{key}", PlayerInteract.key_text("skill_" + str(GameState.skill_slots.find_key(skill)))))


func _draw() -> void:
	draw_rect(Rect2(-3, -30, 6, 30), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(-22, -48, 44, 22), Color(0.62, 0.46, 0.28))
	draw_rect(Rect2(-22, -48, 44, 22), Color(0.2, 0.13, 0.08), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-14, -31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.15, 0.1, 0.06))
