@tool
class_name LostChildren
extends Interactable
## 5장 — 무기고 위쪽 틈에 숨은 아이 셋 (임시 그림, docs/story.md 5장). 위치 = 틈 아래 바닥.
## 첫 성물을 얻은 뒤 G → 틈에서 내려와 테오가 걸어온 길을 그대로 따라온다 (그래서 벽에 걸리지 않는다).
## 쫓아오는 적이 가까우면 그 자리에 멈춰 기다린다. 아이들은 맞지 않는다.

signal found

const FLAG := "ch5_children"   # "found" = 데리고 나가는 중, "home" = 엄마 품으로 돌아감
const COLORS: Array[Color] = [Color(0.75, 0.42, 0.42), Color(0.42, 0.6, 0.72), Color(0.72, 0.64, 0.36)]
const TALL: Array[float] = [46.0, 42.0, 37.0]

## 아이들 사이 간격 (걸어온 길을 따라, 픽셀)
@export var gap_px: float = 38.0
@export var run_mps: float = 5.5
## 쫓아오는 적이 이 거리 안이면 멈춘다 (미터, 시험값)
@export var hide_m: float = 6.0
## 틈에서 부르는 거리 (미터)
@export var call_m: float = 6.0

var kids: Array[TownPerson] = []
var _trail: PackedVector2Array = []   # 테오가 지나온 자리 (마지막 = 지금)
var _player: Player
var _following: bool = false
var _called: bool = false


static func make_kid(i: int) -> TownPerson:
	var k := TownPerson.new()
	k.name = "Kid%d" % (i + 1)
	k.can_talk = false
	k.body_color = COLORS[i]
	k.tall = TALL[i]
	return k


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_LOOK"
	prompt_offset = Vector2(0, -92)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	enabled = false


func can_be_found() -> bool:
	return not GameState.flags.has(FLAG)


## 아이 셋이 모두 테오 곁에 있나 (밧줄을 오르기 전에 본다)
func all_near(m: float = 5.0) -> bool:
	return kids.all(func(k: TownPerson) -> bool: return k.global_position.distance_to(_player.global_position) <= m * NoiseBus.METER)


func _add_kid(i: int, at: Vector2) -> TownPerson:
	var k := make_kid(i)
	kids.append(k)
	k.position = at
	get_parent().add_child.call_deferred(k)
	return k


func _on_interact(player: Player) -> void:
	enabled = false
	SpeechBubble.clear(self)
	player.pose = "climb"  # 장면 동안 못 움직인다
	player.velocity = Vector2.ZERO
	DialogBox.play(get_tree(), "ch5_children_found", _climb_down.bind(player))


func _climb_down(player: Player) -> void:
	GameState.flags[FLAG] = "found"
	queue_redraw()
	var last: Tween
	for i in 3:
		var k := _add_kid(i, position + Vector2(0, -34))
		var to := position + Vector2(-46 + 46 * i, 30 if i != 1 else 12)
		last = create_tween()
		last.tween_property(k, "position", to, 0.45).set_delay(0.35 * i).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await last.finished
	_trail.clear()
	_following = true
	player.pose = ""
	player.queue_redraw()
	found.emit()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player == null:  # 테오는 이 노드보다 늦게 깨어나서 여기서 찾는다
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
		if GameState.flags.get(FLAG, "") == "found":  # 데리고 나가던 중에 다시 들어왔다
			for i in 3:
				_add_kid(i, _player.global_position)
			_following = true
	if enabled and not _called and _player.global_position.distance_to(global_position) <= call_m * NoiseBus.METER:
		_called = true
		SpeechBubble.say(self, "bark_children_call")
	if _following:
		_follow(delta)


func _follow(delta: float) -> void:
	var here := _player.global_position
	if _trail.is_empty() or _trail[-1].distance_to(here) > 200.0:
		# 처음이거나, 쓰러졌다 다른 자리에서 일어났다
		if not _trail.is_empty():
			for k in kids:
				k.global_position = here
		_trail = PackedVector2Array([here])
	elif _trail[-1].distance_to(here) >= 4.0:
		_trail.append(here)
		if _trail.size() > 1500:
			_trail = _trail.slice(500)
	for i in kids.size():
		var k := kids[i]
		if not _danger(k.global_position):
			_step(k, gap_px * (i + 1), delta)


## 걸어온 길에서 테오보다 behind만큼 뒤의 자리로. 멀리 있으면 길 위의 가장 가까운 곳부터 차례로 밟는다
func _step(k: TownPerson, behind: float, delta: float) -> void:
	var goal := 0
	var sum := 0.0
	for j in range(_trail.size() - 1, 0, -1):
		sum += _trail[j].distance_to(_trail[j - 1])
		if sum >= behind:
			goal = j - 1
			break
	if sum < behind:
		return  # 아직 그만큼 걷지 않았다
	var near := 0
	for j in goal + 1:
		if _trail[j].distance_squared_to(k.global_position) <= _trail[near].distance_squared_to(k.global_position):
			near = j
	k.global_position = k.global_position.move_toward(_trail[mini(near + 3, goal)], run_mps * NoiseBus.METER * delta)


func _danger(at: Vector2) -> bool:
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and u.awareness() == "alerted" and u.global_position.distance_to(at) <= hide_m * NoiseBus.METER:
			return true
	return false


func _draw() -> void:
	# 벽 위쪽의 갈라진 틈
	var hole := PackedVector2Array([Vector2(-44, -26), Vector2(-30, -58), Vector2(-6, -70), Vector2(22, -64), Vector2(42, -40), Vector2(34, -22), Vector2(-20, -18)])
	draw_colored_polygon(hole, Color(0.04, 0.03, 0.04))
	draw_polyline(hole + PackedVector2Array([hole[0]]), Color(0.3, 0.26, 0.23), 3.0)
	if not Engine.is_editor_hint() and GameState.flags.has(FLAG):
		return
	for x: float in [-20.0, 3.0, 24.0]:  # 어둠 속에서 내다보는 눈
		for s: float in [-3.5, 3.5]:
			draw_circle(Vector2(x + s, -40), 2.0, Color(0.92, 0.9, 0.8))
