class_name HiddenChild
extends Node2D
## 8장 부 퀘스트 "잠든 아이를 깨우지 말고 데려와라" (quests.json B08). 이 노드의 위치 = 오두막 문 앞.
## 오두막 둘레에는 마른 잔가지가 깔려 있고 물에 불은 망자 둘이 엎드려 있다. 소리가 닿으면 깨어난다.
## 아이를 찾으면 뒤를 따라오는데, 아이도 걸으면 작은 소리를 낸다 (step_noise). 엄마 곁에 닿으면 끝낼 수 있다.

const QUEST := "B08"
## 엎드린 망자의 자리 (오두막에서 칸)
const SLEEPERS := [Vector2(5.5, 2.0), Vector2(3.5, -4.0)]

var world: Node2D
var player: Player
var mother: QuestGiver
var _child: TownPerson
var _door: Interactable
var _trail: PackedVector2Array = []
var _step_left: float = 0.0
var _sleepers: Array[Undead] = []


func _ready() -> void:
	var hut := ColorProp.new()
	hut.name = "ChildHut"
	hut.body_size = Vector2(110, 96)
	hut.body_color = Color(0.5, 0.4, 0.28)
	hut.top_color = Color(0.56, 0.47, 0.26)
	hut.position = position + Vector2(0, -10)
	hut.collision_layer = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(110, 40)
	cs.shape = r
	cs.position = Vector2(0, -20)
	hut.add_child(cs)
	world.add_child.call_deferred(hut)
	_twigs()
	if QuestBook.is_done(QUEST):
		_make_child(mother.global_position + Vector2(24, 8))
		_child.mutter_id = "hut_child"
		set_physics_process(false)
		return
	_door = Interactable.new()
	_door.kind = "npc"
	_door.label_key = "PROMPT_LOOK"
	_door.position = position + Vector2(0, 8)
	_door.enabled = false
	_door.interacted.connect(func(_p: Player): _found())
	world.add_child.call_deferred(_door)
	for at: Vector2 in SLEEPERS:
		_sleeper(position + at * 32.0)
	NoiseBus.noise_made.connect(_on_noise)
	if QuestBook.goal_index(QUEST) == 1:  # 데려가던 중에 다시 들어왔다
		_make_child(player.global_position)
	mother.finished.connect(func():
		if _child:
			_child.mutter_id = "hut_child"
			create_tween().tween_property(_child, "global_position", mother.global_position + Vector2(24, 8), 0.5)
		set_physics_process(false))


## 오두막 둘레의 잔가지: 세 칸에 한 칸쯤은 비어 있어 골라 밟을 수 있다
func _twigs() -> void:
	var f := NoisyFloor.new()
	f.name = "HutTwigs"
	f.position = ((position / 32.0).floor() + Vector2(-7, -6)) * 32.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var list: Array[Vector2i] = []
	for y in 12:
		for x in 15:
			var d := Vector2(x - 7, (y - 6) * 1.2).length()
			if d > 2.5 and d < 7.2 and rng.randf() < 0.62:
				list.append(Vector2i(x, y))
	f.cells = list
	add_sibling.call_deferred(f)


func _sleeper(at: Vector2) -> void:
	var u := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Undead
	u.kind = "veil_drowned"
	u.body_color = Color(0.42, 0.55, 0.5)
	u.wander_radius_m = 1.0
	u.position = at
	u.rotation = PI / 2  # 엎드려 있다
	u.process_mode = Node.PROCESS_MODE_DISABLED
	world.add_child.call_deferred(u)
	_sleepers.append(u)


func _on_noise(at: Vector2, radius: float) -> void:
	for u in _sleepers:
		if is_instance_valid(u) and u.process_mode == Node.PROCESS_MODE_DISABLED and u.global_position.distance_to(at) <= radius:
			_wake(u, at)


func _wake(u: Undead, at: Vector2) -> void:
	SpeechBubble.say(u, "bark_rustle")
	u.process_mode = Node.PROCESS_MODE_INHERIT
	create_tween().tween_property(u, "rotation", 0.0, 0.8)
	u.hear(at, 3.0)


func _make_child(at: Vector2) -> void:
	_child = TownPerson.new()
	_child.name = "HutChild"
	_child.can_talk = false
	_child.tall = 38.0
	_child.body_color = Color(0.72, 0.6, 0.4)
	_child.position = at
	world.add_child.call_deferred(_child)
	_trail = PackedVector2Array([at])


func _found() -> void:
	_door.enabled = false
	DialogBox.play(get_tree(), "sub_b08_child", func():
		_make_child(_door.global_position)
		QuestBook.next_goal(QUEST))


func _physics_process(delta: float) -> void:
	if _door:
		_door.enabled = QuestBook.is_active(QUEST) and QuestBook.goal_index(QUEST) == 0
	mother.waiting_near = _child != null and _child.global_position.distance_to(mother.global_position) < 5.0 * NoiseBus.METER
	if _child == null or not _child.is_inside_tree():
		return
	# 테오가 걸어온 길을 두 걸음 뒤에서 밟는다
	if _trail[-1].distance_to(player.global_position) >= 6.0:
		_trail.append(player.global_position)
	if _child.global_position.distance_to(player.global_position) > 44.0:
		var to := _trail[0]
		_child.global_position = _child.global_position.move_toward(to, 4.5 * NoiseBus.METER * delta)
		if _child.global_position.distance_to(to) < 2.0 and _trail.size() > 1:
			_trail.remove_at(0)
		_step_left -= delta
		if _step_left <= 0.0:
			var rule: Dictionary = GameData.get_quest(QUEST).get("step_noise", {})
			_step_left = float(rule.get("every_s", 0.7))
			NoiseBus.make_noise(_child.global_position, float(rule.get("m", 1.2)))
