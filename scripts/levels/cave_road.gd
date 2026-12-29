class_name CaveRoad
extends Node2D
## 5장 — 오크링 동쪽 숲길과 십자가 동굴 입구 (docs/script_review.md 5장 "상황", docs/art/maps/map_cave_ch05_21.jpg의 왼쪽 끝).
## 서쪽 끝 = 오크링, 가운데 = 숲길(발굴꾼 망자), 동쪽 = 수도사들의 십자가와 동굴 입구(쉼터: 기도·모닥불).
## 아이 엄마와 이야기하면 고대 십자가를 빌리고 퀘스트 M05가 시작되며, 그때부터 동굴에 들어갈 수 있다.
## 아이 둘을 데리고 나오면(입구 이름 "rescued") RescueScene → M05 완료. 그 뒤 브람에게 말을 걸면 신성력 이야기.
## 완료 창을 닫으면 길가에 망자 하나가 보이고, 다가가면 기술 "대쉬 차징"을 만든다 (BullMemory).
## 그 뒤 공터 동쪽에 숲길이 열려 동굴 뒤 숲길(forest_road)로 갈 수 있다.
## 동굴 안은 cross_cave. 동굴에서 나오면(입구 이름 "cave") 동굴 문 앞에 선다.

const QUEST := "M05"

@onready var _player: Player = $World/Player
@onready var _mother: TownPerson = $World/Mother
## 구출 뒤 브람이 서는 자리 (동굴 문에서 픽셀)
@export var bram_after: Vector2 = Vector2(-150, 150)

## 기술 장면의 망자가 서 있는 자리 (십자가 둥근 땅 바로 바깥 길)
@export var bull_at: Vector2 = Vector2(2180, 775)

## 구출 뒤 열리는 동쪽 숲길 (맵 좌표. 이 안의 나무를 치우고 흙길을 깐다)
@export var trail: Rect2 = Rect2(2976, 640, 224, 96)

@onready var _bram: TownPerson = $World/Bram
@onready var _pip: TownPerson = $World/Pip
@onready var _mouth: CaveMouth = $World/CaveMouth


func _enter_tree() -> void:
	# 자식(망자)이 깨어나기 전에 장을 맞춘다: 망자의 HP·공격력이 5장 값이 되게
	GameState.chapter = maxi(GameState.chapter, 5)


func _ready() -> void:
	_mother.interacted.connect(func(_p: Player): _on_mother())
	_mouth.interacted.connect(func(_p: Player): _on_mouth())
	_mouth.enabled = GameState.quests.has(QUEST)
	_mother.mark = "" if GameState.quests.has(QUEST) else "story"
	_mother.mutter_id = "ch5_mother_wait"
	_track()
	var rescued: bool = SceneRouter.last_entrance == "rescued" and GameState.flags.get(LostChildren.FLAG, "") == "found"
	if rescued or _is_home():
		_bram.global_position = _mouth.global_position + bram_after  # 함께 나왔다
		_pip.global_position = _bram.global_position + Vector2(58, 12)
	elif GameState.flags.get(MuralScene.FLAG, false):
		_bram.queue_free()  # 테오를 따라 동굴에 들어갔다
		_pip.queue_free()
	if SceneRouter.last_entrance in ["cave", "rescued"]:
		_player.global_position = _mouth.global_position + Vector2(0, 60)
		_player.health.respawn_point = _player.global_position
	elif SceneRouter.last_entrance == "east":
		_player.global_position = Vector2(trail.position.x - 40, trail.get_center().y)
		_player.health.respawn_point = _player.global_position
	if rescued or _is_home():
		_mother.mutter_id = "mother_home"  # 아이를 되찾았으니 걱정하는 말은 그만
		_mothers()[1].mutter_id = "mother2_home"
	if rescued:
		_rescue()
	elif _is_home():
		_after_rescue()
	MapExit.arrive(self)


func _is_home() -> bool:
	return GameState.flags.get(LostChildren.FLAG, "") == "home"


func _mothers() -> Array[TownPerson]:
	return [_mother, $World/Mother2 as TownPerson]


## 아이 둘을 데리고 나왔다
func _rescue() -> void:
	_mother.enabled = false
	_mouth.enabled = false
	var s := RescueScene.new()
	s.player = _player
	s.mothers = _mothers()
	s.pip = _pip
	for i in LostChildren.COLORS.size():
		var k := LostChildren.make_kid(i)
		k.position = _mouth.global_position + Vector2(-26 + 52 * i, 34)
		$World.add_child(k)
		s.kids.append(k)
	s.finished.connect(func():
		_mouth.enabled = true
		QuestTracker.find(get_tree()).complete()
		_bram_talks()
		MissionResult.find(get_tree()).show_result(QUEST, 0, {}, func(_c: String): _open_bull()))
	add_child(s)


## 다시 왔을 때: 아이들은 엄마 곁에 있다
func _after_rescue() -> void:
	_mother.enabled = false
	for i in LostChildren.COLORS.size():
		var k := LostChildren.make_kid(i)
		k.position = RescueScene.beside(_mothers()[i])
		$World.add_child(k)
	_bram_talks()
	_open_bull()


## 길가에 남은 망자 하나. 이미 배웠으면 없다
func _open_bull() -> void:
	_open_trail()
	if BullMemory.SKILL in GameState.skills_known:
		_goal_trail()
		return
	var tracker := QuestTracker.find(get_tree())
	tracker.track(QUEST, "GOAL_LONE_UNDEAD")
	var b := BullMemory.new()
	b.name = "BullMemory"
	b.world = $World
	b.player = _player
	b.position = bull_at
	b.finished.connect(_goal_trail)
	add_child(b)


func _goal_trail() -> void:
	QuestTracker.find(get_tree()).track(QUEST, "GOAL_BACK_TRAIL")


## 공터 동쪽 숲을 터서 동굴 뒤 숲길로 잇는다
func _open_trail() -> void:
	var walls := $World/Walls as TileMapLayer
	var ground := $Ground as TileMapLayer
	for cell in ground.get_used_cells():
		if trail.has_point(ground.map_to_local(cell)):
			walls.erase_cell(cell)
			ground.set_cell(cell, 0, Vector2i(2, 0))
	var exit := MapExit.new()
	exit.name = "ToForest"
	exit.size = Vector2(48, trail.size.y)
	exit.to_scene = "res://scenes/levels/forest_road.tscn"
	exit.entrance = "west"
	exit.position = Vector2(trail.end.x - 24, trail.get_center().y)
	add_child(exit)


func _bram_talks() -> void:
	if GameState.flags.get("ch5_bram_told", false):
		return
	_bram.dialogue_id = "ch5_bram_holy"
	_bram.mark = "info"
	_bram.enabled = true
	_bram.interacted.connect(func(_p: Player):
		GameState.flags["ch5_bram_told"] = true
		_bram.mark = "", CONNECT_ONE_SHOT)


func _track() -> void:
	var tracker := QuestTracker.find(get_tree())
	tracker.track(QUEST)
	if not GameState.quests.has(QUEST):
		tracker.set_special("GOAL_CAVE_MOTHER")


func _on_mother() -> void:
	if GameState.quests.has(QUEST):
		return
	DialogBox.play(get_tree(), "ch5_mother", func():
		var item: Dictionary = GameData.get_quest(QUEST).get("lend_item", {})
		var id := str(item.get("item", ""))
		GameState.equipment["accessory"] = {"id": id, "borrowed": true}
		GameState.equipment_changed.emit()
		GameState.quests[QUEST] = {"goal": 0}
		_mother.mark = ""
		_mouth.enabled = true
		Toast.say(get_tree(), tr("TOAST_BORROWED").replace("{name}", GameData.item_name(id)))
		_track())


func _on_mouth() -> void:
	MapExit.leave(self, "res://scenes/levels/cross_cave.tscn", "mouth")
