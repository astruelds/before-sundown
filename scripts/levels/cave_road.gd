class_name CaveRoad
extends Node2D
## 5장 — 오크링 동쪽 숲길과 십자가 동굴 입구 (docs/script_review.md 5장 "상황", docs/art/maps/map_cave_ch05_21.jpg의 왼쪽 끝).
## 서쪽 끝 = 오크링, 가운데 = 숲길(발굴꾼 망자), 동쪽 = 수도사들의 십자가와 동굴 입구(쉼터: 기도·모닥불).
## 아이 엄마와 이야기하면 고대 십자가를 빌리고 퀘스트 M05가 시작되며, 그때부터 동굴에 들어갈 수 있다.
## 동굴 안은 cross_cave. 동굴에서 나오면(입구 이름 "cave") 동굴 문 앞에 선다.

const QUEST := "M05"

@onready var _player: Player = $World/Player
@onready var _mother: TownPerson = $World/Mother
@onready var _mouth: CaveMouth = $World/CaveMouth


func _enter_tree() -> void:
	# 자식(망자)이 깨어나기 전에 장을 맞춘다: 망자의 HP·공격력이 5장 값이 되게
	GameState.chapter = maxi(GameState.chapter, 5)


func _ready() -> void:
	_mother.interacted.connect(func(_p: Player): _on_mother())
	_mouth.interacted.connect(func(_p: Player): _on_mouth())
	_mouth.enabled = GameState.quests.has(QUEST)
	_track()
	if GameState.flags.get(MuralScene.FLAG, false):
		$World/Bram.queue_free()  # 테오를 따라 동굴에 들어갔다
	if SceneRouter.last_entrance == "cave":
		_player.global_position = _mouth.global_position + Vector2(0, 60)
		_player.health.respawn_point = _player.global_position
	MapExit.arrive(self)


func _track() -> void:
	var tracker := QuestTracker.find(get_tree())
	tracker.track(QUEST)
	if not GameState.quests.has(QUEST):
		tracker.set_special("GOAL_CAVE_MOTHER")


func _on_mother() -> void:
	if GameState.quests.has(QUEST):
		DialogBox.play(get_tree(), "ch5_mother_wait")
		return
	DialogBox.play(get_tree(), "ch5_mother", func():
		var item: Dictionary = GameData.get_quest(QUEST).get("lend_item", {})
		var id := str(item.get("item", ""))
		GameState.equipment["accessory"] = {"id": id, "borrowed": true}
		GameState.equipment_changed.emit()
		GameState.quests[QUEST] = {"goal": 0}
		_mouth.enabled = true
		Toast.say(get_tree(), tr("TOAST_BORROWED").replace("{name}", GameData.item_name(id)))
		_track())


func _on_mouth() -> void:
	MapExit.leave(self, "res://scenes/levels/cross_cave.tscn", "mouth")
