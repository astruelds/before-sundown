class_name Buddlemok
extends Node2D
## 6장 — 사냥꾼 마을 버들목 (docs/script_review.md 6장, quests.json siege_buddlemok). 가운데 = 울타리를 두른 촌장의 집, 동쪽 끝 = 무너진 폐교회.
## 이야기는 GameState.quests["M06A"]["stage"]로 이어진다:
##   village 문 두드리기 → boar 우두머리 멧돼지(BoarDay) → prep 해 지기 전 준비(SiegePrep) → siege 밤(SiegeNight)
##   → retake 다음 날 마을 되찾기(뚫렸을 때만) → morning 떠나는 아침 → done (M06 사냥꾼 찾기, 어둠숲으로)

const QUEST := "M06A"

@onready var player: Player = $World/Player
@onready var world: Node2D = $World
@onready var gate: YardGate = $World/Gate
@onready var bram: Companion = $World/Bram
@onready var pip: Companion = $World/Pip
var captain: TownPerson


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 6)
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {"goal": 0, "stage": "village", "boars": 0, "undead": 0}


func state() -> Dictionary:
	return GameState.quests[QUEST]


static func rules() -> Dictionary:
	return GameData.quests_all.get("siege_buddlemok", {})


func _ready() -> void:
	captain = TownPerson.new()
	captain.name = "Captain"
	captain.body_color = Color(0.32, 0.36, 0.5)
	captain.tall = 66.0
	captain.armed = true
	captain.can_talk = false
	world.add_child(captain)
	SubQuestPlaces.fill(self, "buddlemok")
	if SceneRouter.last_entrance == "east":
		player.global_position = ($ToForest as Node2D).global_position + Vector2(-90, 0)
		_party_beside(player.global_position + Vector2(-60, 0))
	player.health.respawn_point = player.global_position
	if str(GameState.quests.get("M07", {}).get("stage", "")) == "return":
		gate.passable = true
		var s := HuntersHome.new()
		s.level = self
		add_child(s)
		MapExit.arrive(self)
		return
	match str(state()["stage"]):
		"trail", "village", "boar":
			_begin_day()
		"prep", "siege":
			break_fence()
			settle_inside()
			begin_prep()
		"retake":
			break_fence()
			settle_inside()
			begin_retake()
		"morning":
			break_fence()
			settle_inside()
			begin_morning()
		_:
			settle_done()
	MapExit.arrive(self)


func _party_beside(at: Vector2) -> void:
	bram.place(at + Vector2(-20, 6))
	pip.place(at + Vector2(-52, -4))


func _begin_day() -> void:
	state()["stage"] = "village"
	captain.global_position = tower_spot()
	QuestTracker.find(get_tree()).track(QUEST, "GOAL_KNOCK")
	close_forest(true)
	gate.interacted.connect(_knock, CONNECT_ONE_SHOT)


func _knock(_p: Player) -> void:
	var d := BoarDay.new()
	d.level = self
	d.finished.connect(begin_prep)
	add_child(d)


## 망루 위
func tower_spot() -> Vector2:
	return ($World/Tower as Node2D).global_position + Vector2(0, 2)


func begin_prep() -> void:
	state()["stage"] = "prep"
	gate.passable = true
	close_forest(true)
	var s := SiegePrep.new()
	s.level = self
	s.finished.connect(begin_siege)
	add_child(s)


func begin_siege() -> void:
	state()["stage"] = "siege"
	var s := SiegeNight.new()
	s.level = self
	s.dawn.connect(func(held: bool):
		state()["stage"] = "morning" if held else "retake"
		if held:
			begin_morning()
		else:
			begin_retake())
	add_child(s)


func begin_retake() -> void:
	gate.passable = true
	close_forest(true)
	var s := SiegeRetake.new()
	s.level = self
	s.finished.connect(func():
		state()["stage"] = "morning"
		begin_morning())
	add_child(s)


func begin_morning() -> void:
	gate.passable = true
	var s := SiegeMorning.new()
	s.level = self
	s.finished.connect(func():
		state()["stage"] = "done"
		settle_done())
	add_child(s)


## 다 끝난 뒤의 마을: 새 울타리, 어둠숲 길이 열린다
func settle_done() -> void:
	gate.passable = true
	close_forest(false)
	captain.global_position = gate.global_position + Vector2(96, 60)
	captain.dialogue_id = "ch6_captain_after"
	captain.enabled = true
	bram.following = true
	pip.following = true
	if not GameState.quests.get("M07", {}).get("done", false):
		QuestTracker.find(get_tree()).track("M07", "GOAL_DARK_FOREST")


## 브람과 핍은 촌장 집 문 앞에, 자경단장은 마당에
func settle_inside() -> void:
	bram.following = false
	pip.following = false
	var door := ($World/ChiefHouse as Node2D).global_position
	bram.place(door + Vector2(-40, 26))
	pip.place(door + Vector2(40, 26))
	captain.global_position = gate.inside_spot() + Vector2(70, -10)


## 무너진 울타리: 낮에 박힌 횟수로 1곳 또는 2곳 (fence_hits_to_gaps)
func break_fence() -> void:
	for i in gap_count():
		var f := world.get_node_or_null("Gap" + "AB"[i])
		if f:
			f.queue_free()


func gap_count() -> int:
	return int(state().get("gaps", 1))


## 틈의 가운데 (맵 좌표)
func gap_at(i: int) -> Vector2:
	return [Vector2(41.5 * 32, 23.5 * 32), Vector2(53.5 * 32, 23.5 * 32)][i]


## 어둠숲 길: 퀘스트를 받기 전에는 막혀 있다 (길목 막기, game_data.md 13-1)
func close_forest(on: bool) -> void:
	var exit := $ToForest as MapExit
	exit.set_physics_process(not on)
	var had := get_node_or_null("ForestBlock")
	if on and had == null:
		var b := StaticBody2D.new()
		b.name = "ForestBlock"
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(16, 400)
		cs.shape = r
		b.add_child(cs)
		b.position = exit.global_position + Vector2(-60, 0)
		add_child(b)
	elif not on and had:
		had.queue_free()
