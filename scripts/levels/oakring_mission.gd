class_name OakringMission
extends Node2D
## 4장 오크링 마을 — "약탈자에게서 교회를 지켜라" (quests.json M04, docs/script_review.md 4장). 이 장면(oakring.tscn)의 맨 위 노드.
## 저녁의 도착(OakringArrival, 새 게임에서 한 번) → 밤의 교회 마당 → 핍과 작전 회의 → 잠입 → 교회로 돌아와 쉬기 → 아침 마을 되찾기(OakringMorning) → 묶인 약탈자 → 별 평가 → 종지기의 이야기.
## 목표가 끝났는지는 0.2초마다 지금 상태를 보고 판단한다(_goal_met). 순서를 조금 바꿔 해도 막히지 않게.
## 들켰을 때 (_caught, 미션은 끝까지 간다): 두목이 고함쳐 망자가 두목 건물로 몰리고 몇은 테오에게 온다
##   - 첫 지붕에서: 도망. 다른 지붕의 약탈자가 내려와 동료를 구해 달아난다 → 별 1개
##   - 두 번째 지붕에서: 지붕 위에서 정면 승부 → 별 2개까지, 가죽옷 없음
## 두목이 자유로울 때 (_chase_by_chief·_thrown_by_chief): 교회로 도망쳐도 실패 → 다시 시작하기 / 계속하기(새벽 난전, OakringDawn)
## 다 끝난 아침: 음식 상인이 좌판을 열고, 개울 둑에서 기술 "롤링 썬더"를 만든다 (CreekTumble)
## 그 뒤 동쪽 울타리가 열려 5장 숲길(cave_road)로 갈 수 있다. 다시 오면 싸움 없는 마을 (flags ch4_done)

const QUEST := "M04"

## 두목 건물에 다 왔다고 보는 거리 (미터, 두목 사다리에서)
@export var arrive_m: float = 3.0
## 교회로 도망쳐 온 뒤 실패 화면이 뜰 때까지 (초)
@export var fail_wait_s: float = 0.8
## 밤의 두목이 더 못 올라오는 선 (맵 y, 교회 앞 큰길. 망자에 막힌다)
@export var chief_north_limit: float = 1080.0
## 교회 마당 (여기 들어오면 도망 성공)
@export var yard: Rect2 = Rect2(1226, 484, 620, 424)
## 남은 항아리가 깨지는 소리가 들리는 거리 (미터, 시험값)
@export var last_jar_noise_m: float = 28.0
## 돌아온 망자가 모여 있을 자리의 흩어짐 (픽셀)
@export var gather_spread_px: float = 90.0
## 아침에 두목 건물 둘레에 남는 망자: 새벽에 이 거리 안에 있던 수 (미터, 시험값)
@export var morning_gather_m: float = 10.0

## 개울 둑의 망자가 서 있는 자리 (장이 끝난 아침)
@export var creek_at: Vector2 = Vector2(735, 760)

## 동쪽 숲길 울타리와 그 너머 (맵 좌표)
@export var east_road: Rect2 = Rect2(3008, 960, 64, 96)

## 도착 장면의 노을: 해가 지기까지 남은 시간 (초. 60 = 낮빛, 30 = 가장 붉음)
@export var evening_left_s: float = 46.0

@onready var _pip: TownPerson = $World/Pip
@onready var _ringer: TownPerson = $World/Ringer
@onready var _door: Interactable = $World/ChurchDoor
@onready var _ladders: Dictionary = {"roof1": $World/Ladder1, "roof2": $World/Ladder2, "roof3": $World/Ladder3}
@onready var _jars: JarPile = $World/JarPile
@onready var _chief: RoofRaider = $World/Chief

var spotted: bool = false     # 한 번이라도 들켰다 (덤 "그림자처럼"을 못 받는다)
var _bali: BaliHelper
var _state: String = "before" # [arrive(도착 장면)] → before(작전 전) → night(잠입) → [escape(두목에게서 도망)] → rest(쉬는 중) → morning(마을 되찾기) / dawn(난전) → over
var max_stars: int = 3        # 들키면 줄어든다
var _fleeing: bool = false    # 첫 지붕에서 들켜 도망치는 중 (교회에 가면 쉴 수 있다)
var _fighting: String = ""    # 정면 승부 중인 지붕
var _no_leather: bool = false # 지붕 2에서 들켰다: 가죽옷 없음
var _escape_reason: String = ""
var _check_left: float = 0.0
var _got_leather: bool = false
var _told_gate: bool = false

static var _start_items: Dictionary = {}  # 다시 시작할 때 되돌릴 가방·퀵슬롯·장비


func _enter_tree() -> void:
	if GameState.flags.get("ch4_done", false):
		return  # 되찾은 마을에 다시 왔다: 장도 시간도 그대로
	# 자식(망자)이 깨어나기 전에 장과 밤을 맞춘다: 망자의 HP·공격력이 4장 값이 되게
	GameState.chapter = 4
	var arrive: bool = not GameState.flags.get("ch4_arrived", false)
	TimeManager.start_phase(not arrive)
	if arrive:
		TimeManager.set_remaining(evening_left_s)


func _ready() -> void:
	SubQuestPlaces.fill(self, "oakring")
	if GameState.flags.get("ch4_done", false):
		SubQuestPlaces.fill(self, "oakring_after")
		_come_back()
		return
	if _start_items.is_empty():
		_start_items = {"bag": GameState.bag.duplicate(true), "quick": GameState.quick_items.duplicate(true),
			"equipment": GameState.equipment.duplicate(true)}
	GameState.quests.erase(QUEST)
	_pip.mark = "story"  # 작전 회의
	_pip.interacted.connect(func(_p: Player): _on_pip())
	_ringer.mutter_id = "ch4_ringer_before"
	_door.interacted.connect(func(p: Player): _on_door(p))
	for n in [$World/WallLadderIn, $World/WallLadderOut]:
		n.enabled = false
	for r in _raiders(""):
		r.noticed.connect(_on_noticed)
	var chief_ladder: Ladder = _ladders["roof3"]
	chief_ladder.thudded.connect(func(): _chase_by_chief("ch4_chief_shout"))
	for t in ["roof1", "roof2"]:
		(_ladders[t] as Ladder).thudded.connect(_caught.bind(t))
	_jars.noise_m = last_jar_noise_m
	_jars.broke.connect(_on_jar_broke)
	TimeManager.phase_changed.connect(_on_phase)
	_player().health.respawned.connect(func(): _fail(_escape_reason if _state == "escape" else "FAIL_CAUGHT", _player().health.fade_s + 0.5))
	_bali = BaliHelper.new()  # 밤에는 교회 마당에 남아 브람 곁을 지킨다
	_bali.name = "BaliYard"
	_bali.position = $World/Bram.position + Vector2(44, 12)
	_bali.process_mode = Node.PROCESS_MODE_DISABLED
	$World.add_child(_bali)
	if not GameState.flags.get("ch4_arrived", false):
		_arrive()


# ---------------------------------------------------------------- 저녁의 도착

func _arrive() -> void:
	_state = "arrive"
	_door.enabled = false
	var a := OakringArrival.new()
	a.name = "Arrival"
	a.world = $World
	a.player = _player()
	a.pip = _pip
	a.bram = $World/Bram
	a.ringer = _ringer
	a.bali = _bali
	a.ladders = _ladders
	a.finished.connect(func():
		GameState.flags["ch4_arrived"] = true
		_state = "before"
		_door.enabled = true
		var tracker := QuestTracker.find(get_tree())
		tracker.track(QUEST)
		tracker.set_special("GOAL_TALK_PIP"))
	add_child(a)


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
		return
	DialogBox.play(get_tree(), "ch4_before_plan", func():
		PlanWindow.find(get_tree()).open(QUEST, func(_a: Dictionary):
			DialogBox.play(get_tree(), "ch4_plan_close", _go)))


func _go() -> void:
	_state = "night"
	_pip.mark = ""
	_pip.mutter_id = "ch4_plan_close"
	_ringer.mutter_id = "ch4_ringer_night"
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
	if _check_left <= 0.0 and _state not in ["over", "arrive"]:
		_check_east_gate()
	if _check_left > 0.0 or _state not in ["night", "escape"]:
		return
	_check_left = 0.2
	if _state == "escape":
		if _home_safe():
			_fail(_escape_reason)
		return
	if not spotted:
		for u in get_tree().get_nodes_in_group("targetable"):
			if u is Undead and not u is Brawler and (u as Undead).awareness() == "alerted":
				spotted = true
				print("오크링: 망자에게 들켰다 (덤 없음)")
				break
	# 사다리 눕히기는 그 지붕의 일을 다 마친 뒤에만 (올라가기 전에 눕혀 길이 막히지 않게)
	_ladders["roof1"].can_lay = _cleared("roof1")
	_ladders["roof2"].can_lay = _cleared("roof2") and _jars.count == 0
	_jars.active = _cleared("roof2")
	if _cleared("roof2") and not _got_leather and not _no_leather:
		_got_leather = true  # 가죽은 덜그럭거리지 않아 밤에도 챙긴다 (loot_rule_ko)
		GameState.bag_add("armor_leather")
		Toast.say(get_tree(), "%s +1" % GameData.item_name("armor_leather"))
	var tracker := QuestTracker.find(get_tree())
	# 두목의 지붕에 올라섰다: 밤의 두목은 이길 수 없다
	var p := _player()
	if p.is_elevated() and p.pose == "" and _on_roof($World/Roof3):
		_thrown_by_chief()
		return
	# 두목의 사다리를 그냥 두고 지붕 1·2를 다 재웠다: 항아리 소리가 끊겨 두목이 내려온다
	if _cleared("roof1") and _cleared("roof2") and not _ladders["roof3"].is_laid:
		_chase_by_chief("ch4_chief_quiet")
		return
	if _fleeing:
		tracker.set_special("GOAL_FLEE_REST" if _home_safe() else "GOAL_FLEE")
		return
	if _fighting != "" and _cleared(_fighting):
		_fighting = ""
		tracker.set_special("")
	if _goal_met(tracker.current_number()):
		tracker.complete()


func _on_roof(house: RoofHouse) -> bool:
	return house.roof_rect().grow(4).has_point(_player().global_position)


## 교회 마당 안에 내려섰나
func _home_safe() -> bool:
	var p := _player()
	return p.pose == "" and not p.is_elevated() and yard.has_point(p.global_position)


## 목표 번호(quests.json goals_ko, 1부터)를 마쳤나
func _goal_met(n: int) -> bool:
	match n:
		1: return _ladders["roof3"].is_laid or (not _player().is_elevated() and \
			_player().global_position.distance_to(_ladders["roof3"].global_position) <= arrive_m * NoiseBus.METER)
		2: return _ladders["roof3"].is_laid
		3: return _cleared("roof1")
		4: return _cleared("roof2")
		5: return _jars.count == 0
	return false  # 6 = 교회에서 쉬기 (_on_door)


## 남은 항아리가 깨졌다: 망자들이 그 둘레로 가서 머문다
func _on_jar_broke(left: int) -> void:
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and not u is Brawler and u.global_position.distance_to(_jars.target) <= last_jar_noise_m * NoiseBus.METER:
			u.settle_near(_jars.target + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * gather_spread_px)
	if left == 0 and _jars_to_chief():
		SpeechBubble.say(_chief, "ch4_chief_trapped")


func _on_noticed(who: RoofRaider) -> void:
	if who.team != "roof3":
		_caught(who.team)


# ---------------------------------------------------------------- 들켰을 때 (quests.json caught)

## 그 지붕에서 들켰다 (타이밍 바를 놓침, 사다리 쿵)
func _caught(team: String) -> void:
	if _state != "night" or _fleeing or _fighting != "":
		return
	spotted = true
	if not _ladders["roof3"].is_laid:
		_chase_by_chief("ch4_chief_shout")  # 두목이 아직 자유롭다
		return
	_shout()
	var other := "roof2" if team == "roof1" else "roof1"
	if not _cleared(other):
		max_stars = 1
		_fleeing = true
		print("오크링: 첫 지붕에서 들킴 → 도망")
		QuestTracker.find(get_tree()).set_special("GOAL_FLEE")
		_rescue(other, team)
		return
	max_stars = mini(max_stars, 2)
	print("오크링: 두 번째 지붕에서 들킴 → 정면 승부")
	if _cleared(team):
		return  # 이미 다 재운 뒤 사다리만 쿵: 싸울 사람은 없다
	_fighting = team
	if team == "roof2":
		_no_leather = true
	QuestTracker.find(get_tree()).set_special("GOAL_FIGHT_ROOF")
	for r in _raiders(team):
		if not r.is_out:
			_fight_on_roof(r, $World/Roof1 if team == "roof1" else $World/Roof2)


## 두목의 고함: 거리의 망자가 두목 건물로 몰리고, 가까운 몇 마리는 테오에게 온다
func _shout() -> void:
	SpeechBubble.say(_chief, "ch4_chief_shout")
	_pip.global_position = Vector2(1480, 894)  # 담 위에서 내다본다
	get_tree().create_timer(1.2, false).timeout.connect(func():
		if _state in ["night", "escape"]:
			SpeechBubble.say(_pip, "ch4_pip_run"))
	NoiseBus.make_noise(_chief.global_position, float(GameData.player.get("noise_lure", {}).get("shout_noise_m", 18.0)))
	var at := _player().global_position
	var list: Array[Undead] = []
	for n in get_tree().get_nodes_in_group("targetable"):
		if n is Undead and not n is Brawler:
			list.append(n)
	list.sort_custom(func(a: Undead, b: Undead) -> bool:
		return a.global_position.distance_to(at) < b.global_position.distance_to(at))
	var few := int(GameData.get_quest(QUEST).get("caught", {}).get("undead_to_teo", 2))
	for i in list.size():
		if i < few:
			list[i].alert_to(at)
		else:
			list[i].settle_near($JarToChief.global_position + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * gather_spread_px)


## 다른 지붕의 약탈자들이 내려와 사다리를 다시 세우고 동료를 구한다 (테오가 멀어진 뒤)
func _rescue(from_team: String, to_team: String) -> void:
	var from_l: Ladder = _ladders[from_team]
	var to_l: Ladder = _ladders[to_team]
	for r in _raiders(from_team):
		r.is_alert = true  # 항아리 던지기를 그만둔다
	while is_inside_tree() and _state == "night" and _player().global_position.distance_to(to_l.global_position) < 7.0 * NoiseBus.METER:
		await get_tree().create_timer(0.3, false).timeout
	if not is_inside_tree() or _state != "night":
		return
	var i := 0
	for r in _raiders(from_team):
		if r.is_out:
			continue
		var t := r.create_tween()
		t.tween_interval(i * 0.8)
		var at := r.global_position
		for to: Vector2 in [from_l._top(), from_l.global_position + Vector2(0, 14), to_l.global_position + Vector2(20 + i * 30, 18)]:
			t.tween_property(r, "global_position", to, at.distance_to(to) / (2.4 * NoiseBus.METER))
			at = to
		if i == 0:
			t.tween_callback(func():
				if to_l.is_laid:
					to_l.stand_up())
		i += 1


## 지붕 위 정면 승부: 서 있던 약탈자를 싸우는 몸(Brawler)으로 바꾼다. 쓰러지면 기절한 모습으로 되돌린다
func _fight_on_roof(r: RoofRaider, house: RoofHouse) -> void:
	r.is_alert = true
	r.visible = false
	var b := _fighter("human_looter", r.global_position, r.body_color)
	b.roof = house
	b.no_loot = true
	b.downed.connect(func(who: Brawler, _by: bool):
		await get_tree().create_timer(0.9, false).timeout
		if is_instance_valid(r):
			r.global_position = who.global_position
			r.visible = true
			r.is_out = true
			who.queue_free())
	$World.add_child(b)


func _fighter(kind: String, at: Vector2, col: Color) -> Brawler:
	return Brawler.create("raider", kind, at, col)


# ---------------------------------------------------------------- 두목이 자유로울 때 (quests.json fail)

## 두목이 지붕에서 내려와 쫓는다. 교회까지 도망치거나 붙잡히면 실패
func _chase_by_chief(line: String) -> void:
	if _state != "night":
		return
	_escape("FAIL_THUD", "GOAL_ESCAPE_CHIEF")
	_shout()
	SpeechBubble.say(_chief, line)
	var rule: Dictionary = GameData.get_quest(QUEST).get("fail", {}).get("chief_night", {})
	await get_tree().create_timer(float(rule.get("start_delay_s", 1.5)), false).timeout
	if _state != "escape":
		return
	_chief.visible = false
	var b := _fighter("human_looter_chief", _ladders["roof3"].global_position + Vector2(0, 16), _chief.body_color)
	b.name = "ChiefDown"
	b.is_chief = true
	b.unbeatable = true
	b.only_teo = true
	b.no_loot = true
	b.north_limit = chief_north_limit
	$World.add_child(b)


## 두목의 지붕에 올라갔다: 도끼자루에 맞아 지붕 아래로 나가떨어진다. 두목은 몰려든 망자 때문에 못 내려온다
func _thrown_by_chief() -> void:
	_escape("FAIL_CHIEF", "GOAL_ESCAPE_ROOF")
	_chief.notice()
	await get_tree().create_timer(0.5, false).timeout
	if _state != "escape":
		return
	var p := _player()
	var l: Ladder = _ladders["roof3"]
	if l._climber:
		l._release(p, p.global_position)
	($World/Roof3 as RoofHouse).leave()
	p.pose = "climb"  # 떨어지는 동안 못 움직인다
	p.set_elevated(1.0)
	var rule: Dictionary = GameData.get_quest(QUEST).get("fail", {}).get("chief_night", {})
	GameState.energy = maxf(1.0, GameState.energy - GameState.energy_max * float(rule.get("throw_hp_pct", 0.3)))
	p.health.hp_changed.emit(GameState.energy, GameState.energy_max)
	HitFeel.spawn_impact(p.get_parent(), p.global_position + Vector2(0, -30), "heavy", 3)
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	var t := create_tween()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(p, "global_position", l.global_position + Vector2(70, 40), 0.35)
	await t.finished
	p.pose = ""
	p.set_elevated(0.0)
	_shout()


func _escape(reason: String, goal: String) -> void:
	spotted = true
	_state = "escape"
	add_to_group(PlaceMusic.HORDE_GROUP)  # 쫓기는 싸움 음악
	_escape_reason = reason
	print("오크링: 탈출 — ", tr(reason))
	QuestTracker.find(get_tree()).set_special(goal)


# ---------------------------------------------------------------- 돌아와 쉬기, 끝

func _on_door(p: Player) -> void:
	if _state not in ["before", "night"]:
		return
	if _fleeing:
		_rest(p)
		return
	if _state != "night" or not (_cleared("roof1") and _cleared("roof2") and _jars.count == 0):
		SpeechBubble.say(p, "bark_not_yet")
		return
	if not (_ladders["roof1"].is_laid and _ladders["roof2"].is_laid):
		SpeechBubble.say(p, "bark_ladders_left")
		return
	_rest(p)


func _rest(p: Player) -> void:
	_stop_chase_music()
	_state = "rest"
	p.health.sleep_at(_door.global_position + Vector2(0, 40))  # 화면이 깜깜한 사이 아침이 된다 → _on_phase


func _on_phase(night: bool) -> void:
	if night:
		return
	if _state in ["night", "escape"]:
		_fail("FAIL_DAWN")
	elif _state == "rest":
		_go_morning()


## 화면이 깜깜하다: 밤의 망자를 치우고 두목 건물 둘레의 무리로 바꿔 세운다
func _go_morning() -> void:
	_state = "morning"
	var stars := mini(max_stars, 3 if _jars_to_chief() else 2)
	var near := 0
	for n in get_tree().get_nodes_in_group("targetable"):
		if n is Undead and not n is Brawler and n.global_position.distance_to($JarToChief.global_position) <= morning_gather_m * NoiseBus.METER:
			near += 1
	_clear_night()
	if _fleeing:  # 부하들은 두목을 버려 두고 새벽에 달아났다
		for r in _raiders(""):
			if r != _chief:
				r.queue_free()
	if stars < 3:  # 담은 무너지지 않았지만 금이 더 커졌다
		($World/WallSouthCracked as StoneWall).worse = true
	QuestTracker.find(get_tree()).track(QUEST)
	var m := OakringMorning.new()
	m.name = "Morning"
	m.world = $World
	m.player = _player()
	m.chief_only = _fleeing
	add_child(m)
	m.prepare(near, $JarToChief.global_position)
	m.finished.connect(func(xp: int): _finish(stars, {"bonus": not spotted, "extra_xp": xp}))
	await get_tree().create_timer(_player().health.fade_s + 0.7, true).timeout  # 화면이 밝아진 뒤
	m.start()


## 끝: 우물가 (WellMorning) → 별 보상 → 종지기의 이야기 → 자유롭게 걷기
func _finish(stars: int, opts: Dictionary) -> void:
	_state = "over"
	QuestTracker.find(get_tree()).untrack()
	GameState.quests[QUEST]["stars"] = stars
	GameState.quests[QUEST]["done"] = true
	var w := WellMorning.new()
	w.name = "WellMorning"
	w.player = _player()
	w.world = $World
	w.well = $World/Well
	w.pip = _pip
	w.bram = $World/Bram
	add_child(w)
	await w.finished
	MissionResult.find(get_tree()).show_result(QUEST, stars, opts, func(_choice: String):
		DialogBox.play(get_tree(), "ch4_ringer_reward", func():
			GameState.flags["ch4_done"] = true
			Toast.say(get_tree(), tr("TOAST_MERCHANT_OPEN"))
			_open_village()))


## 되찾은 마을: 음식 상인, 개울 둑의 장면, 동굴로 가는 동쪽 숲길
func _open_village() -> void:
	_state = "over"
	_ringer.mutter_id = "ringer"
	for n in [$World/WallLadderIn, $World/WallLadderOut]:
		n.enabled = true
	($World/FoodMerchant as FoodMerchant).open_stall()
	_open_east_road()
	_open_creek()


## 5장 맵에서 돌아왔다: 싸움은 끝났고 망자도 약탈자도 없다. 브람과 핍은 동굴 입구에 있다
func _come_back() -> void:
	_clear_night()
	for r in _raiders(""):
		r.queue_free()
	for who: Node2D in [_pip, $World/Bram]:
		who.queue_free()
	var p := _player()
	p.global_position = east_road.get_center() - Vector2(130, 0)
	p.health.respawn_point = p.global_position
	_open_village()
	MapExit.arrive(self)


## 동쪽 숲길의 울타리를 연다 (game_data.md 13-1: 교회를 지키면 자경단이 길을 알려 준다)
func _open_east_road() -> void:
	var walls := $World/Walls as TileMapLayer
	for cell in walls.get_used_cells():
		if east_road.has_point(walls.map_to_local(cell)):
			walls.erase_cell(cell)
	var guard := TownPerson.new()
	guard.name = "RoadGuard"
	guard.armed = true
	guard.body_color = Color(0.5, 0.45, 0.35)
	guard.can_talk = false
	guard.mutter_id = "ch4_road_guard"
	guard.position = east_road.position + Vector2(-90, -14)
	$World.add_child(guard)
	var exit := MapExit.new()
	exit.name = "ToCave"
	exit.to_scene = "res://scenes/levels/cave_road.tscn"
	exit.entrance = "west"
	exit.position = east_road.get_center() + Vector2(20, 0)
	add_child(exit)
	_goal_cave()


func _goal_cave() -> void:
	var tracker := QuestTracker.find(get_tree())
	tracker.track(QUEST, "GOAL_GO_CAVE")


## 울타리가 닫혀 있을 때 다가가면 까닭을 말한다 (한 번 벗어나야 다시)
func _check_east_gate() -> void:
	var near: bool = _player().global_position.distance_to(Vector2(east_road.position.x, east_road.get_center().y)) < 2.5 * NoiseBus.METER
	if near and not _told_gate:
		SpeechBubble.say(_player(), "bark_east_gate")
	_told_gate = near


## 개울 둑의 망자: 다가가면 테오가 굴러떨어지며 "롤링 썬더"를 만든다. 이미 배웠으면 없다
func _open_creek() -> void:
	if CreekTumble.SKILL in GameState.skills_known:
		return
	var tracker := QuestTracker.find(get_tree())
	tracker.track(QUEST, "GOAL_CREEK")
	var c := CreekTumble.new()
	c.name = "CreekTumble"
	c.world = $World
	c.player = _player()
	c.position = creek_at
	c.finished.connect(_goal_cave)
	add_child(c)


## 실패: 잠시 뒤 실패 화면 → 다시 시작하기(작전 회의부터) / 계속하기(새벽 난전)
func _fail(reason_key: String, wait_s: float = -1.0) -> void:
	_stop_chase_music()
	if _state not in ["night", "escape"]:
		return
	_state = "over"
	print("오크링 실패: ", tr(reason_key))
	QuestTracker.find(get_tree()).untrack()
	await get_tree().create_timer(fail_wait_s if wait_s < 0.0 else wait_s, false).timeout
	MissionResult.find(get_tree()).show_fail(QUEST, func(c: String):
		if c == "continue":
			_go_dawn()
		else:
			_restart(), [], tr(reason_key))


func _restart() -> void:
	GameState.bag = _start_items["bag"].duplicate(true)
	GameState.quick_items = _start_items["quick"].duplicate(true)
	GameState.equipment = _start_items["equipment"].duplicate(true)
	GameState.energy = GameState.energy_max
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- 계속하기: 새벽 난전

func _go_dawn() -> void:
	_state = "dawn"
	var d := OakringDawn.new()
	d.name = "Dawn"
	d.world = $World
	d.player = _player()
	add_child(d)
	d.finished.connect(func(xp: int): _finish(1, {"continued": true, "extra_xp": xp}))
	d.begin(_clear_for_dawn)


## 난전 준비: 약탈자는 싸우는 몸으로 바뀌므로 치우고, 담의 막힌 바닥도 열어 준다
func _clear_for_dawn() -> void:
	_clear_night()
	for r in _raiders(""):
		r.queue_free()
	$ClickFloors/BlockWallSouthCracked.blocked = false
	TimeManager.start_phase(false)
	QuestTracker.find(get_tree()).track(QUEST)
	QuestTracker.find(get_tree()).set_special("GOAL_DAWN")


## 화면이 깜깜할 때: 밤의 망자를 치우고 사람들을 아침 자리로
func _clear_night() -> void:
	for n in get_tree().get_nodes_in_group("targetable"):
		n.queue_free()
	for l: Ladder in _ladders.values():
		l.enabled = false
		l.set_physics_process(false)
	for n: Node in [$World/WallLadderIn, $World/WallLadderOut, _door, _jars]:
		n.set("enabled", false)
	_jars.active = false
	for v in $World.get_children():
		if str(v.name).begins_with("Villager"):
			v.queue_free()  # 싸우는 몸으로 바뀐다
	if is_instance_valid(_bali):
		_bali.queue_free()  # 난전의 발리는 따로 나온다
	for who: TownPerson in [_pip, _ringer]:
		who.enabled = false
		who.mutter_id = ""
		SpeechBubble.clear(who)
	_pip.global_position = Vector2(1580, 740)
	_ringer.global_position = Vector2(1500, 780)
	var p := _player()
	p.set_elevated(0.0)
	p.velocity = Vector2.ZERO


func _stop_chase_music() -> void:
	if is_in_group(PlaceMusic.HORDE_GROUP):
		remove_from_group(PlaceMusic.HORDE_GROUP)
