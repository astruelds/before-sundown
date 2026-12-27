class_name BoarTrail
extends Node2D
## 6장 — 버들목으로 가는 산길 (docs/script_review.md 6장). 서쪽 = 동굴 뒤 숲길(1부가 끝나 돌아갈 수 없다), 동쪽 = 버들목.
## 길 가운데에 오면 새끼 멧돼지 다섯이 튀어나온다. 셋이 쓰러지면 둘은 달아나고(Boar 무리 규칙), 브람이 서두르자고 한다.

const QUEST := "M06A"

## 새끼들이 튀어나오는 자리 (맵 x가 여기를 넘으면)
@export var trigger_x: float = 850.0
## 수풀 자리 (새끼마다)
@export var bushes: PackedVector2Array = PackedVector2Array([Vector2(1100, 400), Vector2(1170, 470), Vector2(1210, 560), Vector2(1150, 660), Vector2(1060, 700)])

@onready var _player: Player = $World/Player
var _started: bool = false
var _pigs: Array[Boar] = []
var _over: bool = false


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 6)


func _ready() -> void:
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {"goal": 0, "stage": "trail", "boars": 0, "undead": 0}
	_started = GameState.quests[QUEST]["stage"] != "trail"
	QuestTracker.find(get_tree()).track(QUEST, "GOAL_TO_BUDDLEMOK")
	_player.health.respawn_point = _player.global_position
	MapExit.arrive(self)


func _physics_process(_delta: float) -> void:
	if not _started and _player.global_position.x > trigger_x:
		_started = true
		_spawn()
	if _started and not _over and not _pigs.is_empty():
		for p in _pigs:
			if is_instance_valid(p) and p.boar != Boar.B.FLEE and not p.is_dead():
				return
		_over = true
		GameState.quests[QUEST]["stage"] = "village"
		GameState.quests[QUEST]["boars"] = int(get_node("World").get_meta("herd_kills_path", 0))
		DialogBox.play(get_tree(), "ch6_piglets_bram", func(): QuestTracker.find(get_tree()).set_special("GOAL_TO_BUDDLEMOK"))


func _spawn() -> void:
	var n := int(GameData.quests_all.get("siege_buddlemok", {}).get("day", {}).get("piglets", {}).get("count", 5))
	for i in n:
		var b := (load("res://scenes/undead/boar.tscn") as PackedScene).instantiate() as Boar
		b.name = "Piglet%d" % (i + 1)
		b.kind = "beast_boar_piglet"
		b.herd = "path"
		b.body_color = Color(0.55, 0.4, 0.28)
		b.position = bushes[i % bushes.size()]
		b.hold = true
		$World.add_child(b)
		_pigs.append(b)
	QuestTracker.find(get_tree()).set_special("GOAL_PIGLETS")
	DialogBox.play(get_tree(), "ch6_piglets_pip", func():
		for b in _pigs:
			b.hold = false
			b.alert_to(_player.global_position))
