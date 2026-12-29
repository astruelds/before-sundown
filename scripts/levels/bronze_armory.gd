class_name BronzeArmory
extends Node2D
## 5장 — 십자가 동굴 아래 고대 무기고 (docs/script_review.md 5장, docs/game_data.md 13-9).
## 떨어진 곳 → 삭은 청동 무기 받침 셋 (장식) → 방패 든 청동기 전사 망자들 → 해의 자물쇠(SunLock: 창조의 그림 돌 여덟과 십자가) → 돌문 너머 큰 방 (보스 청동기 전사) → 안쪽 돌문 너머 봉인의 방 (벽화 SealMural을 읽은 뒤 수도사의 유골과 첫 성물, MonkRemains)
##   → 받침 방 구석, 무너진 받침 뒤의 아이 둘 (LostChildren) → 떨어진 곳의 밧줄 → 동굴 입구 (CaveRoad의 RescueScene).
## 보스: 방 깊이 들어서면 문이 닫히고 깨어난다. 쓰러지면 문 앞에서 다시 시작하고 보스는 HP 가득.
## 테오가 떨어지면 핍과 브람이 밧줄을 타고 내려와 따라다닌다. 해의 자물쇠 방에서는 벽 쪽에, 보스 방에서는 문밖에서 기다린다.
## 밧줄은 처음부터 있다: 아이들을 찾기 전에는 위층 동굴로 돌아간다.

## 보스를 쓰러뜨렸다 (다시 나오지 않는다)
const BOSS_FLAG := "ch5_bronze_boss_done"
## 보스 문 앞 체크포인트
const DOOR_SPOT := Vector2(1584, 980)
## 봉인의 방 문 앞 (시험 팻말 "봉인의 방")
const SEAL_SPOT := Vector2(1860, 640)
const OUTSIDE := "res://scenes/levels/cave_road.tscn"
const CAVE := "res://scenes/levels/cross_cave.tscn"

## 일행이 기다리는 자리: 해의 자물쇠 방 서쪽 벽 / 보스 문 밖 (핍, 브람)
const LOCK_WAIT: Array[Vector2] = [Vector2(1426, 1290), Vector2(1426, 1236)]
const GATE_WAIT: Array[Vector2] = [Vector2(1546, 1000), Vector2(1622, 1004)]
## 일행이 테오를 따르는 거리 (픽셀). 아이들을 찾은 뒤에는 아이들 뒤에 선다
const GAPS: Array[float] = [62.0, 104.0]
const GAPS_KIDS: Array[float] = [118.0, 158.0]

## 돌문 너머 큰 방 (여기 들어서면 보스가 깨어난다)
@export var boss_room: Rect2 = Rect2()

@onready var _player: Player = $World/Player

@onready var _boss: BronzeBoss = $World/Boss
@onready var _floor: BossFloor = $BossFloor
@onready var _gate: SunDoor = $World/BossGate
@onready var _seal_door: SunDoor = $World/SealDoor
@onready var _children: LostChildren = $World/Children

@onready var _lock: SunLock = $SunLock
@onready var _pals: Array[Companion] = [$World/Pip, $World/Bram]

var _waiting: Array[String] = ["", ""]   # 일행마다 "" = 따라감, "lock" / "gate" = 기다리는 중
var _fighting: bool = false
var _losses: int = 0
var _music := BossMusic.new()


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 5)
	if SceneRouter.last_entrance in ["boss", "seal"]:
		GameState.flags["puzzle_sun_lock_ch5"] = true  # 시험 팻말 "보스"·"봉인의 방": 해의 자물쇠를 푼 셈 친다
		GameState.flags[BOSS_FLAG] = SceneRouter.last_entrance == "seal"
		GameState.flags.erase(SealMural.FLAG)
		GameState.flags.erase("oil_seal")
		GameState.flags.erase(MonkRemains.FLAG)  # 다시 시험해 볼 수 있게
	if SceneRouter.last_entrance in ["boss", "seal", "children"]:
		GameState.flags.erase(LostChildren.FLAG)
		GameState.quests.erase(CrossCave.QUEST)
	if SceneRouter.last_entrance == "children":  # 시험 팻말 "아이 셋"(test_map의 글자는 그대로): 첫 성물까지 얻은 셈 친다
		GameState.flags["puzzle_sun_lock_ch5"] = true
		GameState.flags[BOSS_FLAG] = true
		GameState.flags[MonkRemains.FLAG] = "test"
	if not GameState.quests.has(CrossCave.QUEST):
		GameState.quests[CrossCave.QUEST] = {"goal": 0}
	if not GameState.flags.has(LostChildren.FLAG) and GameState.equipment["accessory"].is_empty():
		GameState.equipment["accessory"] = {"id": "neck_ancient_cross", "borrowed": true}  # 시험 맵에서 바로 들어왔을 때도 목걸이가 있게
	GameState.add_readable(MuralScene.CLUE)  # 시험 맵에서 바로 들어왔을 때도 단서를 볼 수 있게 (이미 있으면 그대로)


func _ready() -> void:
	add_child(_music)
	QuestTracker.find(get_tree()).track(CrossCave.QUEST)
	($World/Rope as Interactable).interacted.connect(func(_p: Player): _on_rope())
	($World/Monk as MonkRemains).finished.connect(_wait_for_children)
	_children.found.connect(_on_children_found)
	_children.pip = _pals[0]
	if GameState.flags.has(MonkRemains.FLAG):
		_wait_for_children()
	var look := $World/DoorLook as Interactable
	look.interacted.connect(func(p: Player):
		GameState.add_readable("mural_creation")
		ReadablePopup.find(get_tree()).open("mural_creation", func(): _mural_talk(p)))
	_oil_pipes()
	look.enabled = not GameState.flags.get(($SunLock as SunLock).flag(), false)
	_lintel()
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
	_bring_pals()
	await MapExit.arrive(self)
	if _player.pose == "climb":
		HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
		await get_tree().create_timer(0.4, false).timeout
		_player.pose = ""


## 벽 속 기름 관: 해의 자물쇠 방 입구 화로를 켜면 자물쇠 방·받침 방·전사들의 방·보스 방의 횃불이 켜진다.
## 봉인의 방은 돌문에서 관이 끊겨 있다가 보스를 쓰러뜨려 문이 열리면 이어진다. 화로를 안 켰으면 봉인의 방 입구 화로로.
## 떨어진 곳(무너진 자리)과 방 사이 통로에는 관이 없어 어둡다.
func _oil_pipes() -> void:
	($World/Brazier as OilBrazier).lit_up.connect(func():
		SpeechBubble.talk([[_player, "bark_oil_torch_teo"], [_pals[0], "bark_oil_torch_pip"]])
		if GameState.flags.get(BOSS_FLAG, false):
			_light_seal())
	if GameState.flags.get(BOSS_FLAG, false):
		_join_seal_pipe()


## 봉인의 방 돌문이 열려 관이 이어졌다
func _join_seal_pipe() -> void:
	if OilBrazier.is_on("main"):
		_light_seal()
	elif not OilBrazier.is_on("seal"):
		($World/SealBrazier as OilBrazier).enabled = true


func _light_seal() -> void:
	var b := $World/SealBrazier as OilBrazier
	if not b.burning:
		b._on_interact(_player)


## 돌문 위 벽화를 읽은 뒤의 말풍선. 핍이 묻는 것은 처음 한 번만
func _mural_talk(player: Player) -> void:
	var turns := [[player, "bark_sun_lock_mural"]]
	if not GameState.flags.has("ch5_pip_mural"):
		GameState.flags["ch5_pip_mural"] = true
		turns += [[_pals[0], "bark_sun_lock_pip"], [player, "bark_sun_lock_church"]]
	SpeechBubble.talk(turns)


# ---------------------------------------------------------------- 일행 (핍, 브람)

## 들어올 때: 막 떨어졌으면 밧줄을 타고 차례로 내려오고, 아니면 테오 곁에 있다
func _bring_pals() -> void:
	_set_gaps(GAPS_KIDS if GameState.flags.get(LostChildren.FLAG, "") == "found" else GAPS)
	var foot := ($World/Rope as Node2D).position + Vector2(0, 26)
	for i in _pals.size():
		var c := _pals[i]
		if SceneRouter.last_entrance != "fell":
			c.place(_player.global_position + Vector2(-34, 6 + 22 * i))
			continue
		# 내려오는 동안에도 테오의 발자국은 기억한다 (걸음만 0)
		var speed := c.speed_mps
		c.speed_mps = 0.0
		c.visible = false
		c.place(foot + Vector2(0, -100))
		c.resume([foot])
		var t := c.create_tween()
		t.tween_interval(2.0 + 1.5 * i)
		t.tween_callback(c.show)
		t.tween_property(c, "position", foot, 1.1)
		t.tween_callback(func(): c.speed_mps = speed)
	_player.health.respawned.connect(func():
		for i in _pals.size():
			_waiting[i] = ""
			_pals[i].place(_player.global_position + Vector2(-30 + 60 * i, 24))
			_pals[i].resume())


func _set_gaps(gaps: Array[float]) -> void:
	for i in _pals.size():
		_pals[i].gap_px = gaps[i]


## 해의 자물쇠를 푸는 동안은 벽 쪽에, 보스가 살아 있는 동안은 문밖에 세워 둔다
func _lead_pals() -> void:
	var in_lock := _lock.room().has_point(_lock.cell_at(_player.global_position))
	var puzzling: bool = in_lock and not GameState.flags.get(_lock.flag(), false)
	var in_boss: bool = _boss != null and not _boss.is_dead() and boss_room.has_point(_player.global_position)
	if in_lock and not GameState.flags.has("ch5_bram_brazier") and not OilBrazier.is_on("main") \
			and _pals[1].visible and _pals[1].global_position.distance_to(_player.global_position) < 6.0 * NoiseBus.METER:
		GameState.flags["ch5_bram_brazier"] = true
		SpeechBubble.say(_pals[1], "bark_brazier_bram")
	for i in _pals.size():
		var c := _pals[i]
		match _waiting[i]:
			"":
				if puzzling and _lock.room().has_point(_lock.cell_at(c.global_position)):
					_waiting[i] = "lock"
					c.go(LOCK_WAIT[i])
				elif in_boss and (_fighting or c.global_position.distance_to(DOOR_SPOT) < 80.0):
					_waiting[i] = "gate"
					c.go(GATE_WAIT[i])
			"lock":
				if not puzzling:
					_waiting[i] = ""
					c.resume()
			"gate":
				if not in_boss and not (_boss and _boss.is_dead() and not _gate.is_open()):
					_waiting[i] = ""
					c.resume([DOOR_SPOT, Vector2(DOOR_SPOT.x, 860)] if _player.global_position.y < 920.0 else [])


## 돌문 위 벽화판 (3×3, 글씨는 G로 읽는다). 문이 열려 테오가 그 뒤로 지나가면 옅어진다
func _lintel() -> void:
	var door := $World/SunDoor as Node2D
	var m := Node2D.new()
	m.name = "CreationMural"
	m.position = door.position + Vector2(0, 1)
	m.draw.connect(func():
		var r := Rect2(-66, -172, 132, 106)
		m.draw_rect(r, Color(0.5, 0.45, 0.4))
		m.draw_rect(r, Color(0.13, 0.11, 0.1), false, 3.0)
		for i in 9:
			var c := Rect2(r.position + Vector2(4, 4) + Vector2((i % 3) * 42, floorf(i / 3.0) * 33), Vector2(40, 31))
			m.draw_rect(c, Color(0.38, 0.33, 0.29))
			for k in 2:  # 글귀 (멀리서는 줄로만 보인다)
				m.draw_line(c.position + Vector2(8 + k * 4, 11 + k * 9), c.position + Vector2(32 - k * 4, 11 + k * 9), Color(0.85, 0.7, 0.42), 3.0 - k))
	$World.add_child(m)


## 첫 성물을 얻었다: 이제 받침 뒤의 아이들을 찾을 수 있다
func _wait_for_children() -> void:
	if _children.can_be_found():
		_children.enabled = true
		QuestTracker.find(get_tree()).set_special("GOAL_CHILDREN_GAP")


func _on_children_found() -> void:
	_set_gaps(GAPS_KIDS)
	_pals[0].resume()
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


func _physics_process(delta: float) -> void:
	_lead_pals()
	var lintel := $World.get_node_or_null("CreationMural") as Node2D
	if lintel:
		var behind := _player.global_position.y < lintel.position.y and _player.global_position.y > lintel.position.y - 210.0 and absf(_player.global_position.x - lintel.position.x) < 90.0
		lintel.modulate.a = move_toward(lintel.modulate.a, 0.25 if behind else 1.0, delta * 4.0)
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
	_music.start()
	if not _boss.hp_changed.is_connected(_music.set_hp):
		_boss.hp_changed.connect(_music.set_hp)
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
	_music.stop()
	_gate.open_now()
	HudBoss.find(get_tree()).close()
	if _losses >= int(GameData.undead_all.get("boss_rules", {}).get("hint_after_losses", 3)):
		SpeechBubble.say(_player, "bark_boss_bronze_hint")


func _on_boss_down() -> void:
	GameState.flags[BOSS_FLAG] = true
	_music.stop()
	_floor.stop()
	var xp := int(GameData.undead_all.get("bosses", {}).get("boss_bronze_warrior", {}).get("stats", {}).get("xp", 0))
	GameState.add_xp(xp)
	Toast.say(get_tree(), tr("TOAST_XP").replace("{n}", str(xp)))
	await get_tree().create_timer(1.6, false).timeout
	HudBoss.find(get_tree()).close()
	_gate.open()
	_seal_door.open()  # 안쪽 돌문: 봉인의 방
	_join_seal_pipe()
	if OilBrazier.is_on("seal"):  # 관이 이어져 저절로 켜졌다
		SpeechBubble.say(_player, "bark_oil_seal_teo")
	Toast.say(get_tree(), tr("TOAST_SEAL_OPEN"))
