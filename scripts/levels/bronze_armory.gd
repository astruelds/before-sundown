class_name BronzeArmory
extends Node2D
## 5장 — 십자가 동굴 아래 고대 무기고 (docs/script_review.md 5장, docs/game_data.md 13-9).
## 떨어진 곳 → 무기 받침 하나 (든 무기와 같은 종류) → 방패 든 청동기 전사 망자들 → 해의 자물쇠 → 돌문 너머 큰 방 (보스 자리).
## 아직 없는 것: 보스 청동기 전사, 봉인의 방. 그래서 떨어진 곳에 위로 돌아가는 임시 밧줄을 둔다.

const CAVE := "res://scenes/levels/cross_cave.tscn"

## 돌문 너머 큰 방 (여기 들어서면 "아직" 안내)
@export var boss_room: Rect2 = Rect2()

@onready var _player: Player = $World/Player

var _told: bool = false


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 5)
	if not GameState.quests.has(CrossCave.QUEST):
		GameState.quests[CrossCave.QUEST] = {"goal": 0}
	GameState.add_readable(MuralScene.CLUE)  # 시험 맵에서 바로 들어왔을 때도 단서를 볼 수 있게 (이미 있으면 그대로)


func _ready() -> void:
	QuestTracker.find(get_tree()).track(CrossCave.QUEST)
	($World/Rope as Interactable).interacted.connect(func(_p: Player): MapExit.leave(self, CAVE, "armory"))
	var look := $World/DoorLook as Interactable
	look.interacted.connect(func(_p: Player): ReadablePopup.find(get_tree()).open("mural_cross_cave"))
	look.enabled = not GameState.flags.get(($SunLock as SunLock).flag(), false) and "mural_cross_cave" in GameState.readables
	($SunLock as SunLock).solved.connect(func(): look.enabled = false)
	if SceneRouter.last_entrance == "fell":
		_player.pose = "climb"  # 떨어진 충격: 잠깐 못 움직인다
	await MapExit.arrive(self)
	if _player.pose == "climb":
		HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
		await get_tree().create_timer(0.4, false).timeout
		_player.pose = ""


func _physics_process(_delta: float) -> void:
	if not _told and boss_room.has_point(_player.global_position):
		_told = true
		Toast.say(get_tree(), tr("TOAST_BOSS_TODO"))
