class_name Riven
extends Node2D
## 9장 — 물의 도시 리벤 (docs/script_review.md 9장, docs/art/maps/map_ch09.jpg). 서쪽 = 강과 나루, 북서 = 장터, 남서 = 피난민 천막,
## 가운데 = 교회(쉼터)와 그 옆 쇠문, 남동 = 술집 뒷골목, 북동 = 닫힌 북문.
## GameState.quests["M09A"]["stage"]: marta 마르타를 찾기 → malcolm 뒷골목으로 → gate 북문으로 → info 두 사람에게 묻기 → door 쇠문의 교회지기 → down 수로로 (M09)

const QUEST := "M09A"
const RESCUE := "M09"
const LAST := "M08"          # 끝난 퀘스트의 뒷일로 목표 한 줄만 보인다
const CLUE := "malcolm_confession"
const T := 32.0
const ALLEY_UNDEAD := [Vector2(69.4, 50.2), Vector2(75.6, 48.4), Vector2(83, 54.4)]
const MARKET := [Vector2(14.5, 24), Vector2(20.5, 24.6), Vector2(28, 25.4), Vector2(35, 28), Vector2(41.4, 26), Vector2(41.4, 33.6), Vector2(33.6, 33.4), Vector2(27, 32.6), Vector2(20.4, 32.4), Vector2(14.6, 32.6), Vector2(27.6, 20.6), Vector2(36, 18.4), Vector2(44.6, 19.4)]

@onready var player: Player = $World/Player
@onready var world: Node2D = $World
@onready var bram: Companion = $World/Bram
@onready var pip: Companion = $World/Pip
@onready var marta: QuestGiver = $World/Marta
@onready var innkeeper: QuestGiver = $World/Innkeeper
@onready var malcolm: TownPerson = $World/Malcolm
@onready var sexton: TownPerson = $World/Sexton
@onready var iron_door: IronGate = $World/IronDoor
@onready var door_use: Interactable = $World/DoorUse

var bali: BaliHelper
var _busy: bool = false
var _thief: Pickpocket


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 9)
	if not GameState.quests.has(LAST):
		GameState.quests[LAST] = {"goal": 0, "stage": "done", "done": true}
	QuestBook.entry(LAST)["done"] = true  # 시험 맵에서 바로 들어왔을 때도 목표 한 줄이 보이게
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {"goal": 0, "stage": "marta", "info": []}


func state() -> Dictionary:
	return GameState.quests[QUEST]


func stage() -> String:
	return str(state()["stage"])


func at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * T


func _ready() -> void:
	match SceneRouter.last_entrance:
		"cellar": player.global_position = at(46, 16.6)
		"waterway": player.global_position = at(63, 33)
		"alley": player.global_position = at(63.5, 41)
		"gate": player.global_position = at(85.5, 14)
	player.health.respawn_point = ($World/Campfire as Node2D).global_position + Vector2(0, 40)
	bram.place(player.global_position + Vector2(-46, 8))
	pip.place(player.global_position + Vector2(-80, -8))
	bali = BaliHelper.new()
	bali.name = "Bali"
	bali.position = player.global_position + Vector2(-34, 16)
	world.add_child(bali)
	($World/DockBack as Interactable).interacted.connect(func(_p: Player): _to_ferry())
	($World/CellarHatch as Interactable).interacted.connect(func(_p: Player): MapExit.leave(self, "res://scenes/levels/inn_cellar.tscn", ""))
	door_use.interacted.connect(func(_p: Player): MapExit.leave(self, "res://scenes/levels/waterway.tscn", "church"))
	malcolm.interacted.connect(func(_p: Player): _meet_malcolm())
	sexton.interacted.connect(func(_p: Player): _ask_sexton())
	marta.story = _marta_first
	innkeeper.story = _innkeeper_first
	marta.started.connect(_thief_out)
	if QuestBook.is_active("B09") and QuestBook.goal_index("B09") == 0:
		_thief_out()
	_set_stage(stage())
	MapExit.arrive(self)


func _to_ferry() -> void:
	await MapTravel.play(get_tree(), "riven_to_ferry")
	SceneRouter.go_to("res://scenes/levels/river_ferry.tscn", "riven")


## 이야기의 지금 자리에 맞춰 사람과 문을 놓는다
func _set_stage(s: String) -> void:
	state()["stage"] = s
	var after := ["marta", "malcolm", "gate", "info", "door", "down"].find(s)
	malcolm.can_talk = s == "malcolm"
	malcolm.enabled = malcolm.can_talk
	malcolm.visible = after <= 1
	sexton.can_talk = after >= 3
	sexton.enabled = sexton.can_talk
	door_use.enabled = s == "down"
	if s == "down":
		iron_door.open_now()
	($World/Apothecary as ShopKeeper).first_talk = "ch9_apothecary_first" if after >= 3 else ""
	if after >= 2:
		var crates := get_node_or_null("World/Crates")  # 술집 앞문 쪽 상자를 치워 큰길로 바로 나간다
		if crates:
			crates.queue_free()
	# 머리 위 표시: 노란 ! = 이야기, ? = 정보 (TownPerson.mark)
	marta.mark = "info" if s == "info" and not "marta" in state()["info"] else ("story" if s == "marta" else "")
	innkeeper.mark = "info" if s == "info" and not "innkeeper" in state()["info"] else ""
	malcolm.mark = "story" if s == "malcolm" else ""
	sexton.mark = "story" if s == "door" else ""
	sexton.mutter_id = "ch9_sexton_shut" if s == "info" else ("ch9_sexton_after" if QuestBook.is_done(RESCUE) else ("ch9_sexton_wait" if s == "down" else ""))
	var tracker := QuestTracker.find(get_tree())
	match s:
		"marta": tracker.track(LAST, "GOAL_FIND_MARTA")
		"malcolm":
			tracker.track(LAST, "GOAL_FIND_MALCOLM")
			_fill_alley()
		"gate": tracker.track(LAST, "GOAL_NORTH_GATE")
		"info":
			tracker.track(QUEST, "GOAL_ASK_WATERWAY")
			tracker.set_special("GOAL_ASK_WATERWAY", (state()["info"] as Array).size())
		"door": tracker.track(QUEST, "GOAL_IRON_DOOR")
		"down":
			if not QuestBook.is_done(RESCUE):
				tracker.track(RESCUE, "GOAL_PASTOR")
			else:
				tracker.untrack()


func _physics_process(_delta: float) -> void:
	if _busy or player.pose != "" or player.health.is_down():
		return
	if stage() == "marta" and player.global_position.distance_to(marta.global_position) < 5.0 * T:
		_play(RivenReunion.new(), "malcolm")
	elif stage() == "gate" and Rect2(at(83, 5), at(6, 6)).has_point(player.global_position):
		_play(RivenGate.new(), "info")


func _play(scene: RivenScene, next: String) -> void:
	_busy = true
	scene.level = self
	scene.finished.connect(func():
		_busy = false
		_set_stage(next))
	add_child(scene)


# ---------------------------------------------------------------- 조용한 구간: 술집 뒷골목으로 말콤 찾아가기

func _fill_alley() -> void:
	player.health.respawn_point = at(63.5, 41)
	for n in get_tree().get_nodes_in_group("alley_undead"):
		n.queue_free()
	for p: Vector2 in ALLEY_UNDEAD:
		var u := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Undead
		u.kind = "veil_sewer"
		u.body_color = Color(0.4, 0.52, 0.46)
		u.position = p * T
		u.add_to_group("alley_undead")
		world.add_child(u)


func _meet_malcolm() -> void:
	if _busy:
		return
	for n in get_tree().get_nodes_in_group("alley_undead"):
		n.queue_free()
	player.health.respawn_point = ($World/Campfire as Node2D).global_position + Vector2(0, 40)
	var q: Dictionary = GameData.get_quest(QUEST).get("quiet", {})
	if not GameState.flags.get("ch9_quiet_done", false):
		GameState.flags["ch9_quiet_done"] = true
		var xp := int(q.get("xp", 30))
		GameState.add_xp(xp)
		Toast.say(get_tree(), tr("TOAST_XP").replace("{n}", str(xp)))
		for item: String in q.get("items", {}):
			GameState.bag_add(item, int(q["items"][item]))
			Toast.say(get_tree(), "%s +%d" % [GameData.item_name(item), int(q["items"][item])])
	_play(RivenConfession.new(), "gate")


# ---------------------------------------------------------------- 북쪽 길 찾기

func _learn(who: String) -> bool:
	if stage() != "info" or who in state()["info"]:
		return false
	DialogBox.play(get_tree(), "ch9_info_" + who, func():
		(state()["info"] as Array).append(who)
		var e := QuestBook.entry(QUEST)
		e["notes"] = e.get("notes", []) + ["NOTE_" + who.to_upper()]
		var need := int(GameData.get_quest(QUEST).get("info_needed", 2))
		if (state()["info"] as Array).size() >= need:
			_set_stage("door")
		else:
			_set_stage("info"))
	return true


func _marta_first() -> bool:
	return stage() == "marta" or _learn("marta")


func _innkeeper_first() -> bool:
	return _learn("innkeeper")


func _ask_sexton() -> void:
	if stage() != "door":
		return
	DialogBox.play(get_tree(), "ch9_sexton", func():
		QuestBook.finish(QUEST)
		state()["done"] = true
		if not GameState.quests.has(RESCUE):
			GameState.quests[RESCUE] = {"goal": 0, "stage": "maze"}
		iron_door.open()
		_set_stage("down"))


# ---------------------------------------------------------------- 부 퀘스트 B09 리나의 주머니

func _thief_out() -> void:
	if is_instance_valid(_thief):
		return
	_thief = Pickpocket.new()
	_thief.name = "Pickpocket"
	for m: Vector2 in MARKET:
		_thief.spots.append(m * T)
	_thief.position = MARKET[3] * T
	world.add_child(_thief)
	_thief.caught.connect(func():
		DialogBox.play(get_tree(), "sub_b09_caught", func():
			QuestBook.next_goal("B09")
			_thief.queue_free()))
