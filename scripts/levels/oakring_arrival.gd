class_name OakringArrival
extends Node2D
## 4장 저녁의 도착 장면 (docs/script_review.md 4장 "상황"). 새 게임에서 처음 오크링에 들어올 때 한 번만 나온다.
##   ① 노을 진 큰길: 일행이 길가 담 뒤에 숨어 약탈자와 마을 사람의 말다툼을 본다
##   ② 해가 진다: 망자가 빨라지고, 약탈자들은 빈집 지붕으로 올라간다
##   ③ 교회 뒷담: 종지기가 사다리를 내려 준다. 테오는 W를 누르고 있어 직접 오른다 (사다리 배우기) → finished
## 이 장면 동안 망자와 약탈자의 생각(AI)은 멈춰 두고 여기서 움직인다. 그래서 이 장면에서는 다치지 않는다.

signal finished
signal _talked
signal _climbed

@export_group("큰길")
## 숨는 자리의 낮은 담
@export var cover_at: Vector2 = Vector2(1130, 1086)
## 카메라가 보는 곳 (숨은 일행과 교회 앞이 함께 보이게)
@export var road_view: Vector2 = Vector2(1390, 960)
## 일행이 걸어오는 거리와 빠르기, 약탈자가 지붕으로 뛰는 빠르기 (미터/초, 시험값)
@export var walk_mps: float = 3.2
@export var raider_run_mps: float = 5.0
## 해가 지는 데 걸리는 시간 (초)
@export var sunset_s: float = 4.0
## 망자의 느지렁 걸음: 노을 / 해가 진 뒤 (미터/초, 시험값)
@export var shamble_mps: float = 0.4
@export var shamble_night_mps: float = 1.4
## 장면 동안의 어둠 (0~1): 지붕으로 오르는 약탈자와 담을 넘는 일행이 보이게 보통 밤보다 옅게
@export var scene_dark: float = 0.4
@export_group("뒷담")
@export var ladder_x: float = 1400.0
## 사다리 밑 / 담 위 / 마당에 내려선 자리 (맵 y)
@export var foot_y: float = 440.0
@export var top_y: float = 414.0
@export var yard_y: float = 508.0
## 실제로 오르는 높이 (미터). 빠르기는 player.json ladder.climb_mps
@export var wall_m: float = 1.9

var world: Node2D
var player: Player
var pip: TownPerson
var bram: TownPerson
var ringer: TownPerson
var bali: Node2D
var ladders: Dictionary = {}

var _fade: ScreenFade
var _camera: FollowCamera
var _dead: Array[Node2D] = []        # 멈춰 둔 망자
var _dead_home: Dictionary = {}      # 망자 → 원래 자리
var _dead_mps: float = 0.0
var _raider_home: Dictionary = {}    # 약탈자 → 지붕 위 자리
var _yard_home: Dictionary = {}      # 핍·브람·종지기·발리 → 마당 자리
var _cover: StoneWall
var _ladder: Node2D
var _climbing: bool = false
var _climb: float = 0.0              # 0 = 밑, 1 = 담 위
var _carry: bool = false             # 테오가 발리를 안고 있다


func _ready() -> void:
	_fade = ScreenFade.new()
	add_child(_fade)
	_fade.cover()  # 까만 화면에서 시작
	_camera = get_viewport().get_camera_2d() as FollowCamera
	NightVision.scene_limit = scene_dark
	_set_road()
	_run()


func _exit_tree() -> void:
	NightVision.scene_limit = 1.0


func _talk(id: String) -> void:
	DialogBox.play(get_tree(), id, func(): _talked.emit())
	await _talked


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


# ---------------------------------------------------------------- 준비

func _set_road() -> void:
	player.pose = "climb"  # 장면 동안 못 움직이고 공격도 못 한다
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u == null:
			continue
		u.process_mode = Node.PROCESS_MODE_DISABLED
		_dead.append(u)
		_dead_home[u] = u.global_position
		if str(u.name).begins_with("Front"):
			u.visible = false  # 담 밑의 무리는 밤에 개울에서 기어 나온다
	_dead_mps = shamble_mps
	var i := 0
	for n in get_tree().get_nodes_in_group("roof_raider"):
		var r := n as RoofRaider
		r.process_mode = Node.PROCESS_MODE_DISABLED
		_raider_home[r] = r.global_position
		if r.role == "chief":
			r.global_position = Vector2(1536, 1010)
		else:
			r.global_position = Vector2(1400 + i * 62 + (40 if i >= 2 else 0), 1050 + (i % 2) * 26)
			i += 1
	for who: Node2D in [pip, bram, ringer, bali]:
		_yard_home[who] = who.global_position
		if who is TownPerson:
			who.enabled = false
	_cover = StoneWall.new()
	_cover.size = Vector2(190, 14)
	_cover.tall = 26.0
	_cover.position = cover_at
	world.add_child(_cover)
	var start := cover_at + Vector2(-330, 26)
	for k in 4:
		([player, pip, bram, bali][k] as Node2D).global_position = start + _spot(k)
	_camera.follow = false
	_camera.global_position = road_view
	_camera.reset_smoothing()


## 담 뒤에서 일행이 앉는 자리
func _spot(k: int) -> Vector2:
	return Vector2([48, 4, -42, 78][k], [0, 6, 2, 10][k])


func _physics_process(delta: float) -> void:
	for u in _dead:  # 제자리를 느지렁거리며 오간다
		if is_instance_valid(u) and _dead_mps > 0.0:
			var home: Vector2 = _dead_home[u]
			var side := 1.0 if u.get_index() % 2 == 0 else -1.0
			if u.has_meta("back"):
				side = -side
			u.global_position.x += side * _dead_mps * NoiseBus.METER * delta
			if absf(u.global_position.x - home.x) > 50.0 and signf(u.global_position.x - home.x) == side:
				if u.has_meta("back"):
					u.remove_meta("back")
				else:
					u.set_meta("back", true)
	if _climbing:
		_update_climb(delta)
	if _carry:
		bali.global_position = player.global_position + Vector2(10, -14)
		bali.z_index = player.z_index


# ---------------------------------------------------------------- 장면

func _run() -> void:
	await _fade.to(0.0)
	# ① 길가 담 뒤로
	await _walk_all([player, pip, bram, bali], func(k: int) -> Vector2: return cover_at + Vector2(0, 26) + _spot(k), walk_mps)
	pip.tall = 40.0  # 몸을 낮춘다
	bram.tall = 48.0
	await _wait(0.5)
	await _talk("ch4_arrive_road")
	# ② 해가 진다
	var t := create_tween()
	t.tween_method(TimeManager.set_remaining, TimeManager.remaining_s(), 0.5, sunset_s)
	await _wait(sunset_s * 0.45)
	_dead_mps = shamble_night_mps
	await _raiders_up()
	await _talk("ch4_arrive_sunset")
	await _fade.to(1.0)
	# ③ 뒷담 밑
	if t.is_running():
		t.kill()
	TimeManager.start_phase(true)
	_set_back_wall()
	await _wait(0.4)
	await _fade.to(0.0)
	await _talk("ch4_arrive_ringer")
	_ladder.visible = true
	for who: TownPerson in [bram, pip]:
		await _cross(who)
	_carry = true  # 발리는 테오가 안고 오른다
	player.global_position = Vector2(ladder_x, foot_y)
	player.set_elevated(1.0)
	player.z_index = 0
	player.queue_redraw()
	_climbing = true
	_ladder.queue_redraw()
	await _climbed
	await _over(player)
	_carry = false
	bali.z_index = 0
	player.set_elevated(0.0)
	_ladder.visible = false  # 종지기가 끌어올린다
	await _scratch()
	_finish()


func _walk_all(who: Array, to: Callable, mps: float) -> void:
	var longest := 0.0
	for k in who.size():
		var n := who[k] as Node2D
		var at: Vector2 = to.call(k)
		var s := n.global_position.distance_to(at) / (mps * NoiseBus.METER)
		longest = maxf(longest, s)
		create_tween().tween_property(n, "global_position", at, s)
	await _wait(longest)


## 약탈자들이 집 사이를 지나 남쪽 사다리로 지붕에 오른다
func _raiders_up() -> void:
	var longest := 0.0
	var order := {}
	for r: RoofRaider in _raider_home:
		var l: Ladder = ladders[r.team]
		var gap := l.global_position.x + (225.0 if r.team == "roof1" else -140.0)  # 집과 집 사이
		var n := int(order.get(r.team, 0))
		order[r.team] = n + 1
		var t := create_tween()
		var s := 0.5 * n
		if n > 0:
			t.tween_interval(s)
		var at := r.global_position
		for to: Vector2 in [Vector2(gap, 1150), Vector2(gap, 1384), l.global_position + Vector2(0, 18), l._top(), _raider_home[r]]:
			var step := at.distance_to(to) / (raider_run_mps * NoiseBus.METER)
			t.tween_property(r, "global_position", to, step)
			s += step
			at = to
		longest = maxf(longest, s)
	await _wait(longest + 0.3)


func _set_back_wall() -> void:
	_cover.queue_free()
	pip.tall = 54.0
	bram.tall = 68.0
	var y := foot_y - 38.0
	player.global_position = Vector2(ladder_x - 42, y)
	pip.global_position = Vector2(ladder_x + 44, y + 4)
	bram.global_position = Vector2(ladder_x + 92, y)
	bali.global_position = Vector2(ladder_x - 78, y + 8)
	ringer.global_position = Vector2(ladder_x + 40, yard_y - 20)  # 담 너머로 얼굴을 내민다
	player.queue_redraw()
	_ladder = Node2D.new()
	_ladder.position = Vector2(ladder_x, foot_y + 1)
	_ladder.visible = false
	_ladder.draw.connect(_draw_ladder)
	world.add_child(_ladder)
	OverHead.attach_text(_ladder, _draw_hint)
	_camera.global_position = Vector2(ladder_x, 560)
	_camera.reset_smoothing()


func _draw_ladder() -> void:
	for x: float in [-9.0, 9.0]:
		_ladder.draw_line(Vector2(x, 0), Vector2(x, -40), Color(0.62, 0.45, 0.26), 3.0)
	for i in 4:
		_ladder.draw_line(Vector2(-9, -5 - i * 10), Vector2(9, -5 - i * 10), Color(0.7, 0.53, 0.34), 3.0)


## 배우기 안내: [W] 누르고 있기 (밤의 어둠보다 위에 그린다)
func _draw_hint(c: CanvasItem) -> void:
	if not _climbing:
		return
	var text := "[%s] %s" % [PlayerInteract.key_text("move_up"), tr("LADDER_CLIMB_HOLD")]
	var font := ThemeDB.fallback_font
	var at := Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x / 2.0, -112)
	c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, 0.85))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.92, 0.6))


## 사람 하나가 사다리로 담을 넘어 마당의 제자리로 간다
func _cross(who: TownPerson) -> void:
	var t := create_tween()
	t.tween_property(who, "global_position", Vector2(ladder_x, foot_y), 0.4)
	t.tween_property(who, "global_position", Vector2(ladder_x, top_y), 0.7)
	await t.finished
	await _over(who)
	create_tween().tween_property(who, "global_position", _yard_home[who],
		who.global_position.distance_to(_yard_home[who]) / (walk_mps * NoiseBus.METER))


## 담 위에서 마당으로 내려선다
func _over(who: Node2D) -> void:
	who.z_index = 2  # 담보다 앞에 그린다
	var t := create_tween()
	t.tween_property(who, "global_position", Vector2(ladder_x, yard_y), 0.6)
	await t.finished
	who.z_index = 0


## W를 누르고 있으면 오르고 S를 누르면 내려온다 (지붕 사다리와 같은 빠르기)
func _update_climb(delta: float) -> void:
	var mps := float(GameData.player.get("ladder", {}).get("climb_mps", 1.6))
	_climb = clampf(_climb - Input.get_axis("move_up", "move_down") * mps * delta / wall_m, 0.0, 1.0)
	player.global_position = Vector2(ladder_x, lerpf(foot_y, top_y, _climb))
	player.queue_redraw()
	if _climb >= 1.0:
		_climbing = false
		_ladder.queue_redraw()
		_climbed.emit()


## 바로 아래까지 다가온 망자가 빈 담벽을 긁는다
func _scratch() -> void:
	var u := world.get_node_or_null("North1") as Node2D
	if u == null:
		return
	_dead.erase(u)
	u.global_position = Vector2(ladder_x + 300, foot_y - 46)
	var t := create_tween()
	t.tween_property(u, "global_position", Vector2(ladder_x + 6, foot_y - 6), 1.6)
	for i in 3:
		t.tween_property(u, "global_position:x", ladder_x - 4, 0.14)
		t.tween_property(u, "global_position:x", ladder_x + 8, 0.14)
	await t.finished


func _finish() -> void:
	for u: Node2D in _dead_home:
		if is_instance_valid(u):
			if u.name != &"North1":  # 담을 긁던 망자는 제 순찰 길로 걸어서 돌아간다
				u.global_position = _dead_home[u]
			u.remove_meta("back")
			u.visible = true
			u.process_mode = Node.PROCESS_MODE_INHERIT
	for r: RoofRaider in _raider_home:
		r.global_position = _raider_home[r]
		r.process_mode = Node.PROCESS_MODE_INHERIT
	for who: Node2D in _yard_home:
		create_tween().tween_property(who, "global_position", _yard_home[who], 0.8)
		if who is TownPerson:
			who.enabled = (who as TownPerson).can_talk
	_ladder.queue_free()
	player.pose = ""
	player.velocity = Vector2.ZERO
	player.queue_redraw()
	_camera.follow = true
	create_tween().tween_method(func(v: float): NightVision.scene_limit = v, scene_dark, 1.0, 0.9)
	finished.emit()
	get_tree().create_timer(1.0, false).timeout.connect(queue_free)
