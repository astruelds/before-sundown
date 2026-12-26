class_name OakringMission
extends Node2D
## 4장 오크링 마을 — "약탈자에게서 교회를 지켜라" (quests.json M04, docs/script_review.md 4장). 이 장면(oakring.tscn)의 맨 위 노드.
## 2단계까지 만든 것: 밤의 교회 마당 → 핍과 작전 회의 → 잠입 → 교회로 돌아와 쉬기 → 아침 별 평가.
## 목표가 끝났는지는 0.2초마다 지금 상태를 보고 판단한다(_goal_met). 순서를 조금 바꿔 해도 막히지 않게.
## 아직 없는 것 (3·4단계): 들킨 뒤의 갈래, 실패 뒤 "계속하기", 낮의 마을 되찾기.
##   그때까지는 들키거나 실패하면 모두 "다시 시작하기"(작전 회의부터)로 간다.

const QUEST := "M04"

## 두목 건물에 다 왔다고 보는 거리 (미터, 두목 사다리에서)
@export var arrive_m: float = 3.0
## 들킨 뒤 실패 화면이 뜰 때까지 (초). 두목의 고함을 볼 틈
@export var fail_wait_s: float = 2.0
## 남은 항아리가 깨지는 소리가 들리는 거리 (미터, 시험값)
@export var last_jar_noise_m: float = 28.0
## 돌아온 망자가 모여 있을 자리의 흩어짐 (픽셀)
@export var gather_spread_px: float = 90.0

@onready var _pip: TownPerson = $World/Pip
@onready var _ringer: TownPerson = $World/Ringer
@onready var _door: Interactable = $World/ChurchDoor
@onready var _ladders: Dictionary = {"roof1": $World/Ladder1, "roof2": $World/Ladder2, "roof3": $World/Ladder3}
@onready var _jars: JarPile = $World/JarPile
@onready var _chief: RoofRaider = $World/Chief

var spotted: bool = false     # 한 번이라도 들켰다 (덤 "그림자처럼"을 못 받는다)
var _state: String = "before" # before(작전 전) → night(잠입) → rest(쉬는 중) → over
var _check_left: float = 0.0
var _got_leather: bool = false

static var _start_items: Dictionary = {}  # 다시 시작할 때 되돌릴 가방·퀵슬롯


func _enter_tree() -> void:
	# 자식(망자)이 깨어나기 전에 장과 밤을 맞춘다: 망자의 HP·공격력이 4장 값이 되게
	GameState.chapter = 4
	TimeManager.start_phase(true)


func _ready() -> void:
	if _start_items.is_empty():
		_start_items = {"bag": GameState.bag.duplicate(true), "quick": GameState.quick_items.duplicate(true)}
	GameState.quests.erase(QUEST)
	_pip.interacted.connect(func(_p: Player): _on_pip())
	_ringer.interacted.connect(func(_p: Player):
		DialogBox.play(get_tree(), "ch4_ringer_before" if _state == "before" else "ch4_ringer_night"))
	_door.interacted.connect(func(p: Player): _on_door(p))
	for n in [$World/WallLadderIn, $World/WallLadderOut]:
		n.enabled = false
	for r in _raiders(""):
		r.noticed.connect(_on_noticed)
	var chief_ladder: Ladder = _ladders["roof3"]
	chief_ladder.thudded.connect(func(): _fail("FAIL_THUD"))
	for t in ["roof1", "roof2"]:
		(_ladders[t] as Ladder).thudded.connect(func(): spotted = true)
	_jars.noise_m = last_jar_noise_m
	_jars.broke.connect(_on_jar_broke)
	TimeManager.phase_changed.connect(_on_phase)
	_player().health.respawned.connect(func(): _fail("FAIL_CAUGHT", _player().health.fade_s + 0.5))


func _player() -> Player:
	return $World/Player as Player


## 한 지붕의 약탈자들 ("" = 모두)
func _raiders(team: String) -> Array[RoofRaider]:
	var out: Array[RoofRaider] = []
	for n in get_tree().get_nodes_in_group("roof_raider"):
		var r := n as RoofRaider
		if r and (team == "" or r.team == team):
			out.append(r)
	return out


func _cleared(team: String) -> bool:
	return _raiders(team).all(func(r: RoofRaider) -> bool: return r.is_out)


# ---------------------------------------------------------------- 작전 회의

func _on_pip() -> void:
	if _state != "before":
		DialogBox.play(get_tree(), "ch4_plan_close")
		return
	DialogBox.play(get_tree(), "ch4_before_plan", func():
		PlanWindow.find(get_tree()).open(QUEST, func(_a: Dictionary):
			DialogBox.play(get_tree(), "ch4_plan_close", _go)))


func _go() -> void:
	_state = "night"
	QuestTracker.find(get_tree()).track(QUEST)
	for n in [$World/WallLadderIn, $World/WallLadderOut]:
		n.enabled = true
	_jars.target = ($JarToChief if _jars_to_chief() else $JarToCreek).global_position


## 작전에서 고른 답의 칸 (quests.json planning)
func _answer(choice: String) -> Dictionary:
	var plan: Dictionary = GameState.quests.get(QUEST, {}).get("plan", {})
	for c: Dictionary in GameData.get_quest(QUEST).get("planning", {}).get("choices", []):
		if c.get("id", "") == choice:
			for a: Dictionary in c.get("answers", []):
				if a.get("id", "") == plan.get(choice, ""):
					return a
	return {}


## 별 셋이 되는 작전 = 남은 항아리를 두목 건물 쪽으로
func _jars_to_chief() -> bool:
	return bool(_answer("rest").get("three_stars", false))


# ---------------------------------------------------------------- 밤 잠입

func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0 or _state != "night":
		return
	_check_left = 0.2
	if not spotted:
		for u in get_tree().get_nodes_in_group("targetable"):
			if u is Undead and (u as Undead).awareness() == "alerted":
				spotted = true
				print("오크링: 망자에게 들켰다 (덤 없음)")
				break
	# 사다리 눕히기는 그 지붕의 일을 다 마친 뒤에만 (올라가기 전에 눕혀 길이 막히지 않게)
	_ladders["roof1"].can_lay = _cleared("roof1")
	_ladders["roof2"].can_lay = _cleared("roof2") and _jars.count == 0
	_jars.active = _cleared("roof2")
	if _cleared("roof2") and not _got_leather:
		_got_leather = true  # 가죽은 덜그럭거리지 않아 밤에도 챙긴다 (loot_rule_ko)
		GameState.bag_add("armor_leather")
		Toast.say(get_tree(), "%s +1" % GameData.item_name("armor_leather"))
	# 두목의 지붕에 올라섰다: 밤의 두목은 이길 수 없다
	var p := _player()
	if p.is_elevated() and p.pose == "" and p.global_position.distance_to(_chief.global_position) < 6.0 * NoiseBus.METER \
			and ($World/Roof3 as RoofHouse).roof_rect().grow(4).has_point(p.global_position):
		_chief.notice()
		_fail("FAIL_CHIEF")
		return
	# 두목의 사다리를 그냥 두고 지붕 1·2를 다 재웠다: 항아리 소리가 끊겨 두목이 내려온다
	if _cleared("roof1") and _cleared("roof2") and not _ladders["roof3"].is_laid:
		SpeechBubble.say(_chief, "ch4_chief_quiet")
		_fail("FAIL_THUD")
		return
	var tracker := QuestTracker.find(get_tree())
	if _goal_met(tracker.current_number()):
		tracker.complete()


## 목표 번호(quests.json goals_ko, 1부터)를 마쳤나
func _goal_met(n: int) -> bool:
	match n:
		1: return _ladders["roof3"].is_laid or (not _player().is_elevated() and \
			_player().global_position.distance_to(_ladders["roof3"].global_position) <= arrive_m * NoiseBus.METER)
		2: return _ladders["roof3"].is_laid and str(_answer("first").get("id", "")) != "chief"
		3: return _cleared("roof1")
		4: return _cleared("roof2")
		5: return _jars.count == 0
	return false  # 6 = 교회에서 쉬기 (_on_door)


## 남은 항아리가 깨졌다: 망자들이 그 둘레로 가서 머문다
func _on_jar_broke(left: int) -> void:
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and u.global_position.distance_to(_jars.target) <= last_jar_noise_m * NoiseBus.METER:
			u.settle_near(_jars.target + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * gather_spread_px)
	if left == 0 and _jars_to_chief():
		SpeechBubble.say(_chief, "ch4_chief_trapped")


func _on_noticed(who: RoofRaider) -> void:
	spotted = true
	if who.team == "roof3":
		return  # 두목의 지붕은 _physics_process가 맡는다
	SpeechBubble.say(_chief, "ch4_chief_shout")
	NoiseBus.make_noise(_chief.global_position, float(GameData.player.get("noise_lure", {}).get("shout_noise_m", 18.0)))
	_fail("FAIL_SPOTTED")


# ---------------------------------------------------------------- 돌아와 쉬기, 끝

func _on_door(p: Player) -> void:
	if _state == "over":
		return
	if _state != "night" or not (_cleared("roof1") and _cleared("roof2") and _jars.count == 0):
		SpeechBubble.say(p, "bark_not_yet")
		return
	if not (_ladders["roof1"].is_laid and _ladders["roof2"].is_laid):
		SpeechBubble.say(p, "bark_ladders_left")
		return
	_state = "rest"
	p.health.sleep_at(_door.global_position + Vector2(0, 40))  # 화면이 깜깜한 사이 아침이 된다 → _on_phase


func _on_phase(night: bool) -> void:
	if night:
		return
	if _state == "night":
		_fail("FAIL_DAWN")
	elif _state == "rest":
		_state = "over"
		QuestTracker.find(get_tree()).untrack()
		var stars := 3 if _jars_to_chief() else 2
		GameState.quests[QUEST]["stars"] = stars
		GameState.quests[QUEST]["done"] = true
		await get_tree().create_timer(_player().health.fade_s + 0.7, true).timeout  # 화면이 밝아진 뒤
		MissionResult.find(get_tree()).show_result(QUEST, stars, {"bonus": not spotted})


## 실패: 잠시 뒤 실패 화면 → 작전 회의부터 다시 (3단계에서 갈래가 생긴다)
func _fail(reason_key: String, wait_s: float = -1.0) -> void:
	if _state in ["over", "rest"]:
		return
	_state = "over"
	print("오크링 실패: ", tr(reason_key))
	QuestTracker.find(get_tree()).untrack()
	await get_tree().create_timer(fail_wait_s if wait_s < 0.0 else wait_s, false).timeout
	MissionResult.find(get_tree()).show_fail(QUEST, func(_c: String): _restart(), ["restart"], tr(reason_key))


func _restart() -> void:
	GameState.bag = _start_items["bag"].duplicate(true)
	GameState.quick_items = _start_items["quick"].duplicate(true)
	GameState.energy = GameState.energy_max
	get_tree().reload_current_scene()
