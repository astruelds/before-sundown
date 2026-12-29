class_name Waterway
extends Node2D
## 9장 — 리벤의 지하 수로 (docs/script_review.md 9장). 교회 옆 쇠문 → 갈래길 미로(왼손의 법칙, 왼쪽 벽의 분필 십자가) → 모래받이(보스) → 끝 문 → 성 밖.
## 물은 북쪽에서 남쪽으로 흐른다: 북쪽 벽의 물막이(Weir) → 모래받이 → 가운데 배수구 → 미로 어귀(Mouth) → 물길 → 교회 쪽. 테오는 교회 쪽 쇠문(남)에서 물을 거슬러 끝 문(북)으로 간다.
## 통로마다 폭 5m의 깊은 물길이 흐르고 테오는 양옆 돌길로만 다닌다. 건너편은 돌다리·널빤지로. 왼쪽 벽의 돌길은 끊기지 않고 끝까지 이어진다.
## 물이 막는 것은 물 타일의 충돌 모양이다 (맵에서 따로 막지 않는다). 모래받이만 충돌 없는 얕은 물 타일($Shallow).
## 땅 밑이라 낮에도 밤 규칙(GameState.sunless): 보통 무기로 쓰러뜨린 망자는 다시 일어난다.
## 미로 안에서 새 칸에 들어가지 않은 채 1분(quests.json M09 hint_after_s)이 지나면 브람이 귀띔한다.
## GameState.quests["M09"]["stage"]: maze → free (보스를 쓰러뜨림) → done

const QUEST := "M09"
const RIVEN := "res://scenes/levels/riven.tscn"
## 미로의 첫 칸 자리와 칸 간격 (타일). 맵을 만든 값과 같다
const MAZE := Rect2i(9, 41, 5, 7)
const PITCH := 11
const ROOM_RADIUS := Vector2(12.5, 9.5)

@onready var player: Player = $World/Player
@onready var world: Node2D = $World
@onready var bram: Companion = $World/Bram
@onready var pip: Companion = $World/Pip
@onready var boss: BloatedBoss = $World/Boss
@onready var pool: DrainPool = $Pool
@onready var shallow: TileMapLayer = $Shallow   # 모래받이 바닥의 얕은 물 (충돌 없는 타일)
@onready var gate: IronGate = $World/RoomGate
@onready var end_gate: IronGate = $World/EndGate
@onready var levers: Array[DrainLever] = [$World/LeverL, $World/LeverR]

var folk: Array[TownPerson] = []   # 난간 위의 목사님과 젊은이 둘
var sound: WaterwaySound
var _seen_cells: Dictionary = {}
var _lost_s: float = 0.0
var _fighting: bool = false
var _busy: bool = false
var _losses: int = 0


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 9)
	GameState.sunless = true
	if not GameState.quests.has(QUEST):
		GameState.quests[QUEST] = {"goal": 0, "stage": "maze"}


func _exit_tree() -> void:
	GameState.sunless = false


func state() -> Dictionary:
	return GameState.quests[QUEST]


func mark(n: String) -> Vector2:
	return (get_node(n) as Node2D).global_position


func _ready() -> void:
	sound = WaterwaySound.new()
	sound.pool = pool
	sound.weir = $World/Weir
	sound.player = player
	add_child(sound)
	var stage := str(state()["stage"])
	if SceneRouter.last_entrance == "boss":  # 시험 팻말: 모래받이 앞에서 시작
		player.global_position = mark("RoomDoor")
	player.health.respawn_point = player.global_position
	bram.place(player.global_position + Vector2(-16, 30))
	pip.place(player.global_position + Vector2(18, 36))
	($World/Up as Interactable).interacted.connect(func(_p: Player): MapExit.leave(self, RIVEN, "waterway"))
	($PartGate as PartGate).crossed.connect(_leave_city)
	var ledge := $World/Ledge as Node2D
	if stage == "maze":
		for i in 3:
			var t := TownPerson.new()
			t.name = ["Pastor", "Youth1", "Youth2"][i]
			t.can_talk = false
			t.body_color = [Color(0.2, 0.2, 0.24), Color(0.5, 0.44, 0.34), Color(0.38, 0.46, 0.5)][i]
			t.tall = [60.0, 56.0, 58.0][i]
			t.position = ledge.position + Vector2([0, -52, 50][i], -50)
			t.z_index = 1
			world.add_child(t)
			folk.append(t)
		QuestTracker.find(get_tree()).track(QUEST, "GOAL_PASTOR")
		boss.defeated.connect(_on_boss_down)
		boss.slammed.connect(_on_slam)
		boss.rats_wanted.connect(_pour_rats)
		player.health.respawned.connect(_on_respawned)
		for l in levers:
			l.turned.connect(_on_lever)
	else:
		boss.queue_free()
		boss = null
		shallow.hide()
		end_gate.open_now()
	await MapExit.arrive(self)
	if stage == "maze" and not GameState.flags.get("ch9_maze_intro", false):
		GameState.flags["ch9_maze_intro"] = true
		DialogBox.play(get_tree(), "ch9_maze", func(): SpeechBubble.say(pip, "bark_pip_poison_ready" if _has_cure() else "bark_pip_poison"))


## 해독 포션을 챙겼나 (dialogue.json poison_warn: 3개 이상)
func _has_cure() -> bool:
	var n := GameState.bag_count("cure_potion")
	for s: String in GameState.quick_items:
		if GameState.quick_items[s].get("id", "") == "cure_potion":
			n += int(GameState.quick_items[s].get("count", 0))
	return n >= 3


func _physics_process(delta: float) -> void:
	if _busy or player.pose != "" and not _fighting:
		return
	_watch_maze(delta)
	if not _fighting and boss and not player.health.is_down() and player.global_position.y < mark("RoomIn").y \
			and ((player.global_position - pool.global_position) / 32.0 / ROOM_RADIUS).length() < 1.0:
		_start_fight()


## 새 칸에 들어가면 시간을 다시 센다
func _watch_maze(delta: float) -> void:
	var cell := Vector2i(((player.global_position / 32.0 - Vector2(MAZE.position)) / PITCH).floor())
	if _fighting or not Rect2i(Vector2i.ZERO, MAZE.size).has_point(cell) or str(state()["stage"]) != "maze":
		_lost_s = 0.0
		return
	if not _seen_cells.has(cell):
		_seen_cells[cell] = true
		_lost_s = 0.0
		return
	_lost_s += delta
	if _lost_s >= float(GameData.get_quest(QUEST).get("hint_after_s", 60)):
		_lost_s = 0.0
		SpeechBubble.say(bram, "bark_bram_left_hand")


# ---------------------------------------------------------------- 보스전

func _start_fight() -> void:
	_fighting = true
	player.health.respawn_point = mark("RoomDoor")  # 쓰러지면 모래받이 입구에서 다시
	bram.following = false
	pip.following = false
	bram.place(mark("RoomDoor") + Vector2(-14, 26))
	pip.place(mark("RoomDoor") + Vector2(14, 44))
	gate.close()
	boss.wake()
	sound.music.start()
	if not boss.hp_changed.is_connected(sound.music.set_hp):
		boss.hp_changed.connect(sound.music.set_hp)
	QuestTracker.find(get_tree()).set_special("GOAL_BLOATED")
	var bar := HudBoss.find(get_tree())
	bar.open("BOSS_BLOATED", float(GameData.undead_all.get("boss_rules", {}).get("phase2_at_hp", 0.5)))
	if not boss.hp_changed.is_connected(bar.set_hp):
		boss.hp_changed.connect(bar.set_hp)


## 2단계: 배수구가 막혀 물이 차오른다
func _on_slam() -> void:
	pool.block()
	for l in levers:
		l.arm()
	QuestTracker.find(get_tree()).set_special("GOAL_LEVERS", 0)
	SpeechBubble.say(player, "bark_water_rising")


func _on_lever() -> void:
	var n := levers.filter(func(l: DrainLever) -> bool: return l.is_turned).size()
	QuestTracker.find(get_tree()).set_special("GOAL_LEVERS", n)
	if n < levers.size():
		return
	pool.drain()
	SfxCue.play(world, pool.global_position, "water_drain")
	if boss and not boss.is_dead():
		boss.slip()
	QuestTracker.find(get_tree()).set_special("GOAL_BLOATED")


## 벽의 배수관에서 쥐 떼가 쏟아진다. 살아 있는 쥐가 많으면 쉬어 간다
func _pour_rats(count: int) -> void:
	var alive := get_tree().get_nodes_in_group("boss_rat").filter(func(r: Node) -> bool: return (r as Rat).hp > 0.0).size()
	var most := int(GameData.undead_all["bosses"]["boss_bloated"]["pattern"]["moves"]["rats"].get("max_alive", 5))
	var side := -1.0 if player.global_position.x > pool.global_position.x else 1.0
	for i in mini(count, most - alive):
		var r := (load("res://scenes/undead/rat.tscn") as PackedScene).instantiate() as Rat
		r.position = pool.global_position + Vector2(side * 330.0, 40.0 + 20.0 * i)
		r.add_to_group("boss_rat")
		world.add_child(r)
		r.alert_to(player.global_position)


func _clear_room() -> void:
	for g: String in ["boss_rat", "poison_cloud"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	for l in levers:
		l.disarm()


func _on_respawned() -> void:
	if not _fighting:
		return
	_fighting = false
	_losses += 1
	sound.music.stop()
	_clear_room()
	pool.reset()
	boss.reset()
	gate.open_now()
	bram.following = true
	pip.following = true
	HudBoss.find(get_tree()).close()
	QuestTracker.find(get_tree()).set_special("GOAL_PASTOR")
	if _losses >= int(GameData.undead_all.get("boss_rules", {}).get("hint_after_losses", 3)):
		SpeechBubble.say(bram, "bark_boss_bloated_hint")


func _on_boss_down() -> void:
	_busy = true
	sound.music.stop()  # 물소리만 남는다
	boss = null
	state()["stage"] = "free"
	_clear_room()
	pool.drain()
	var t := create_tween()  # 얕은 물도 다 빠진다
	t.tween_property(shallow, "modulate:a", 0.0, 1.6)
	t.tween_callback(shallow.hide)
	player.poison.cure()
	var xp := int(GameData.undead_all["bosses"]["boss_bloated"]["stats"].get("xp", 0))
	GameState.add_xp(xp)
	Toast.say(get_tree(), tr("TOAST_XP").replace("{n}", str(xp)))
	var s := WaterwayRescue.new()
	s.level = self
	s.finished.connect(func(): _busy = false)
	add_child(s)


## 끝 문을 나섰다 = 2부 끝. 10장 맵이 생기면 여기서 이어진다
func _leave_city() -> void:
	QuestTracker.find(get_tree()).untrack()
	SpeechBubble.say(bram, "bark_bram_north")
	Toast.say(get_tree(), tr("TOAST_STORY_SO_FAR"))
