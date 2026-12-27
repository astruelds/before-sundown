class_name SiegeRetake
extends StoryScene
## 6장 갈림길 B — 다음 날 낮 마을 되찾기 (quests.json siege_buddlemok.branch_b). 밤에 울타리가 뚫렸을 때만.
## 낮이라 자경단원의 보통 무기로도 망자가 쓰러진다. 남은 망자를 모두 치우고, 집에 갇힌 주민을 꺼내 준다.

var level: Buddlemok
var _left: int = 0
var _folk: Array[Militia] = []
var _trapped: Array[Interactable] = []


func _ready() -> void:
	player = level.player
	world = level.world
	var rule: Dictionary = Buddlemok.rules().get("branch_b", {})
	var allies: Dictionary = Buddlemok.rules().get("day", {}).get("allies", {})
	for i in int(allies.get("count", 4)):
		var m := Militia.make(level.gate.outside_spot() + Vector2(-50 + 34 * i, 10), allies)
		m.name = "Militia%d" % (i + 1)
		world.add_child(m)
		_folk.append(m)
	player.global_position = level.gate.outside_spot() + Vector2(0, 44)
	_left = clampi(int(GameState.quests[Buddlemok.QUEST].get("left", 8)), int(rule.get("undead_min", 6)), int(rule.get("undead_max", 10)))
	var kinds: Array = Buddlemok.rules().get("siege", {}).get("kinds", ["veil_villager"])
	for i in _left:
		var at := Vector2(700 + (i * 331) % 1700, 1010 + (i * 97) % 230)
		var u := Brawler.create("undead", str(kinds[i % kinds.size()]), at, Color(0.38, 0.46, 0.36))
		u.downed.connect(_on_downed)
		world.add_child(u)
	for h: String in ["House3", "House5"]:
		var t := Interactable.new()
		t.kind = "npc"
		t.label_key = "PROMPT_FREE_VILLAGER"
		t.prompt_offset = Vector2(0, -60)
		t.position = (world.get_node(h) as Node2D).position + Vector2(0, 8)
		world.add_child(t)
		t.interacted.connect(func(_p: Player): _free(t))
		_trapped.append(t)
	DialogBox.play(get_tree(), "ch6_retake")
	_show()


func _show() -> void:
	QuestTracker.find(get_tree()).track(Buddlemok.QUEST)
	if _left > 0:
		QuestTracker.find(get_tree()).set_special("GOAL_RETAKE", _left)
	else:
		QuestTracker.find(get_tree()).set_special("GOAL_RETAKE_HOUSES", _trapped.size())


func _free(t: Interactable) -> void:
	_trapped.erase(t)
	var v := person("Villager", t.position + Vector2(0, 14), Color(0.55, 0.48, 0.4))
	SpeechBubble.say(v, "bark_villager_freed")
	t.queue_free()
	move(v, level.gate.outside_spot(), 2.6).finished.connect(v.queue_free)
	_show()
	_check()


func _on_downed(_who: Brawler, by_teo: bool) -> void:
	_left -= 1
	if by_teo:
		GameState.quests[Buddlemok.QUEST]["undead"] = int(GameState.quests[Buddlemok.QUEST]["undead"]) + 1
	_show()
	_check()


func _check() -> void:
	if _left > 0 or not _trapped.is_empty():
		return
	QuestTracker.find(get_tree()).untrack()
	await wait(2.0)
	while player.health.is_down():
		await wait(0.4)
	lock()
	await fade(1.0)
	for m in _folk:
		m.queue_free()
	player.global_position = level.gate.inside_spot()
	unlock()
	done()
