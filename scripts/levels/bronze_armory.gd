class_name BronzeArmory
extends Node2D
## 5장 — 십자가 동굴 아래 고대 무기고 (docs/script_review.md 5장, docs/game_data.md 13-9).
## 떨어진 곳 → 삭은 청동 무기 받침 셋 (장식) → 방패 든 청동기 전사 망자들 → 해의 자물쇠 → 돌문 너머 큰 방 (보스 청동기 전사) → 안쪽 돌문 너머 봉인의 방 (수도사의 유골과 첫 성물, MonkRemains)
##   → 받침 방 위쪽 틈의 아이 셋 (LostChildren) → 떨어진 곳에서 브람이 내려 준 밧줄 → 동굴 입구 (CaveRoad의 RescueScene).
## 보스: 방 깊이 들어서면 문이 닫히고 깨어난다. 쓰러지면 문 앞에서 다시 시작하고 보스는 HP 가득.
## 밧줄은 처음부터 있다: 아이들을 찾기 전에는 위층 동굴로 돌아간다.

## 보스를 쓰러뜨렸다 (다시 나오지 않는다)
const BOSS_FLAG := "ch5_bronze_boss_done"
## 보스 문 앞 체크포인트
const DOOR_SPOT := Vector2(1584, 980)
## 봉인의 방 문 앞 (시험 팻말 "봉인의 방")
const SEAL_SPOT := Vector2(1860, 640)
const OUTSIDE := "res://scenes/levels/cave_road.tscn"
const CAVE := "res://scenes/levels/cross_cave.tscn"

## 돌문 너머 큰 방 (여기 들어서면 보스가 깨어난다)
@export var boss_room: Rect2 = Rect2()

@onready var _player: Player = $World/Player

@onready var _boss: BronzeBoss = $World/Boss
@onready var _floor: BossFloor = $BossFloor
@onready var _gate: SunDoor = $World/BossGate
@onready var _seal_door: SunDoor = $World/SealDoor
@onready var _children: LostChildren = $World/Children

var _fighting: bool = false
var _losses: int = 0


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 5)
	if SceneRouter.last_entrance in ["boss", "seal"]:
		GameState.flags["puzzle_sun_lock_ch5"] = true  # 시험 팻말 "보스"·"봉인의 방": 해의 자물쇠를 푼 셈 친다
		GameState.flags[BOSS_FLAG] = SceneRouter.last_entrance == "seal"
		GameState.flags.erase(MonkRemains.FLAG)  # 다시 시험해 볼 수 있게
	if SceneRouter.last_entrance in ["boss", "seal", "children"]:
		GameState.flags.erase(LostChildren.FLAG)
		GameState.quests.erase(CrossCave.QUEST)
	if SceneRouter.last_entrance == "children":  # 시험 팻말 "아이 셋": 첫 성물까지 얻은 셈 친다
		GameState.flags["puzzle_sun_lock_ch5"] = true
		GameState.flags[BOSS_FLAG] = true
		GameState.flags[MonkRemains.FLAG] = "test"
	if not GameState.quests.has(CrossCave.QUEST):
		GameState.quests[CrossCave.QUEST] = {"goal": 0}
	GameState.add_readable(MuralScene.CLUE)  # 시험 맵에서 바로 들어왔을 때도 단서를 볼 수 있게 (이미 있으면 그대로)


func _ready() -> void:
	QuestTracker.find(get_tree()).track(CrossCave.QUEST)
	($World/Rope as Interactable).interacted.connect(func(_p: Player): _on_rope())
	($World/Monk as MonkRemains).finished.connect(_wait_for_children)
	_children.found.connect(_on_children_found)
	if GameState.flags.has(MonkRemains.FLAG):
		_wait_for_children()
	var look := $World/DoorLook as Interactable
	look.interacted.connect(func(_p: Player): ReadablePopup.find(get_tree()).open("mural_cross_cave"))
	look.enabled = not GameState.flags.get(($SunLock as SunLock).flag(), false) and "mural_cross_cave" in GameState.readables
	($SunLock as SunLock).solved.connect(func(): look.enabled = false)
	if GameState.flags.get(BOSS_FLAG, false):
		_boss.queue_free()
		_boss = null
		_seal_door.open_now()
	else:
		_boss.floor_fx = _floor
		_boss.defeated.connect(_on_boss_down)
		_player.health.respawned.connect(_on_respawned)
	if SceneRouter.last_entrance in ["boss", "seal"]:
		_player.global_position = DOOR_SPOT if SceneRouter.last_entrance == "boss" else SEAL_SPOT
		_player.health.respawn_point = _player.global_position
	if SceneRouter.last_entrance == "fell":
		_player.pose = "climb"  # 떨어진 충격: 잠깐 못 움직인다
	await MapExit.arrive(self)
	if _player.pose == "climb":
		HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
		await get_tree().create_timer(0.4, false).timeout
		_player.pose = ""


## 첫 성물을 얻었다: 이제 틈의 아이들을 찾을 수 있다
func _wait_for_children() -> void:
	if _children.can_be_found():
		_children.enabled = true
		QuestTracker.find(get_tree()).set_special("GOAL_CHILDREN_GAP")


func _on_children_found() -> void:
	var tracker := QuestTracker.find(get_tree())
	tracker.set_special("")
	tracker.complete()


func _on_rope() -> void:
	if GameState.flags.get(LostChildren.FLAG, "") != "found":
		MapExit.leave(self, CAVE, "armory")
	elif _children.all_near():
		MapExit.leave(self, OUTSIDE, "rescued")
	else:
		Toast.say(get_tree(), tr("TOAST_CHILDREN_FAR"))


func _physics_process(_delta: float) -> void:
	# 문에 끼지 않게 방 안으로 한 걸음 더 들어왔을 때 시작한다
	if not _fighting and _boss and not _boss.is_dead() and not _player.health.is_down() \
			and boss_room.grow_side(SIDE_BOTTOM, -56.0).has_point(_player.global_position):
		_start_fight()


func _start_fight() -> void:
	_fighting = true
	_player.health.respawn_point = DOOR_SPOT  # 보스 문 앞 체크포인트
	_gate.close()
	_floor.lit = true
	_boss.wake()
	var bar := HudBoss.find(get_tree())
	bar.open("BOSS_BRONZE_WARRIOR", float(GameData.undead_all.get("boss_rules", {}).get("phase2_at_hp", 0.5)))
	if not _boss.hp_changed.is_connected(bar.set_hp):
		_boss.hp_changed.connect(bar.set_hp)


## 테오가 쓰러졌다 문 앞에서 다시 일어났다: 보스는 HP 가득, 문은 열려 있다
func _on_respawned() -> void:
	if not _fighting:
		return
	_fighting = false
	_losses += 1
	_floor.stop()
	_floor.lit = false
	_boss.reset()
	_gate.open_now()
	HudBoss.find(get_tree()).close()
	if _losses >= int(GameData.undead_all.get("boss_rules", {}).get("hint_after_losses", 3)):
		SpeechBubble.say(_player, "bark_boss_bronze_hint")


func _on_boss_down() -> void:
	GameState.flags[BOSS_FLAG] = true
	_floor.stop()
	var xp := int(GameData.undead_all.get("bosses", {}).get("boss_bronze_warrior", {}).get("stats", {}).get("xp", 0))
	GameState.add_xp(xp)
	Toast.say(get_tree(), tr("TOAST_XP").replace("{n}", str(xp)))
	await get_tree().create_timer(1.6, false).timeout
	HudBoss.find(get_tree()).close()
	_gate.open()
	_seal_door.open()  # 안쪽 돌문: 봉인의 방
	Toast.say(get_tree(), tr("TOAST_SEAL_OPEN"))
