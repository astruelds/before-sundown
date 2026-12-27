class_name NightWatch
extends StoryScene
## 7장 밤 — 불침번 (quests.json M07 night, player.json camp). 테오가 불을 지키는 동안 일행은 모닥불 둘레에서 잔다 (CampSleeper).
##   시간표(watch)대로 손님이 온다: beasts = 보통 짐승(횃불을 들고 다가가면 달아남), ambush = 불을 무서워하지 않는 것들(동료 깨우기)
##   마지막 손님은 사냥꾼 망자 해리. 성물로 보내 주면 먼지가 되고, 새벽이 온다.
## 불이 꺼지면 늑대가 다가온다 (NightCampFire 규칙).

## 손님이 나타나는 자리 (불에서 칸): 야영지로 들어오는 길목들
@export var paths: PackedVector2Array = PackedVector2Array([Vector2(-8, -7), Vector2(9, -7), Vector2(11, 1), Vector2(-9, 5)])

var level: DarkForest
var _t: float = 0.0
var _next: int = 0
var _guests: Array[Undead] = []
var _harry: HunterUndead
var _sleepers: Array[CampSleeper] = []
var _woke_told: bool = false
var _going: bool = false


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _night() -> Dictionary:
	return DarkForest.rules().get("night", {})


func _run() -> void:
	lock()
	await talk("ch7_night_watch")
	await fade(1.0)
	if not GameState.is_night:
		TimeManager.start_phase(true)
	for n in world.get_children():
		if n is Undead:
			n.queue_free()
	var f := level.fire.global_position
	level.fire.burn_left_s = maxf(level.fire.burn_left_s, 60.0)
	if not level.fire.lit:
		level.fire.set_lit(true)
	var list := [[level.bram, "브람", Vector2(-70, -26)], [level.pip, "핍", Vector2(-62, 44)], [level.hunter1, "사냥꾼", Vector2(76, -40)], [level.hunter2, "사냥꾼", Vector2(92, 30)]]
	for e: Array in list:
		var who := e[0] as TownPerson
		var s := CampSleeper.new()
		s.who_ko = e[1]
		s.body_color = who.body_color
		s.position = f + (e[2] as Vector2)
		who.visible = false
		who.enabled = false
		world.add_child(s)
		_sleepers.append(s)
	player.global_position = f + Vector2(10, 50)
	player.health.respawn_point = player.global_position
	await fade(0.0)
	unlock()
	QuestTracker.find(get_tree()).track(DarkForest.QUEST, "GOAL_WATCH")
	_going = true


func _process(delta: float) -> void:
	if not _going:
		return
	_t += delta
	var list: Array = _night().get("watch", [])
	var total := float(_night().get("length_s", 330))
	TimeManager.set_remaining(maxf(90.0, TimeManager.phase_length_s() * (1.0 - _t / total)))
	if _next >= list.size():
		return
	var e: Dictionary = list[_next]
	# 앞선 기습이 끝나기 전에는 다음 손님을 부르지 않는다
	if _t < float(e.get("at_s", 0)) or _ambush_left() > 0:
		return
	_next += 1
	_call(e)


func _ambush_left() -> int:
	var n := 0
	for u in _guests:
		if is_instance_valid(u) and not u.fears_fire_now() and not (u.is_dead() and not u._will_revive):
			n += 1
	return n


func _call(e: Dictionary) -> void:
	# 달아나 숲에 남은 짐승은 치운다
	for u in _guests:
		if is_instance_valid(u) and u.global_position.distance_to(level.fire.global_position) > 9.0 * NoiseBus.METER:
			u.queue_free()
	_guests = _guests.filter(func(u: Variant): return is_instance_valid(u) and not (u as Node).is_queued_for_deletion())
	var kinds: Array = e.get("kinds", [])
	var from := randi() % paths.size()
	print("불침번 %.0f초: %s %s" % [_t, e.get("type", ""), kinds])
	for i in kinds.size():
		var at := level.fire.global_position + paths[(from + i / 2) % paths.size()] * 32.0 + Vector2(26 * (i % 2), 18 * (i % 2))
		_guests.append(_make(str(kinds[i]), at))
	if e.get("type", "") == "ambush":
		for u in _guests:
			if is_instance_valid(u) and not u.fears_fire_now():
				u.hear(level.fire.global_position, 20.0)
		if not _woke_told:
			_woke_told = true
			await wait(3.0)
			SpeechBubble.say(player, "bark_wake_them")
			Toast.say(get_tree(), tr("TOAST_WAKE_HINT"))
	if e.get("type", "") == "harry":
		await _harry_comes()


func _make(kind: String, at: Vector2) -> Undead:
	var u: Undead
	if kind in ["veil_hunter", "harry"]:
		var h := HunterUndead.make(at)
		if kind == "harry":
			h.name = "Harry"
			_harry = h
		u = h
	elif kind == "beast_boar":
		u = (load("res://scenes/undead/boar.tscn") as PackedScene).instantiate() as Undead
		u.kind = kind
		u.body_size = Vector2(56, 40)
		u.body_color = Color(0.4, 0.28, 0.42)
	else:
		u = (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Undead
		u.kind = kind
		u.body_size = Vector2(40, 26)
		u.body_color = Color(0.42, 0.3, 0.45) if kind == "beast_wolf" else Color(0.5, 0.5, 0.52)
	u.position = at
	world.add_child(u)
	return u


func _harry_comes() -> void:
	_harry.fell.connect(_harry_gone, CONNECT_ONE_SHOT)
	for u in _guests:
		if is_instance_valid(u) and u is HunterUndead:
			u.alert_to(player.global_position)
	await wait(2.6)
	while player.health.is_down() or player.pose != "":
		await wait(0.3)
	await talk("ch7_harry")
	QuestTracker.find(get_tree()).set_special("GOAL_HARRY")


func _harry_gone() -> void:
	_going = false
	QuestTracker.find(get_tree()).untrack()
	var at := _harry.global_position
	await wait(2.4)
	while player.health.is_down():
		await wait(0.4)
	lock()
	for u in _guests:
		if is_instance_valid(u) and u != _harry:
			u.queue_free()
	for s in _sleepers:
		if s.state == CampSleeper.S.DOWN:
			s.hp = s.max_hp * 0.2
	var h := level.hunter1
	_sleepers[2].queue_free()
	h.visible = true
	h.global_position = _sleepers[2].global_position
	await move(h, at + Vector2(14, 6), 1.4).finished
	await talk("ch7_harry_rest")
	await fade(1.0)
	TimeManager.start_phase(false)
	await talk("ch7_dawn")
	level.state()["stage"] = "return"
	SceneRouter.go_to("res://scenes/levels/buddlemok.tscn", "hunters")
