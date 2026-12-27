class_name HuntersHome
extends StoryScene
## 7장 아침 — 사냥꾼 둘을 버들목에 데려다준다 (docs/script_review.md 7장 [애니] 버들목으로). 조작 없이 흐르고, 끝나면 야영지로 돌아간다.

var level: Buddlemok


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _run() -> void:
	lock()
	QuestTracker.find(get_tree()).untrack()
	var gate := level.gate
	var from := gate.global_position + Vector2(420, 190)
	level.captain.global_position = level.tower_spot()
	level.bram.following = false
	level.pip.following = false
	var h1 := person("Hunter1", from + Vector2(-30, 0), Color(0.42, 0.45, 0.3))
	var h2 := person("Hunter2", from + Vector2(24, 26), Color(0.5, 0.42, 0.3))
	player.global_position = from + Vector2(-4, 8)
	level.bram.place(from + Vector2(50, 20))
	level.pip.place(from + Vector2(78, -6))
	var meet := gate.outside_spot() + Vector2(60, 50)
	await wait(0.6)
	for p: Array in [[h1, Vector2(-26, 0)], [h2, Vector2(26, 22)], [level.bram, Vector2(60, 26)], [level.pip, Vector2(92, 0)]]:
		move(p[0], meet + (p[1] as Vector2), 1.7)
	player.aim_override = Vector2.LEFT
	move(player, meet + Vector2(2, 10), 1.7)
	await wait(2.2)
	SpeechBubble.say(level.captain, "bark_hunters_back")
	gate.opened = true
	for i in 5:
		var v := person("Folk%d" % i, gate.inside_spot() + Vector2(-40 + 20 * i, 0), Color(0.55, 0.48, 0.4) if i % 2 == 0 else Color(0.5, 0.5, 0.42))
		move(v, meet + Vector2(-90 + 16 * (i % 3), -40 + 26 * i), 3.4)
	await wait(4.2)
	level.captain.global_position = meet + Vector2(-54, -22)
	await talk("ch7_home")
	var reward: Dictionary = DarkForest.rules().get("reward", {})
	for id: String in reward.get("items", []):
		GameState.bag_add(id)
	var st: Dictionary = GameState.quests[DarkForest.QUEST]
	st["stage"] = "done"
	st["done"] = true
	GameState.quests["M08"] = {"goal": 0, "stage": "corn"}
	MissionResult.find(get_tree()).show_result(DarkForest.QUEST, 0, {}, func(_c: String):
		player.aim_override = Vector2.ZERO
		await wait(0.1)  # 결과창이 멈춰 둔 게임이 다시 움직인 뒤에 떠난다
		MapExit.leave(level, "res://scenes/levels/dark_forest.tscn", "camp"))
