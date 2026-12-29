class_name DarkForest
extends Node2D
## 7장 — 어둠숲 (docs/script_review.md 7장, docs/art/maps/map_ch07.jpg). 서쪽 = 버들목, 가운데 = 버려진 사냥터 야영지, 동쪽 = 강가 나루.
## GameState.quests["M07"]["stage"]: find 사냥꾼 찾기 → wood 장작 10개 → fire 굽고 먹기 → night 불침번(NightWatch)
##   → return 버들목에 데려다주기(버들목 맵의 HuntersHome 장면) → done 야영지에서 다시 시작, 동쪽 길이 열린다

const QUEST := "M07"

@onready var player: Player = $World/Player
@onready var world: Node2D = $World
@onready var bram: Companion = $World/Bram
@onready var pip: Companion = $World/Pip
@onready var fire: NightCampFire = $World/Fire
@onready var hunter1: TownPerson = $World/Hunter1
@onready var hunter2: TownPerson = $World/Hunter2

var _wait_night: float = -1.0


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 7)
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {}
	GameState.quests[QUEST].merge({"goal": 0, "stage": "find", "kills": 0})


func state() -> Dictionary:
	return GameState.quests[QUEST]


static func rules() -> Dictionary:
	return GameData.get_quest(QUEST)


func _ready() -> void:
	match SceneRouter.last_entrance:
		"camp":
			player.global_position = fire.global_position + Vector2(80, 30)
		"east":
			player.global_position = ($ToRiver as Node2D).global_position + Vector2(-90, 0)
	bram.place(player.global_position + Vector2(-50, 6))
	pip.place(player.global_position + Vector2(-90, -4))
	player.health.respawn_point = player.global_position
	fire.enabled = false
	match str(state()["stage"]):
		"find":
			QuestTracker.find(get_tree()).track(QUEST, "GOAL_FIND_HUNTERS")
			hunter1.label_key = "PROMPT_TALK"
			hunter1.mark = "story"
			hunter2.mutter_id = "hunter2_trapped"
			hunter1.interacted.connect(func(_p: Player): _found(), CONNECT_ONE_SHOT)
			_block_east(true)
		"wood", "fire", "night":
			_camp_stage()
			_block_east(true)
		_:
			hunter1.queue_free()
			hunter2.queue_free()
			for n in world.get_children():
				if n is Undead:
					n.queue_free()
			QuestTracker.find(get_tree()).track("M08", "GOAL_TO_FERRY")
			_block_east(false)
	SubQuestPlaces.fill(self, "dark_forest")
	MapExit.arrive(self)


## 덫에 걸린 사냥꾼들을 찾았다 → 야영지로
func _found() -> void:
	hunter1.enabled = false
	hunter2.mutter_id = ""
	var s := StoryScene.new()
	s.player = player
	s.world = world
	add_child(s)
	s.lock()
	await s.talk("ch7_hunters")
	if GameState.quests.has("M06"):
		GameState.quests["M06"]["done"] = true
	state()["stage"] = "wood"
	await s.fade(1.0)
	player.global_position = fire.global_position + Vector2(60, 40)
	_camp_stage()
	var limit := float(rules().get("wood_before_dark_s", 420))
	if not GameState.is_night and TimeManager.remaining_s() > limit:
		TimeManager.set_remaining(limit)
	await s.fade(0.0)
	s.unlock()
	s.done()


func _camp_stage() -> void:
	player.health.respawn_point = fire.global_position + Vector2(60, 40)
	hunter1.enabled = false
	bram.following = false
	pip.following = false
	bram.place(fire.global_position + Vector2(-70, -20))
	pip.place(fire.global_position + Vector2(-60, 36))
	hunter1.global_position = fire.global_position + Vector2(70, -36)
	hunter1.mutter_id = "hunter1"
	hunter2.global_position = fire.global_position + Vector2(100, 4)
	if not world.has_node("TrapHunter"):  # 부 퀘스트를 맡기는 사냥꾼
		hunter2.visible = false
		world.add_child(QuestGiver.make("B07", "TrapHunter", hunter2.global_position, hunter2.body_color))
	fire.enabled = true
	state()["stage"] = "fire" if fire.lit else "wood"


func _process(delta: float) -> void:
	var stage := str(state()["stage"])
	if stage == "wood":
		var n := GameState.bag_count("firewood")
		var need := int(GameData.player.get("camp", {}).get("firewood_needed", 10))
		QuestTracker.find(get_tree()).track(QUEST, "GOAL_FIREWOOD" if n < need else "GOAL_LIGHT_FIRE")
		QuestTracker.find(get_tree()).set_special("GOAL_FIREWOOD" if n < need else "GOAL_LIGHT_FIRE", mini(n, need))
		if fire.lit:
			state()["stage"] = "fire"
			_wait_night = float(rules().get("supper_s", 90))
			QuestTracker.find(get_tree()).set_special("GOAL_SUPPER")
			DialogBox.play(get_tree(), "ch7_fire_lit")
	elif stage == "fire":
		if _wait_night < 0.0:
			_wait_night = float(rules().get("supper_s", 90))
			QuestTracker.find(get_tree()).track(QUEST, "GOAL_SUPPER")
		_wait_night -= delta
		# 함께 먹었거나, 저녁 시간이 다 되었으면 밤
		if fire._ate_day == GameState.day:
			_wait_night = minf(_wait_night, 2.5)
		if _wait_night <= 0.0 and not get_tree().paused and player.pose == "":
			state()["stage"] = "night"
			begin_night()


func begin_night() -> void:
	hunter2.visible = true
	if world.has_node("TrapHunter"):
		world.get_node("TrapHunter").queue_free()
	var s := NightWatch.new()
	s.level = self
	add_child(s)


## 나루 가는 길: 숲의 밤을 넘기기 전에는 핍이 말린다 (길목 막기)
func _block_east(on: bool) -> void:
	($ToRiver as MapExit).set_physics_process(not on)
	if not on:
		return
	var b := StaticBody2D.new()
	b.name = "EastBlock"
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 500)
	cs.shape = r
	b.add_child(cs)
	b.position = ($ToRiver as Node2D).global_position + Vector2(-60, 0)
	add_child(b)
