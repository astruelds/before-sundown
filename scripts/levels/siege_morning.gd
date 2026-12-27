class_name SiegeMorning
extends StoryScene
## 6장 끝 — 하룻밤 쉰 뒤 떠나는 날 아침 (docs/script_review.md 6장). 자경단장이 망루의 등불을 건네고 사냥꾼 둘을 찾아 달라고 한다.
## 그 뒤 '미션 완료'(별 없음)와 기술 "지옥의 올가미"(사냥꾼의 덫을 보고).

const SKILL := "sk_snare"

var level: Buddlemok


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _run() -> void:
	lock()
	await fade(1.0)
	if GameState.is_night or TimeManager.progress() > 0.1:
		TimeManager.start_phase(true)   # 하룻밤 쉬고
	TimeManager.start_phase(false)      # 떠나는 날 아침
	GameState.energy = GameState.energy_max
	var at := (level.get_node("World/SignForest") as Node2D).global_position + Vector2(-90, 40)
	player.global_position = at
	level.captain.global_position = at + Vector2(-64, -10)
	level.bram.place(at + Vector2(54, 24))
	level.pip.place(at + Vector2(96, 6))
	for i in 4:
		person("Bye%d" % i, at + Vector2(-120 - 34 * (i % 2), -30 + 26 * i), Color(0.42, 0.46, 0.34) if i < 2 else Color(0.55, 0.48, 0.4), i < 2)
	player.aim_override = Vector2.LEFT
	await fade(0.0)
	await talk("ch6_morning_lantern")
	_give()
	await talk("ch6_morning_hunters")
	GameState.quests["M06"] = {"goal": 0}
	var st: Dictionary = GameState.quests[Buddlemok.QUEST]
	var reward: Dictionary = Buddlemok.rules().get("reward", {})
	var extra := int(st["boars"]) * int(reward.get("xp_per_boar", 5)) + int(st["undead"]) * int(reward.get("xp_per_undead_finished_by_teo", 2))
	st["done"] = true
	MissionResult.find(get_tree()).show_result(Buddlemok.QUEST, 0, {"extra_xp": extra}, func(_c: String): _skill())


func _give() -> void:
	for id: String in Buddlemok.rules().get("reward", {}).get("items", []) + ["armor_cowhide"]:
		GameState.bag_add(id)
	GameState.flags["buddlemok_discount"] = true
	Toast.say(get_tree(), tr("TOAST_GOT_LANTERN"))


func _skill() -> void:
	await talk("ch6_snare_invent")
	Snare.lay(world, player.global_position + Vector2(-40, 10))
	GameState.learn_skill(SKILL)
	var slot: Variant = GameState.skill_slots.find_key(SKILL)
	Toast.say(get_tree(), tr("TOAST_NEW_SKILL").replace("{name}", SkillRules.title(SKILL)) \
		.replace("{key}", PlayerInteract.key_text("skill_" + str(slot)) if slot else "-"))
	player.aim_override = Vector2.ZERO
	unlock()
	done()
