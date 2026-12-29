class_name WaterwayRescue
extends StoryScene
## 9장 끝 — 목사님과 젊은이 둘이 난간에서 내려와 끝 문을 열어 준다. 끝 문 앞 통로의 통을 부수다 기술 "대쉬 크러쉬"가 태어난다
## (player.json sk_mega_crash.invent). 그 뒤 '미션 완료'.

const SKILL := "sk_mega_crash"

var level: Waterway


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _run() -> void:
	await wait(1.8)
	lock()
	HudBoss.find(get_tree()).close()
	await fade(1.0)
	level.gate.open_now()
	var c := level.pool.global_position
	player.global_position = c + Vector2(150, 10)
	level.bram.place(c + Vector2(96, 34))
	level.pip.place(c + Vector2(86, -8))
	var spots := [c + Vector2(222, 0), c + Vector2(262, 30), c + Vector2(256, -34)]
	for i in 3:
		level.folk[i].z_index = 0
		level.folk[i].global_position = spots[i]
	player.aim_override = Vector2.UP
	await fade(0.0)
	await talk("ch9_pastor")
	var door := level.end_gate.global_position
	move(player, door + Vector2(-20, 96), 2.6)
	await move(level.folk[0], door + Vector2(26, 24), 2.4).finished
	level.end_gate.open()
	await wait(1.0)
	await talk("ch9_pastor_door")
	for i in 3:  # 목사님은 젊은이들과 교회로 돌아간다
		move(level.folk[i], level.mark("RoomIn") + Vector2(-20 + 20 * i, -10), 3.2)
	await wait(2.4)
	await _invent()
	QuestBook.finish(Waterway.QUEST)
	var q := GameData.get_quest(Waterway.QUEST)
	GameState.add_xp(int(q.get("reward", {}).get("xp", 0)))
	level.state()["stage"] = "done"
	level.state()["done"] = true
	MissionResult.find(get_tree()).show_result(Waterway.QUEST, 0, {}, func(_c: String): _end())


## 물에 떠내려온 통이 길을 막고 있다: 미끄러져 들어가 내려친다
func _invent() -> void:
	var at := level.mark("Barrel")
	var barrel := ColorProp.new()
	barrel.shape = ColorProp.Shape.POT
	barrel.body_size = Vector2(38, 46)
	barrel.body_color = Color(0.5, 0.36, 0.22)
	barrel.top_color = Color(0.34, 0.25, 0.16)
	barrel.position = at
	world.add_child(barrel)
	await move(player, at + Vector2(0, 140), 3.0).finished
	SpeechBubble.say(player, "bark_barrel_in_way")
	await wait(1.6)
	unlock()
	player.skills.dash_and_crush(SKILL, Vector2.UP, SkillRules.info(SKILL)["stages"][1], false)
	await wait(0.42)
	barrel.queue_free()
	SfxCue.play(world, at, "crate_break")
	HitFeel.spawn_impact(world, at + Vector2(0, -20), "heavy", 4)
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
	await wait(0.9)
	lock()
	await talk("ch9_crush")
	GameState.learn_skill(SKILL)
	var slot: Variant = GameState.skill_slots.find_key(SKILL)
	Toast.say(get_tree(), tr("TOAST_NEW_SKILL").replace("{name}", SkillRules.title(SKILL)) \
		.replace("{key}", PlayerInteract.key_text("skill_" + str(slot)) if slot else "-"))


func _end() -> void:
	for f in level.folk:
		f.queue_free()
	level.folk.clear()
	player.aim_override = Vector2.ZERO
	level.bram.following = true
	level.pip.following = true
	unlock()
	QuestTracker.find(get_tree()).track(Waterway.QUEST, "GOAL_LEAVE_RIVEN")
	done()
