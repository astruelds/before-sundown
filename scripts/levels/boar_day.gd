class_name BoarDay
extends StoryScene
## 6장 낮 — 촌장 집 문 앞 장면과 우두머리 멧돼지 싸움 (docs/script_review.md 6장, quests.json siege_buddlemok.day).
##   ① 문을 두드린다 → 멧돼지 떼가 온다 → 브람과 핍을 문 안으로 → 돌을 던져 유인
##   ② 폐교회 옆 돌담 골목(동·서·남쪽 돌담 더미, 북쪽은 교회 벽)으로 꾀어 더미에 박게 해서 잡는다. 새끼 두 마리가 어미를 따라온다. 돌진을 두 번 피하면 자경단원 넷이 합류 (Militia)
##   ③ 쓰러지면 나머지는 숲으로 흩어지고, 자경단장과 이야기 → 금 간 울타리가 무너져 밤에 지킬 틈이 정해진다

## 멧돼지 떼가 나타나는 자리 (문에서 픽셀)
@export var herd_from: Vector2 = Vector2(-620, 210)

## 자경단원 넷이 서는 자리: 돌담 골목의 네 귀퉁이 (돌담 더미 옆)
const ALLEY := Rect2(2430, 712, 526, 520)

## 새끼 두 마리가 달아나는 길: 돌담 골목 서쪽 트인 곳 → 마을 북쪽 숲
const PIG_ESCAPE: PackedVector2Array = [Vector2(2420, 924), Vector2(2290, 920), Vector2(2280, 420)]
## 어미가 쓰러진 뒤 새끼를 잡거나 놓아줄 시간 (초, 시험값). 둘 다 사라지면 바로 넘어간다
@export var piglet_time_s: float = 10.0
## 우두머리가 헤매다가 테오를 다시 찾아내는 거리 (미터). 멧돼지 시야 배율(undead.json sight_mult)이 곱해진다
@export var find_again_m: float = 14.0

var level: Buddlemok
var _boss: Boar
var _herd: Array[Boar] = []
var _pigs: Array[Boar] = []
var _dodged: int = 0
var _joined: bool = false
var _won: bool = false


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _boar(id: String, kind: String, at: Vector2, target: bool) -> Boar:
	var b := (load("res://scenes/undead/boar.tscn") as PackedScene).instantiate() as Boar
	b.name = id
	b.kind = kind
	b.position = at
	b.hold = true
	b.can_target = target
	if kind == "beast_boar_piglet":
		b.body_color = Color(0.55, 0.4, 0.28)
	if not target:
		b.collision_layer = 0
		b.collision_mask = 0
		b.body_size *= 0.85
	world.add_child(b)
	b.look_toward(player.global_position)
	return b


func _run() -> void:
	var gate := level.gate
	lock()
	level.bram.following = false
	level.pip.following = false
	level.bram.place(player.global_position + Vector2(-44, 12))
	level.pip.place(player.global_position + Vector2(44, 12))
	var guard := person("Guard", gate.global_position + Vector2(-22, -6), Color(0.42, 0.46, 0.34), true)
	await talk("ch6_knock")
	# 땅이 울린다
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	var at := gate.global_position + herd_from
	_boss = _boar("BoarBoss", "beast_boar_elite", at, true)
	for i in 4:
		_herd.append(_boar("Herd%d" % i, "beast_boar_elite", at + Vector2(-110 - 50 * (i % 2), -70 + 48 * i), false))
	for i in 2:
		_pigs.append(_boar("HerdPig%d" % i, "beast_boar_piglet", at + Vector2(-70, -24 + 48 * i), true))
	await wait(0.6)
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	player.aim_override = (at - player.global_position).normalized()
	await wait(0.7)
	await talk("ch6_boars_come")
	gate.opened = true
	var inside := gate.inside_spot()
	move(level.bram, inside + Vector2(-20, 0), 3.0)
	await move(level.pip, inside + Vector2(20, 0), 3.0).finished
	await talk("ch6_brave")
	gate.opened = false
	level.settle_inside()
	guard.queue_free()
	level.captain.global_position = level.tower_spot()
	# 돌을 던져 화나게 한다
	var s := ThrownStone.new()
	s.from = player.global_position + Vector2(0, -2)
	s.to = _boss.global_position
	s.item = GameData.get_throwable("throw_stone")
	s.flight_s = 0.45
	world.add_child(s)
	await wait(0.5)
	player.aim_override = Vector2.ZERO
	unlock()
	player.health.respawn_point = Vector2(66 * 32, 30 * 32)
	GameState.quests[Buddlemok.QUEST]["stage"] = "boar"
	QuestTracker.find(get_tree()).set_special("GOAL_BOAR_LURE")
	_boss.hold = false
	for i in _pigs.size():  # 새끼 둘은 어미 뒤를 졸졸 따라온다
		_pigs[i].herd = "alley"
		_pigs[i].hold = false
		_pigs[i].follow(_boss, -1.0 if i == 0 else 1.0, PIG_ESCAPE)
	_boss.charge_over.connect(_on_charge)
	_boss.alert_to(player.global_position)


## 돌진이 끝날 때마다: 테오가 피했으면 센다
func _on_charge(what: String) -> void:
	if what != "player" and not (what == "miss" and _boss.fell_short()):
		_dodged += 1
	if what == "wall":
		SpeechBubble.say(player, "bark_boar_stunned")
	var need := int(Buddlemok.rules().get("day", {}).get("allies", {}).get("after_dodges", 2))
	if _dodged >= need and not _joined:
		_joined = true
		_allies()


## 자경단원 넷이 달려온다: 돌담 더미 옆 네 귀퉁이로 흩어져 선다
func _allies() -> void:
	var rule: Dictionary = Buddlemok.rules().get("day", {}).get("allies", {})
	level.gate.opened = true
	level.captain.global_position = level.gate.outside_spot()
	SpeechBubble.say(level.captain, "ch6_captain_out")
	QuestTracker.find(get_tree()).set_special("GOAL_BOAR_ALLIES")
	for i in int(rule.get("count", 4)):
		var m := Militia.make(level.gate.outside_spot() + Vector2(-60 + 34 * i, 20), rule)
		m.name = "Militia%d" % (i + 1)
		m.post = ALLEY.position + ALLEY.size * Vector2(i / 2, i % 2)
		world.add_child(m)
	await wait(1.2)
	level.gate.opened = false


func _physics_process(_delta: float) -> void:
	if _won or not is_instance_valid(_boss):
		return
	if _boss.is_dead():
		_won = true
		_after()
		return
	# 테오를 놓치고 헤매면(쓰러졌다 일어났을 때) 다시 찾아온다
	if _boss.boar == Boar.B.NONE and not _boss.hold and _boss.ai == Undead.AI.WANDER and not player.health.is_down() \
			and _boss.global_position.distance_to(player.global_position) < find_again_m * _boss.sight_mult() * NoiseBus.METER and not player.is_hidden():
		_boss.alert_to(player.global_position)


func _after() -> void:
	for b in _herd:
		if is_instance_valid(b):
			b.hold = false
			b.run_away()
	QuestTracker.find(get_tree()).untrack()
	await wait(1.4)
	# 새끼들이 숲으로 달아난다: 잡아도 되고 놓아줘도 된다
	var left := piglet_time_s
	while left > 0.0 and _pigs.any(func(p: Variant) -> bool: return is_instance_valid(p) and not p.is_dead()):
		await wait(0.25)
		left -= 0.25
	for p: Variant in _pigs:
		if is_instance_valid(p) and not p.is_dead():
			p.queue_free()
	while player.health.is_down():
		await wait(0.5)
	lock()
	await fade(1.0)
	var folk := get_tree().get_nodes_in_group("militia")
	for i in folk.size():
		var m := folk[i] as Militia
		if m.state == HitBody.State.DEAD:
			m.stand_up()
		m.post = player.global_position + Vector2(-110 + 30 * (i % 2), -50 + 34 * i)
		m.global_position = m.post
	level.captain.global_position = player.global_position + Vector2(-54, 0)
	await fade(0.0)
	await talk("ch6_after_boar")
	await fade(1.0)
	# 촌장 집 앞으로 돌아와 울타리를 살핀다
	var st: Dictionary = GameState.quests[Buddlemok.QUEST]
	st["fence_hits"] = BoarFence.total_hits(get_tree())
	st["gaps"] = BoarFence.gaps(get_tree())
	st["boars"] = int(st["boars"]) + 1 + int(world.get_meta("herd_kills_alley", 0))
	for m in folk:
		(m as Node).queue_free()
	level.break_fence()
	level.settle_inside()
	var g := level.gap_at(0)
	player.global_position = g + Vector2(0, 70)
	level.captain.global_position = g + Vector2(50, 60)
	player.aim_override = Vector2.UP
	TimeManager.set_remaining(float(Buddlemok.rules().get("prep", {}).get("seconds", 240)))
	await fade(0.0)
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	await talk("ch6_fence_falls")
	player.aim_override = Vector2.ZERO
	unlock()
	player.health.respawn_point = level.gate.inside_spot()
	done()
