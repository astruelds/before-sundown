class_name CrossCave
extends Node2D
## 5장 — 십자가 동굴 안, 첫 구역 (docs/art/maps/map_cave_ch05_21.jpg의 왼쪽 절반).
## 입구 → 갈림길: 북쪽 = 발굴꾼 야영지(망자, 낡은 보급굴) / 남쪽 = 박쥐 굴 → 두 길이 동쪽 큰 굴에서 만난다.
##   야영지: 발굴꾼 망자는 빛을 보고 온다. 박쥐 굴: 변이 박쥐는 빛과 소리에 깬다 → 빛을 끄고 살금 지나가면 자고 있다.
## 아직 없는 것: 벽화의 방, 꺼지는 바닥, 무기고와 보스, 봉인의 방, 아이 셋 (막힌 곳에 안내만).

const QUEST := "M05"

## 아직 만들지 않은 다음 구역 앞 (이 안에 들어오면 안내 한 번)
@export var next_area: Rect2 = Rect2(2650, 380, 130, 200)

var _told: bool = false


func _enter_tree() -> void:
	# 자식(망자)이 깨어나기 전에 장을 맞춘다: 망자의 HP·공격력이 5장 값이 되게
	GameState.chapter = maxi(GameState.chapter, 5)
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {"goal": 0}  # 시험 맵에서 바로 들어왔을 때


func _ready() -> void:
	QuestTracker.find(get_tree()).track(QUEST)
	MapExit.arrive(self)


func _physics_process(_delta: float) -> void:
	var here := next_area.has_point(($World/Player as Player).global_position)
	if here and not _told:
		Toast.say(get_tree(), tr("TOAST_CAVE_NEXT_TODO"))
	_told = here
