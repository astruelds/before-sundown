class_name RiverFerry
extends Node2D
## 8장 — 강가 나루 (docs/script_review.md 8장, docs/art/maps/map_ch08.jpg). 서쪽 = 옥수수밭, 가운데 = 나루와 배, 북쪽 = 둑길과 창고, 강 건너 = 리벤 쪽 선착장.
## GameState.quests["M08"]["stage"]: corn 도착 → go 선원 찾으러 → free 강도를 다 물리침, 문 열기 → done 강을 건넜다

const QUEST := "M08"
const THIEVES := [["door", Vector2(57.5, 8.2)], ["door", Vector2(60, 8.6)], ["door", Vector2(62.5, 8.2)], ["lookout", Vector2(76, 7.5)], ["rest", Vector2(50.5, 6.2)]]
const JARS := [Vector2(51.6, 8.6), Vector2(52.9, 6.8), Vector2(50.4, 9.6)]

@onready var player: Player = $World/Player
@onready var world: Node2D = $World
@onready var bram: Companion = $World/Bram
@onready var pip: Companion = $World/Pip
@onready var captain: TownPerson = $World/Captain
@onready var door: Interactable = $World/WarehouseDoor
@onready var boat: FerryBoat = $World/Boat

var _thieves: Array[Thief] = []
var _drowned: Array[Brawler] = []
var _fighting: bool = false
var teo_mask: int = 0   # 테오가 부딪히는 층 (배에서 내린 뒤 되돌린다)


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 8)
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {"goal": 0, "stage": "corn"}


func state() -> Dictionary:
	return GameState.quests[QUEST]


static func rules() -> Dictionary:
	return GameData.get_quest(QUEST)


func _ready() -> void:
	teo_mask = player.collision_mask
	var stage := str(state()["stage"])
	if stage == "done":
		player.global_position = east_dock() + Vector2(60, 0)
	bram.place(player.global_position + Vector2(-50, 6))
	pip.place(player.global_position + Vector2(-90, -4))
	player.health.respawn_point = ($World/Chapel as Node2D).global_position + Vector2(0, 60)
	player.health.respawned.connect(_on_respawn)
	door.enabled = false
	door.interacted.connect(func(_p: Player): _open_door())
	captain.interacted.connect(func(_p: Player): _captain())
	captain.mutter_id = "ch8_captain_wait"
	captain.serves = stage == "done"  # 강을 건넌 뒤에는 언제든 리벤까지 태워 준다
	NoiseBus.noise_made.connect(_on_noise)
	match stage:
		"corn":
			QuestTracker.find(get_tree()).track(QUEST, "GOAL_CAPTAIN")
			captain.mark = "story"
		"go":
			_start_warehouse()
		"free":
			_free()
		"done":
			for n in get_tree().get_nodes_in_group("refugee"):
				n.queue_free()
	SubQuestPlaces.fill(self, "river_ferry")
	MapExit.arrive(self)


func _exit_tree() -> void:
	JarPickup.give_back()


func east_dock() -> Vector2:
	return ($EastDock as Node2D).global_position


## 배를 타고 리벤으로 (대륙 지도 장면)
func to_riven() -> void:
	await MapTravel.play(get_tree(), "ferry_to_riven")
	SceneRouter.go_to("res://scenes/levels/riven.tscn", "dock")


func _captain() -> void:
	match str(state()["stage"]):
		"corn":
			captain.enabled = false
			DialogBox.play(get_tree(), "ch8_captain", func():
				captain.enabled = true
				captain.mark = ""
				state()["stage"] = "go"
				_start_warehouse())
		"done":
			DialogBox.play(get_tree(), "ch8_captain_later", to_riven)


# ---------------------------------------------------------------- 창고 앞 강도 다섯

func _start_warehouse() -> void:
	QuestTracker.find(get_tree()).track(QUEST, "GOAL_WAREHOUSE")
	bram.following = false
	pip.following = false
	bram.place(captain.global_position + Vector2(-70, 40))
	pip.place(captain.global_position + Vector2(-110, 20))
	_fighting = false
	for t in _thieves + _drowned:
		if is_instance_valid(t):
			t.queue_free()
	_thieves.clear()
	_drowned.clear()
	for e: Array in THIEVES:
		var t := Thief.make_thief((e[1] as Vector2) * 32.0, e[0])
		if e[0] == "lookout":
			t.beat = PackedVector2Array([Vector2(76, 7.5) * 32.0, Vector2(70, 5.5) * 32.0])
		t.alarmed.connect(_alarm)
		t.downed.connect(_on_down)
		world.add_child(t)
		_thieves.append(t)
	for n in get_tree().get_nodes_in_group("ferry_jar"):
		n.queue_free()
	for at: Vector2 in JARS:
		var j := JarPickup.new()
		j.position = at * 32.0
		j.add_to_group("ferry_jar")
		world.add_child(j)


func _on_respawn() -> void:
	if str(state()["stage"]) == "go":
		JarPickup.give_back()
		_start_warehouse()


## 들켰다: 살아 있는 강도가 모두 덤빈다
func _alarm() -> void:
	if _fighting:
		return
	_fighting = true
	var told := false
	for t in _thieves:
		if is_instance_valid(t) and t.state == HitBody.State.STAND:
			t.wake_up()
			if not told:
				told = true
				SpeechBubble.say(t, "bark_thief_alarm")
	QuestTracker.find(get_tree()).set_special("GOAL_THIEVES")


## 항아리가 깨졌다 (ThrownStone → make_lure). 어디에 떨어졌나에 따라 셋 중 하나
func _on_noise(at: Vector2, _radius: float) -> void:
	if NoiseBus.lure_look_s <= 0.0 or str(state()["stage"]) != "go" or not GameState.flags.has("jar_swapped"):
		return
	if int(GameState.quick_items.get("5", {}).get("count", 0)) <= 0:
		JarPickup.give_back()
	if _fighting:
		return
	var rule: Dictionary = rules().get("thieves", {}).get("jar", {})
	for t in _thieves:
		if is_instance_valid(t) and t.state == HitBody.State.STAND and t.global_position.distance_to(at) <= float(rule.get("too_close_m", 5)) * NoiseBus.METER:
			_alarm()  # 너무 가까웠다: 던진 사람을 바로 본다
			return
	if WaterArea.distance(get_tree(), at) > float(rule.get("shore_m", 2)) * NoiseBus.METER:
		Toast.say(get_tree(), tr("TOAST_JAR_DRY"))
		return
	_lure(at)


## 물가에서 쨍그랑: 강도들이 보러 가고, 물속 망자가 기어 나온다 → 서로 엉킨다
func _lure(at: Vector2) -> void:
	_fighting = true
	print("항아리: 물가 %s" % at.round())
	QuestTracker.find(get_tree()).set_special("GOAL_TANGLE")
	var rule: Dictionary = rules().get("thieves", {}).get("jar", {})
	var spot := _land_near(at)
	var first := true
	for t in _thieves:
		if is_instance_valid(t) and t.state == HitBody.State.STAND:
			t.go_look(spot + Vector2(randf_range(-40, 40), randf_range(-30, 30)))
			if first:
				first = false
				SpeechBubble.say(t, "bark_thief_what")
	await get_tree().create_timer(float(rule.get("undead_after_s", 3.0)), false).timeout
	for i in int(rule.get("undead", 4)):
		var u := Brawler.create("undead", "veil_drowned", spot + Vector2(-14 + 26 * (i % 2), -50 + 34 * i), Color(0.42, 0.55, 0.5))
		u.downed.connect(_on_down)
		world.add_child(u)
		_drowned.append(u)
	# 강도가 물가에 닿으면(또는 한참 지나면) 엉킨다
	var left := 12.0
	while left > 0.0:
		await get_tree().create_timer(0.2, false).timeout
		left -= 0.2
		if _thieves.any(func(t: Variant): return is_instance_valid(t) and t.state == HitBody.State.STAND and t.global_position.distance_to(spot) < 110.0):
			break
	for t in _thieves:
		if is_instance_valid(t) and t.state == HitBody.State.STAND:
			t.tangled = true
			t.wake_up()


func _land_near(at: Vector2) -> Vector2:
	return ($WestShore as Node2D).global_position if at.x < 53 * 32 else at + Vector2(0, -50)


func _on_down(_who: Brawler, _by_teo: bool) -> void:
	await get_tree().create_timer(0.3, false).timeout
	if str(state()["stage"]) != "go":
		return
	for t in _thieves + _drowned:
		if is_instance_valid(t) and t.hp > 0.0:
			return
	state()["stage"] = "free"
	_free()


func _free() -> void:
	JarPickup.give_back()
	QuestTracker.find(get_tree()).track(QUEST, "GOAL_CALL_SAILORS")
	door.enabled = true


# ---------------------------------------------------------------- 선원들과 강 건너기

func _open_door() -> void:
	door.enabled = false
	var s := FerryCrossing.new()
	s.level = self
	add_child(s)
