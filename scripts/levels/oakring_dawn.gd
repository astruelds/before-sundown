class_name OakringDawn
extends Node2D
## 4장 새벽 — 무너진 담, 세 갈래 난전 (quests.json M04 dawn). 밤에 실패하고 "계속하기"를 골랐을 때만 열린다.
## 마을 사람 · 약탈자 · 망자가 뒤엉켜 싸운다(Brawler). 테오는 두목을 맡고, 밀리면 발리가 돕는다(BaliHelper).
## 두목이 쓰러지면 남은 약탈자는 무기를 버린다 → finished. 테오가 쓰러지면 난전을 처음부터 다시 한다.

signal finished(extra_xp: int)

## 두목이 쓰러진 뒤 결과가 뜰 때까지 (초)
@export var end_wait_s: float = 3.0
@export var fade_s: float = 0.6

var world: Node2D
var player: Player
var chief: Brawler
var bali: BaliHelper
var _bodies: Array[Node] = []
var _xp: int = 0
var _fade: ColorRect
var _over: bool = false
var _start: Dictionary = {}      # 난전을 시작할 때의 가방·장비·돈 (다시 할 때 되돌린다)
const KEEP := ["bag", "quick_items", "equipment", "money_copper"]


func _data() -> Dictionary:
	return GameData.get_quest("M04").get("dawn", {})


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)


## 어두워진 사이 prepare를 부르고(밤의 것 치우기, 아침으로), 밝아지면 담이 무너지고 싸움이 시작된다
func begin(prepare: Callable) -> void:
	player.pose = "climb"  # 어두워지는 동안 못 움직이게
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, fade_s)
	await t.finished
	prepare.call()
	player.health.respawned.connect(_again)
	_set_round()
	player.health.respawn_point = player.global_position
	t = create_tween()
	t.tween_interval(0.4)
	t.tween_property(_fade, "color:a", 0.0, fade_s)
	await t.finished
	# 우르르: 금 간 담이 무너진다
	(world.get_node("WallSouthCracked") as StoneWall).broken = true
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"), 1.5)
	await get_tree().create_timer(0.8, false).timeout
	player.pose = ""
	DialogBox.play(get_tree(), "ch4_dawn", _fight)


func _fight() -> void:
	for b in _bodies:
		if is_instance_valid(b) and b is Brawler:
			(b as Brawler).hold = false


## 사람과 망자를 자리에 세운다 (다시 시작할 때도 여기부터)
func _set_round() -> void:
	for b in _bodies:
		if is_instance_valid(b):
			b.queue_free()
	_bodies.clear()
	_xp = 0
	_over = false
	for k: String in KEEP:
		if not _start.has(k):
			var v: Variant = GameState.get(k)
			_start[k] = v.duplicate(true) if v is Dictionary or v is Array else v
		else:
			var v: Variant = _start[k]
			GameState.set(k, v.duplicate(true) if v is Dictionary or v is Array else v)
	for n in world.get_children():
		if n is ForagePickup or n is CoinPickup:
			n.queue_free()  # 앞 판에서 떨어진 것
	player.global_position = Vector2(1536, 810)
	player.velocity = Vector2.ZERO
	GameState.energy = GameState.energy_max
	player.health.hp_changed.emit(GameState.energy, GameState.energy_max)
	var d := _data()
	var people: Dictionary = GameData.get_quest("M04").get("people", {})
	var folk: Dictionary = d.get("villager", {})
	for i in int(people.get("fighters", 12)):
		var v := _make("villager", "human_looter", Vector2(1381 + (i % 6) * 62, 850 + (i / 6) * 28), Color(0.5, 0.45, 0.35))
		v.own_hp = float(folk.get("hp", 60))
		v.own_damage = float(folk.get("damage", 9))
		_add(v)
	chief = _make("raider", "human_looter_chief", Vector2(1536, 1130), Color(0.6, 0.25, 0.2))
	chief.is_chief = true
	chief.others_min_hp = float(d.get("chief_others_min_hp", 0.35))
	var loot: Array = d.get("loot", [])
	chief.loot_id = str(loot[0]) if not loot.is_empty() else ""
	_add(chief)
	for i in int(people.get("raiders", 6)) - 1:
		var r := _make("raider", "human_looter", Vector2(1406 + i * 65, 1075 + (i % 2) * 24), Color(0.55, 0.35, 0.3))
		if not loot.is_empty() and i < loot.size() - 1:
			r.loot_id = str(loot[i + 1])  # 한 종류에 하나씩 (나머지는 동전만)
		_add(r)
	var n := int(d.get("undead", 10))
	for i in n:
		var left := i % 2 == 0
		var u := _make("undead", str(d.get("undead_kind", "veil_drowned")),
			Vector2(1330 - (i / 2) * 40 if left else 1742 + (i / 2) * 40, 985 + (i * 37) % 90), Color(0.36, 0.5, 0.6))
		u.chief_pull = float(d.get("chief_pull", 2.5))
		_add(u)
	bali = BaliHelper.new()
	bali.name = "Bali"
	bali.rule = d.get("bali", {})
	bali.target = chief
	_bodies.append(bali)
	world.add_child(bali)
	bali.global_position = player.global_position + Vector2(-34, 14)


func _make(side: String, kind: String, at: Vector2, col: Color) -> Brawler:
	var b := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Node
	b.set_script(load("res://scripts/undead/brawler.gd"))
	var w := b as Brawler
	w.side = side
	w.kind = kind
	w.body_color = col
	w.hold = true
	w.position = at
	return w


func _add(b: Brawler) -> void:
	b.downed.connect(_on_downed)
	_bodies.append(b)
	world.add_child(b)


func _on_downed(who: Brawler, by_teo: bool) -> void:
	if by_teo:
		_xp += enemy_xp(who.rank)
	if who != chief or _over:
		return
	_over = true
	print("두목이 쓰러졌다")
	for b in _bodies:
		if is_instance_valid(b) and b is Brawler and (b as Brawler).side == "raider":
			(b as Brawler).give_up()
	await get_tree().create_timer(end_wait_s, false).timeout
	if _over and not player.health.is_down():
		player.health.respawned.disconnect(_again)
		finished.emit(_xp)


## 쓰러뜨린 적의 경험치 = 등급 기본값 × 장 배율 (undead.json stat_system.ranks, progression.json)
static func enemy_xp(rank: String) -> int:
	var base := float(GameData.undead_all.get("stat_system", {}).get("ranks", {}).get(rank, {}).get("xp", 0))
	return roundi(base * float(GameData.get_chapter(GameState.chapter).get("enemy_xp_mult", 1.0)))


## 테오가 쓰러졌다가 일어났다 (화면이 깜깜할 때): 난전을 처음부터
func _again() -> void:
	_set_round()
	Toast.say(get_tree(), tr("TOAST_DAWN_AGAIN"))
	await get_tree().create_timer(1.6, false).timeout
	_fight()
