class_name OakringMorning
extends Node2D
## 4장 다음 날 아침 — 마을 되찾기 (quests.json M04 morning, docs/script_review.md 4장). 밤 미션에 성공했을 때만 열린다.
##   ① 두목 건물 둘레에 몰려 있는 망자를 마을 사람 12명과 함께 모두 쓰러뜨린다 (낮이라 먼지가 되고 은화만 남는다)
##   ② 장면 전환: 교회 앞 마당, 밧줄에 묶인 약탈자들 → 빼앗은 장비와 돈을 챙긴다 → finished
## 마을 사람은 HP가 villager_min_hp 밑으로 안 내려간다 (이긴 아침에는 아무도 죽지 않는다).

signal finished(extra_xp: int)

## 마지막 망자가 먼지가 된 뒤 장면이 바뀔 때까지 (초)
@export var end_wait_s: float = 1.8
## 테오가 싸움을 시작하는 자리 (교회 담 남쪽 큰길)
@export var start_at: Vector2 = Vector2(1536, 1050)
## 묶인 약탈자들이 앉는 자리 (교회 앞 마당, 맨 왼쪽)
@export var tied_at: Vector2 = Vector2(1410, 826)
@export var tied_gap_px: float = 46.0

var world: Node2D
var player: Player
## 부하들이 새벽에 달아났다 (첫 지붕에서 들킴): 두목만 묶여 있다
var chief_only: bool = false
var _folk: Array[Brawler] = []
var _left: int = 0
var _xp: int = 0
var _fade: ScreenFade


func _data() -> Dictionary:
	return GameData.get_quest("M04").get("morning", {})


func _ready() -> void:
	_fade = ScreenFade.new()
	add_child(_fade)


## 화면이 깜깜한 사이: 망자 n마리를 center(두목 건물 앞) 둘레에, 마을 사람을 큰길에 세운다
func prepare(n: int, center: Vector2) -> void:
	var d := _data()
	var people: Dictionary = GameData.get_quest("M04").get("people", {})
	var folk: Dictionary = d.get("villager", {})
	for i in int(people.get("fighters", 12)):
		var v := Brawler.create("villager", "human_looter",
			start_at + Vector2((i % 6 - 2.5) * 58, -52 + (i / 6) * 26), Color(0.5, 0.45, 0.35))
		v.own_hp = float(folk.get("hp", 60))
		v.own_damage = float(folk.get("damage", 5))
		v.others_min_hp = float(d.get("villager_min_hp", 0.2))
		_add(v)
	_left = maxi(n, int(d.get("undead_min", 4)))
	for i in _left:
		var a := i * 2.4  # 해바라기 씨 모양으로 고르게 흩어 놓는다
		var at := center + Vector2(cos(a), sin(a) * 0.5) * (30.0 + 34.0 * sqrt(float(i)))
		var u := Brawler.create("undead", str(d.get("undead_kind", "veil_drowned")), at, Color(0.36, 0.5, 0.6))
		u.downed.connect(_on_downed)
		_add(u)
	player.global_position = start_at
	player.velocity = Vector2.ZERO
	player.health.respawn_point = start_at
	_show_left()


func _add(b: Brawler) -> void:
	b.hold = true
	_folk.append(b)
	world.add_child(b)


func start() -> void:
	for b in _folk:
		if is_instance_valid(b):
			b.hold = false


func _show_left() -> void:
	QuestTracker.find(get_tree()).set_special("GOAL_MORNING", _left)


func _on_downed(who: Brawler, by_teo: bool) -> void:
	if by_teo:
		_xp += OakringDawn.enemy_xp(who.rank)
	_left -= 1
	_show_left()
	print("마을 되찾기: 남은 망자 %d" % _left)
	if _left > 0:
		return
	await get_tree().create_timer(end_wait_s, false).timeout
	while player.health.is_down():  # 마지막 순간에 쓰러졌으면 일어날 때까지
		await get_tree().create_timer(0.5, false).timeout
	_tied_scene()


# ---------------------------------------------------------------- 묶인 약탈자들

func _tied_scene() -> void:
	QuestTracker.find(get_tree()).untrack()
	player.pose = "climb"  # 장면 동안 못 움직인다
	player.velocity = Vector2.ZERO
	await _fade.to(1.0)
	for b in _folk:
		if is_instance_valid(b):
			b.queue_free()
	for n in get_tree().get_nodes_in_group("roof_raider"):
		n.queue_free()
	for house in world.get_children():
		if house is RoofHouse:
			(house as RoofHouse).leave()
	player.set_elevated(0.0)
	player.global_position = tied_at + Vector2(100, 36)
	player.queue_redraw()
	var count := 1 if chief_only else int(GameData.get_quest("M04").get("people", {}).get("raiders", 6))
	for i in count:
		var r := TiedRaider.new()
		r.is_chief = i == 0
		r.body_color = Color(0.6, 0.25, 0.2) if i == 0 else Color(0.55, 0.35, 0.3)
		if i < count - 1:
			r.rope_to = Vector2(tied_gap_px, 0)
		r.position = tied_at + Vector2(i * tied_gap_px, 0)
		world.add_child(r)
	(world.get_node("Ringer") as Node2D).global_position = tied_at + Vector2(60, -86)  # 묶인 사람들 뒤에 가려지지 않게
	var gear := _gear()
	var pile := GearPile.new()
	pile.count = gear.size()
	pile.position = tied_at + Vector2(-60, 24)
	world.add_child(pile)
	for i in 3:
		var v := TownPerson.new()
		v.name = "Guard%d" % i
		v.can_talk = false
		v.mutter_id = "yard_guard%d" % (i + 1)
		v.armed = true
		v.body_color = Color(0.5, 0.45, 0.35)
		v.position = tied_at + Vector2(290, -20 + i * 34)
		world.add_child(v)
	await get_tree().create_timer(0.5, false).timeout
	await _fade.to(0.0)
	player.pose = ""
	DialogBox.play(get_tree(), "ch4_tied", func():
		pile.queue_free()
		_take(gear, count)
		finished.emit(_xp))


## 빼앗은 장비: 한 종류에 하나씩 (weapons.json raider_gear). 두목만 잡았으면 두목의 손도끼뿐
func _gear() -> Array:
	var all: Array = _data().get("loot", [])
	return all.slice(0, 1) if chief_only else all


## 장비는 가방으로, 돈은 약탈자 한 사람마다 쓰러뜨렸을 때와 같은 동화 (loot.json coin_drops)
func _take(gear: Array, count: int) -> void:
	for id: String in gear:
		GameState.bag_add(id)
		Toast.say(get_tree(), "%s +1" % GameData.item_name(id))
	var grades: Dictionary = GameData.loot.get("coin_drops", {}).get("grades", {})
	var copper := 0
	for i in count:
		var kind := "human_looter_chief" if i == 0 else "human_looter"
		copper += int(grades.get(str(GameData.get_undead(kind).get("rank", "normal")), {}).get("copper", 0))
	GameState.add_money(copper)
	Toast.coins(get_tree(), false, copper)
	print("빼앗은 장비 %s, 동화 %d" % [gear, copper])
