class_name FerryCrossing
extends StoryScene
## 8장 끝 — 선원 둘을 데리고 나루로 돌아와 강을 건넌다. 건너편 선착장의 망자를 배에서 뛰어내리며 짓밟고 기술 "플라잉 메테오"를 떠올린다
## (player.json sk_leap_strike.invent). 그 뒤 '미션 완료'. 여기까지가 지금 만든 이야기의 끝이다 (9장 리벤은 아직).

const SKILL := "sk_leap_strike"

var level: RiverFerry
var _riders: Array[Array] = []   # [몸, 배에서의 자리]


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _run() -> void:
	lock()
	QuestTracker.find(get_tree()).untrack()
	var at := level.door.global_position
	var s1 := person("Sailor1", at + Vector2(-16, 2), Color(0.3, 0.4, 0.55))
	var s2 := person("Sailor2", at + Vector2(18, 0), Color(0.34, 0.46, 0.5))
	player.global_position = at + Vector2(0, 46)
	await wait(0.5)
	await talk("ch8_sailors")
	await fade(1.0)
	# 나루: 배 앞
	var cap := level.captain
	cap.enabled = false
	var c := cap.global_position
	player.global_position = c + Vector2(-60, 26)
	s1.global_position = c + Vector2(-120, 6)
	s2.global_position = c + Vector2(-150, 34)
	level.bram.following = false
	level.pip.following = false
	level.bram.place(c + Vector2(-100, 52))
	level.pip.place(c + Vector2(-66, 66))
	player.aim_override = Vector2.RIGHT
	await fade(0.0)
	move(s1, c + Vector2(-30, 4), 3.0)
	await move(s2, c + Vector2(-34, 30), 3.0).finished
	await talk("ch8_board")
	await fade(1.0)
	for n in get_tree().get_nodes_in_group("refugee"):
		n.queue_free()
	var boat := level.boat
	_riders = [[s1, Vector2(-46, -6)], [s2, Vector2(46, -6)], [cap, Vector2(-92, -14)], [level.bram, Vector2(-14, -16)], [level.pip, Vector2(16, -14)], [player, Vector2(86, -12)]]
	player.collision_mask = 0
	_ride()
	boat.rowing = true
	var over := level.east_dock()
	var undead := Brawler.create("undead", "veil_drowned", over + Vector2(6, 0), Color(0.42, 0.55, 0.5))
	undead.hold = true
	undead.unbeatable = true
	undead.own_hp = 1.0
	world.add_child(undead)
	await fade(0.0)
	var t := create_tween()
	t.tween_property(boat, "global_position", Vector2(over.x - 210, boat.global_position.y), 7.0)
	await t.finished
	boat.rowing = false
	_riders.pop_back()  # 테오가 뛰어내린다
	SpeechBubble.say(player, "bark_dock_undead")
	await wait(0.9)
	undead.unbeatable = false
	var st := {"n": 1, "dmg": 2.2, "search_m": 9.0, "cone_deg": 120, "reach_m": 0.0, "leap_m": 6.0, "jump_s": 0.55, "jump_px": 22, "ring_m": 1.2}
	player.leap.start(Vector2.RIGHT, st)
	await wait(1.7)
	player.global_position = over + Vector2(-20, 0)
	await talk("ch8_meteor")
	GameState.learn_skill(SKILL)
	var slot: Variant = GameState.skill_slots.find_key(SKILL)
	Toast.say(get_tree(), tr("TOAST_NEW_SKILL").replace("{name}", SkillRules.title(SKILL)) \
		.replace("{key}", PlayerInteract.key_text("skill_" + str(slot)) if slot else "-"))
	_riders.clear()
	move(level.bram, over + Vector2(-60, 14), 2.6)
	await move(level.pip, over + Vector2(-92, -8), 2.6).finished
	level.state()["stage"] = "done"
	level.state()["done"] = true
	MissionResult.find(get_tree()).show_result(RiverFerry.QUEST, 0, {}, func(_c: String): _end())


func _ride() -> void:
	for r in _riders:
		(r[0] as Node2D).global_position = level.boat.global_position + (r[1] as Vector2)


func _process(_delta: float) -> void:
	if level.boat and not _riders.is_empty():
		_ride()


func _end() -> void:
	player.aim_override = Vector2.ZERO
	player.collision_mask = level.teo_mask
	level.bram.place(level.bram.global_position)
	level.pip.place(level.pip.global_position)
	level.bram.following = true
	level.pip.following = true
	level.captain.enabled = true
	unlock()
	Toast.say(get_tree(), tr("TOAST_STORY_SO_FAR"))
	done()
