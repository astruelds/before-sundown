@tool
class_name LostChildren
extends Interactable
## 5장 — 무기고 구석, 무너진 받침 뒤에 숨은 아이 둘 (임시 그림, docs/script_review.md 5장). 위치 = 받침 앞 바닥.
## 첫 성물을 얻은 뒤 G → 핍이 먼저 다가가 달랜다 → 받침 뒤에서 나와 테오가 걸어온 길을 그대로 따라온다 (그래서 벽에 걸리지 않는다).
## 쫓아오는 적이 가까우면 그 자리에 멈춰 기다린다. 아이들은 맞지 않는다.

signal found

const FLAG := "ch5_children"   # "found" = 데리고 나가는 중, "home" = 엄마 품으로 돌아감
const COLORS: Array[Color] = [Color(0.75, 0.42, 0.42), Color(0.42, 0.6, 0.72)]
const TALL: Array[float] = [46.0, 40.0]

## 아이들 사이 간격 (걸어온 길을 따라, 픽셀)
@export var gap_px: float = 38.0
@export var run_mps: float = 5.5
## 쫓아오는 적이 이 거리 안이면 멈춘다 (미터, 시험값)
@export var hide_m: float = 6.0
## 받침 뒤에서 부르는 거리 (미터)
@export var call_m: float = 6.0

## 받침 뒤에 웅크린 자리
const BEHIND: Array[Vector2] = [Vector2(-15, -14), Vector2(16, -15)]

var pip: Companion          # 함께 온 핍 (BronzeArmory가 넣어 준다)
var _meeting: bool = false   # 달래는 장면 중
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
	prompt_offset = Vector2(0, -66)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	enabled = false


func can_be_found() -> bool:
	return not GameState.flags.has(FLAG)


## 아이 둘이 모두 테오 곁에 있나 (밧줄을 오르기 전에 본다)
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
	_meeting = true
	SpeechBubble.clear(self)
	player.pose = "climb"  # 장면 동안 못 움직인다
	player.velocity = Vector2.ZERO
	# 핍이 먼저 다가가 무릎을 꿇는다
	if pip.global_position.distance_to(player.global_position) > 6.0 * NoiseBus.METER:
		pip.place(player.global_position + Vector2(-30, 12))
	await pip.go(global_position + Vector2(-8, 30)).finished
	pip.create_tween().tween_property(pip, "scale:y", 0.72, 0.3)
	await get_tree().create_timer(0.7, false).timeout
	DialogBox.play(get_tree(), "ch5_children_found", _stand_up.bind(player))


## 아이들이 받침 뒤에서 일어나 나온다
func _stand_up(player: Player) -> void:
	GameState.flags[FLAG] = "found"
	_meeting = false
	queue_redraw()
	pip.create_tween().tween_property(pip, "scale:y", 1.0, 0.3)
	var last: Tween
	for i in COLORS.size():
		var k := _add_kid(i, position + BEHIND[i])
		last = create_tween()
		last.tween_interval(0.05 + 0.3 * i)
		for to: Vector2 in [Vector2(-56 + 112 * i, -8), Vector2(-44 + 88 * i, 28)]:  # 받침을 돌아서
			last.tween_property(k, "position", position + to, 0.4)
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
			for i in COLORS.size():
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


func _process(_delta: float) -> void:
	if enabled and not Engine.is_editor_hint():
		queue_redraw()  # 떨고 있다


func _draw() -> void:
	# 무너진 받침 뒤에 웅크린 아이 둘 (첫 성물을 얻은 뒤, 찾을 때까지)
	if Engine.is_editor_hint() or (enabled or _meeting) and not GameState.flags.has(FLAG):
		for i in COLORS.size():
			var at := BEHIND[i] + Vector2(sin(Time.get_ticks_msec() / 28.0 + i * 2.0) * 0.8, 0)
			draw_rect(Rect2(at + Vector2(-10, -20), Vector2(20, 20)), COLORS[i])
			draw_rect(Rect2(at + Vector2(-10, -20), Vector2(20, 20)), Color(0.15, 0.1, 0.08), false, 1.0)
			draw_circle(at + Vector2(0, -26), 9.0, Color(0.9, 0.76, 0.62))
	# 기울어 넘어진 돌 받침과 부스러기
	var edge := Color(0.13, 0.11, 0.1)
	for p: PackedVector2Array in [
			PackedVector2Array([Vector2(-38, 0), Vector2(-34, -20), Vector2(2, -12), Vector2(0, 2)]),
			PackedVector2Array([Vector2(4, 2), Vector2(8, -16), Vector2(34, -22), Vector2(38, 0)])]:
		draw_colored_polygon(p, Color(0.46, 0.41, 0.37))
		draw_polyline(p + PackedVector2Array([p[0]]), edge, 2.0)
	for r: Vector3 in [Vector3(-46, 4, 5), Vector3(-10, 8, 4), Vector3(20, 8, 5), Vector3(46, 2, 4)]:
		draw_circle(Vector2(r.x, r.y), r.z, Color(0.4, 0.36, 0.33))
