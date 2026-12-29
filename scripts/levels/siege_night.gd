class_name SiegeNight
extends StoryScene
## 6장 밤 — 수성전 (quests.json siege_buddlemok.siege, docs/game_data.md 13-0).
##   물결 3번. 망자는 울타리 틈의 바리케이드에 달라붙어 뚫림 막대를 채운다 (SiegeUndead). 물결 사이에는 쉬며 고친다.
##   자경단원 넷은 넘어뜨리기만 하고, 넘어진 망자를 성물로 끝내는 것은 테오의 몫.
##   새벽까지 막으면 dawn(true). 틈의 바리케이드가 모두 뚫리고 grace_s 안에 다시 막지 못하면 집 안으로 물러나 밤을 보낸다 → dawn(false)
## 밤하늘은 물결에 맞춰 빨리 흐른다.

signal dawn(held: bool)

## 틈 하나의 너비 (픽셀)
const GAP_W := 96.0

var level: Buddlemok
var _wave: int = 0
var _to_spawn: int = 0
var _spawn_left: float = 0.0
var _rest_left: float = 0.0
var _horde: Array[SiegeUndead] = []
var _folk: Array[Militia] = []
var _fires: Array[FieldFire] = []
var _open_s: float = 0.0
var _over: bool = false
var _going: bool = false
var _told: bool = false
var _wave_s: float = 0.0
var breaches: int = 0


## 이 물건이 그 틈을 막고 있나
static func in_gap(p: PushProp, gap: Vector2) -> bool:
	return p.area().intersects(Rect2(gap.x - GAP_W / 2.0 + 2.0, gap.y - 14.0, GAP_W - 4.0, 28.0))


static func props_in(tree: SceneTree, gap: Vector2) -> Array[PushProp]:
	var out: Array[PushProp] = []
	for n in tree.get_nodes_in_group("push_prop"):
		if in_gap(n as PushProp, gap):
			out.append(n as PushProp)
	return out


func _rule() -> Dictionary:
	return Buddlemok.rules().get("siege", {})


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _run() -> void:
	lock()
	await fade(1.0)
	if not GameState.is_night:
		TimeManager.start_phase(true)
	_show_time(0.0)
	var allies: Dictionary = Buddlemok.rules().get("day", {}).get("allies", {})
	for i in int(allies.get("count", 4)):
		var g := level.gap_at(i % level.gap_count())
		var k := i / level.gap_count()
		var per := int(allies.get("count", 4)) / level.gap_count()
		var m := Militia.make(g + Vector2((k - (per - 1) / 2.0) * 27.0, -30), allies)
		m.name = "Militia%d" % (i + 1)
		m.leash_m = 2.6
		world.add_child(m)
		_folk.append(m)
	# 비어 있는 틈은 자경단원들이 상자라도 밀어 넣는다
	for i in level.gap_count():
		if props_in(get_tree(), level.gap_at(i)).is_empty():
			_emergency(level.gap_at(i))
	for i in level.gap_count():  # 화톳불: 틈마다 하나. 바리케이드 너머까지 보인다
		var f := FieldFire.new()
		f.lit = true
		f.enabled = false  # 싸우다 G로 끄지 않게
		f.position = level.gap_at(i) + Vector2(74 if i == 0 else -74, -64)
		world.add_child(f)
		_fires.append(f)
	player.global_position = level.gap_at(0) + Vector2(20, -80)
	player.health.respawn_point = level.gate.inside_spot()
	level.captain.global_position = level.tower_spot()
	await fade(0.0)
	await talk("ch6_siege_start")
	unlock()
	add_to_group(PlaceMusic.HORDE_GROUP)
	_next_wave()
	_going = true


## 자경단원이 급히 밀어 넣은 상자 (제일 약하다)
func _emergency(g: Vector2) -> void:
	for x: float in [-32.0, 0.0, 32.0]:
		var p := PushProp.new()
		p.prop = "crate"
		p.position = g + Vector2(x, 0)
		world.add_child(p)
	Toast.say(get_tree(), tr("TOAST_SIEGE_CRATES"))


## 물결마다 망자 수
func _waves() -> Array:
	return _rule().get("wave_sizes", [6, 10, 14])


func _next_wave() -> void:
	_wave += 1
	_wave_s = 0.0
	_to_spawn = int(_waves()[_wave - 1])
	_spawn_left = 0.0
	SpeechBubble.say(level.captain, "bark_siege_wave%d" % _wave)
	print("수성전 물결 %d: 망자 %d" % [_wave, _to_spawn])


func _process(delta: float) -> void:
	if not _going or _over:
		return
	_track_breach(delta)
	if _over:
		return
	if _rest_left > 0.0:
		_rest_left -= delta
		QuestTracker.find(get_tree()).set_special("GOAL_SIEGE_REST", ceili(_rest_left))
		if _rest_left <= 0.0:
			_next_wave()
		return
	_wave_s += delta
	if _to_spawn > 0:
		_spawn_left -= delta
		if _spawn_left <= 0.0:
			_spawn_left = float((_rule().get("spawn_every_s", [12, 11, 10]) as Array)[_wave - 1])
			for i in mini(_to_spawn, int(_rule().get("spawn_group", 1))):
				_spawn()
	var left := _to_spawn
	for u in _horde:
		if is_instance_valid(u) and not (u.is_dead() and not u._will_revive):
			left += 1
			if u.is_dead() and not _told:
				_told = true
				_first_fall()
	QuestTracker.find(get_tree()).set_special("GOAL_SIEGE_WAVE%d" % _wave, left)
	var count := _waves().size()
	_show_time((_wave - 1 + clampf(1.0 - left / float(_waves()[_wave - 1]), 0.0, 1.0)) / count)
	if left > 0 and _wave_s < float(_rule().get("wave_max_s", 180)):
		return  # 길을 잃은 망자 하나 때문에 밤이 끝나지 않는 일이 없게, 물결마다 끝나는 시간이 있다
	_horde.clear()
	if _wave >= count:
		_end(true)
		return
	_rest_left = float(_rule().get("rest_between_s", 30))
	_mend()


## 물결이 끝났다: 자경단원들이 바리케이드를 조금 고쳐 놓는다
func _mend() -> void:
	for i in level.gap_count():
		for p in props_in(get_tree(), level.gap_at(i)):
			p.gnawed *= 1.0 - float(_rule().get("mend_ratio", 0.5))
			p.gnawers = 0
			p.queue_redraw()
	SpeechBubble.say(level.captain, "bark_siege_rest")


func _spawn() -> void:
	_to_spawn -= 1
	var kinds: Array = _rule().get("kinds", ["veil_villager"])
	var from: Array = [Vector2(900, 1130), Vector2(1180, 1330), Vector2(1500, 1370), Vector2(1840, 1330), Vector2(2140, 1130)]
	# 1차는 첫 틈으로만, 2차부터는 두 곳 동시에
	var g := level.gap_at(_horde.size() % level.gap_count() if _wave >= 2 else 0)
	var u := SiegeUndead.make(str(kinds.pick_random()), from.pick_random() + Vector2(randf_range(-40, 40), 0), g)
	u.name = "Siege%d_%d" % [_wave, _horde.size()]
	u.downed.connect(_on_downed)
	world.add_child(u)
	_horde.append(u)


## Brawler는 완전히 쓰러졌을 때만 downed를 보낸다 (다시 일어날 몸은 빼고)
func _on_downed(_who: Brawler, by_teo: bool) -> void:
	if by_teo:
		GameState.quests[Buddlemok.QUEST]["undead"] = int(GameState.quests[Buddlemok.QUEST]["undead"]) + 1


func _first_fall() -> void:
	for m in _folk:
		if m.state == HitBody.State.STAND:
			SpeechBubble.say(m, "ch6_siege_militia")
			break
	await wait(3.2)
	SpeechBubble.say(player, "ch6_siege_teo")


func _track_breach(delta: float) -> void:
	for n in get_tree().get_nodes_in_group("push_prop"):
		var p := n as PushProp
		p.gnawers = 0
	for u in _horde:
		if is_instance_valid(u) and u.is_biting():
			u._biting.gnawers += 1
	for i in level.gap_count():
		if not props_in(get_tree(), level.gap_at(i)).is_empty():
			_open_s = 0.0
			return
	# 막힌 틈이 하나도 없다
	if _open_s == 0.0:
		breaches += 1
		SpeechBubble.say(level.captain, "bark_siege_breach")
		Toast.say(get_tree(), tr("TOAST_SIEGE_BREACH"))
	_open_s += delta
	if _open_s >= float(_rule().get("breach_grace_s", 12.0)):
		_end(false)


## 밤이 얼마나 지났나 (0~1): 하늘의 달도 그만큼 간다
func _show_time(k: float) -> void:
	TimeManager.set_remaining(maxf(120.0, TimeManager.phase_length_s() * (1.0 - k)))


func _end(held: bool) -> void:
	_over = true
	remove_from_group(PlaceMusic.HORDE_GROUP)
	QuestTracker.find(get_tree()).untrack()
	if not held:
		SpeechBubble.say(level.captain, "bark_siege_retreat")
	await wait(1.6)
	while player.health.is_down():
		await wait(0.4)
	lock()
	if not held:
		await talk("ch6_siege_retreat")
	await fade(1.0)
	var alive := 0
	for u in _horde:
		if is_instance_valid(u):
			if not (u.is_dead() and not u._will_revive):
				alive += 1
			u.queue_free()
	for m in _folk:
		m.queue_free()
	for f in _fires:
		f.queue_free()
	GameState.quests[Buddlemok.QUEST]["left"] = alive + _to_spawn
	GameState.quests[Buddlemok.QUEST]["unbroken"] = held and breaches == 0
	player.global_position = level.gate.inside_spot()
	player.health.respawn_point = player.global_position
	TimeManager.start_phase(false)
	unlock()
	print("수성전 끝: %s" % ("막아 냄" if held else "뚫림"))
	dawn.emit(held)
	await fade(0.0)
	queue_free()
