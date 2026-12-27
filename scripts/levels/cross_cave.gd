class_name CrossCave
extends Node2D
## 5장 — 십자가 동굴 안 (docs/art/maps/map_cave_ch05_21.jpg의 왼쪽과 위).
## 입구 → 갈림길: 북쪽 = 발굴꾼 야영지(망자, 낡은 보급굴) / 남쪽 = 박쥐 굴 → 두 길이 동쪽 큰 굴에서 만난다
##   → 벽화의 방 (MuralScene, 단서 2) → 꺼지는 바닥 (CrumbleFloor) → 아래 = 고대 무기고
##   야영지: 발굴꾼 망자는 빛을 보고 온다. 박쥐 굴: 변이 박쥐는 빛과 소리에 깬다 → 빛을 끄고 살금 지나가면 자고 있다.
## 아직 없는 것: 고대 무기고와 보스, 봉인의 방, 아이 셋 (떨어지면 안내 뒤 구멍 앞으로 돌아온다).

const QUEST := "M05"

## 벽화 장면이 시작되는 거리 (벽화 아래 가운데에서 미터)
@export var mural_m: float = 8.0
## 이 거리 안에 쫓아오는 적이 있으면 장면을 미룬다 (미터)
@export var calm_m: float = 10.0

@onready var _player: Player = $World/Player
@onready var _mural: MuralWall = $World/Murals
@onready var _bram: TownPerson = $World/Bram
@onready var _look: Interactable = $World/MuralLook
@onready var _crumble: CrumbleFloor = $CrumbleFloor

var _bram_wait: Vector2
var _in_scene: bool = false


func _enter_tree() -> void:
	# 자식(망자)이 깨어나기 전에 장을 맞춘다: 망자의 HP·공격력이 5장 값이 되게
	GameState.chapter = maxi(GameState.chapter, 5)
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {"goal": 0}  # 시험 맵에서 바로 들어왔을 때


func _ready() -> void:
	QuestTracker.find(get_tree()).track(QUEST)
	_bram_wait = _bram.global_position
	var seen: bool = GameState.flags.get(MuralScene.FLAG, false)
	_bram.visible = seen
	_look.enabled = seen
	_look.interacted.connect(func(_p: Player): DialogBox.play(get_tree(), "ch5_mural_again"))
	_crumble.fell.connect(_on_fell)
	_crumble.set_physics_process(seen)  # 벽화를 보기 전에는 무너지지 않는다
	MapExit.arrive(self)


func _physics_process(_delta: float) -> void:
	if _in_scene or GameState.flags.get(MuralScene.FLAG, false):
		return
	if _player.global_position.distance_to(_mural.global_position) <= mural_m * NoiseBus.METER and _ready_for_scene():
		_start_scene()


func _ready_for_scene() -> bool:
	if _player.pose != "" or _player.is_hidden() or _player.dodge.is_rolling() or _player.health.is_down() \
			or not _player.attack.can_cancel() or _player.quick.is_using() or DialogBox.find(get_tree()).is_open():
		return false
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and u.awareness() == "alerted" and u.global_position.distance_to(_player.global_position) <= calm_m * NoiseBus.METER:
			return false
	return true


func _start_scene() -> void:
	_in_scene = true
	var s := MuralScene.new()
	s.player = _player
	s.mural = _mural
	s.bram = _bram
	s.bram_from = ($BramFrom as Node2D).global_position
	s.bram_to = _bram_wait
	s.finished.connect(func():
		_in_scene = false
		_crumble.set_physics_process(true)
		_look.enabled = true)
	add_child(s)


## 바닥이 꺼져 떨어졌다. 고대 무기고는 다음 단계에서 만든다 → 지금은 구멍 앞으로 되돌린다
func _on_fell() -> void:
	var fade := ScreenFade.new()
	add_child(fade)
	fade.cover()
	Toast.say(get_tree(), tr("TOAST_ARMORY_TODO"))
	_player.global_position = _bram_wait + Vector2(-40, 0)
	_crumble.release(_player)
	_crumble.reset()
	await get_tree().create_timer(0.8, false).timeout
	await fade.to(0.0)
	fade.queue_free()
