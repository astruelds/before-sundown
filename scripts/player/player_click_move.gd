class_name PlayerClickMove
extends Node
## 클릭으로 이동·공격 (2026-12-26, docs/script_changes_2026-12.md 5절, player.json click_move). WASD와 함께 쓴다.
##   - 빈 땅 클릭 = 그 자리로 곧장 걷기. 누르고 있으면 커서를 따라간다
##   - 적 클릭(enemy_pick_m 안 빗나가도) = 다가가서, 닿으면 공격(PlayerAttack의 자동 공격). 누르고 있으면 계속 따라간다
##   - Shift + 클릭 = 제자리에서 커서 쪽으로 휘두르기
##   - 사람·물건 클릭 = 그 앞까지 걷기만 (말 걸기·줍기는 G)
## 길을 찾아 돌아가지 않는다. 갈 수 있는 조건은 둘 다: ① 칠해 둔 바닥(ClickFloor) 안 ② 직선에 막는 물체가 없음(레이캐스트)
## 안 맞으면 ✕만 띄우고 안 움직인다(적이면 제자리에서 휘두른다). 가다가 막히면 멈춘다.
## WASD·막기·패링·구르기·앉기·맞음은 클릭 이동을 끊는다.
## 이동키가 마우스 공격보다 먼저 (극본 점검판 공통 규칙): WASD를 누르는 순간 대상·추적·이어치기 예약이 모두 풀린다. 다시 공격하려면 새로 클릭
## 다른 스크립트가 읽는 것: get_input() = 걸을 방향, claimed = 이번 클릭을 이동으로 썼다(공격 아님), swing_here = 커서 쪽으로 휘두르기

enum Mode { NONE, GROUND, ENEMY }

var claimed: bool = false
var swing_here: bool = false
## 자동 시험용: INF가 아니면 마우스 대신 이 맵 좌표를 쓴다
var point_override: Vector2 = Vector2.INF

var mode: Mode = Mode.NONE
var _goal: Vector2 = Vector2.ZERO
var _enemy: HitBody = null
var _holding: bool = false       # 이 이동을 시작한 클릭을 아직 누르고 있다
var _blocked_cursor: Vector2 = Vector2.INF   # 누른 채 막혀 멈춘 때의 커서 자리 (커서를 옮기면 다시 걷는다)
var _was_locked: bool = false
var _key_moved: bool = false     # 지난 프레임에도 이동키를 누르고 있었다
var _player: Player
var _fx: ClickMoveFx


func _ready() -> void:
	_player = get_parent() as Player
	process_physics_priority = -10  # 테오의 이동·앉기·공격보다 먼저 클릭의 뜻을 정한다
	_fx = ClickMoveFx.new()
	_fx.name = "ClickMoveFx"
	add_child(_fx)


func _rule(key: String, fallback: float) -> float:
	return float(GameData.player.get("click_move", {}).get(key, fallback))


func point() -> Vector2:
	return point_override if point_override != Vector2.INF else _player.get_global_mouse_position()


func is_moving() -> bool:
	return mode != Mode.NONE


func stop() -> void:
	mode = Mode.NONE
	_enemy = null


## 걸을 방향 (길이 1, 다 왔을 때만 짧아진다). 클릭 이동 중이 아니면 0
func get_input() -> Vector2:
	if mode == Mode.NONE or (mode == Mode.ENEMY and _enemy_in_reach()):
		return Vector2.ZERO
	var to := _goal - _player.global_position
	var step := _player.walk_speed * get_physics_process_delta_time()
	return to.normalized() * minf(1.0, to.length() / maxf(step, 0.01))


static func _wasd() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## 이동키(WASD·방향키·스틱)를 누르고 있나
func is_key_moving() -> bool:
	return _wasd() != Vector2.ZERO


## 이동키를 누르면 마우스 공격을 모두 푼다: 대상, 쫓아가기, 이어치기 예약
func _release_attack() -> void:
	stop()
	_holding = false
	if _player.targeting and _player.targeting.target != null:
		_player.targeting.clear_target()
	var fresh := ["move_left", "move_right", "move_up", "move_down"].any(func(a: String) -> bool: return Input.is_action_just_pressed(a))
	if _player.attack and (fresh or not _key_moved):
		_player.attack.drop_queue()


## 지금 클릭으로 걸을 수 있는 상태인가
func _can_walk() -> bool:
	var p := _player
	if p.pose != "" or p.is_elevated() or _wasd() != Vector2.ZERO:
		return false
	if p.health and (p.health.is_down() or p.health.is_pushed()):
		return false
	return not (p.dodge and p.dodge.is_rolling()) and not (p.block and p.block.is_blocking()) \
		and not (p.parry and p.parry.is_parrying())


func _physics_process(_delta: float) -> void:
	claimed = false
	swing_here = false
	var pressed := Input.is_action_just_pressed("attack")
	if _player.steps and _player.steps.is_replaying():
		pressed = false  # 일어서며 대신 눌러 준 공격이지 새 클릭이 아니다
	if not Input.is_action_pressed("attack"):
		_holding = false
	if is_key_moving() and _player.pose == "":
		_release_attack()
	_key_moved = is_key_moving()
	var walk := _can_walk()
	var cut := Input.is_action_just_pressed("crouch") or Input.is_action_just_pressed("dodge") \
		or Input.is_action_just_pressed("block") or Input.is_action_just_pressed("parry")
	if not walk or cut:
		stop()
		_holding = false
	if pressed and _was_locked:
		claimed = true  # 타이밍 바를 멈춘 클릭: 이동도 공격도 아니다
	elif pressed and not _player.mouse_on_ui():
		_on_press(walk and not cut)
	elif _holding:
		_on_hold()
	_was_locked = _player.is_locked_pose()
	_update()
	_fx.cursor = ""
	if _holding and mode != Mode.ENEMY:
		_fx.cursor = "ok" if mode == Mode.GROUND or _near(point()) else "no"
		_fx.cursor_at = point()


func _on_press(walk: bool) -> void:
	if _player.attack and _player.attack.can_counter():
		return  # 패링 뒤 반격이 먼저
	if _wasd() != Vector2.ZERO:
		return  # WASD가 우선: 지금처럼 움직이면서 휘두른다
	if Input.is_action_pressed("sprint"):
		stop()
		swing_here = true  # Shift + 클릭: 제자리 휘두르기
		return
	if not walk:
		return
	stop()
	_blocked_cursor = Vector2.INF
	var at := point()
	var enemy := _player.targeting.pick_near(at, _rule("enemy_pick_m", 0.6) * NoiseBus.METER) if _player.targeting else null
	if enemy:
		if _player.global_position.distance_to(enemy.global_position) <= _rule("enemy_chase_max_m", 8.0) * NoiseBus.METER:
			_press_enemy(enemy)
			return
		at = enemy.global_position  # 너무 멀다: 공격하러 가지 않고 그 자리까지만
	else:
		var thing := _thing_at(at)
		if thing:
			at = _front_of(thing)
			if at == Vector2.INF:
				claimed = true  # 이미 앞에 있다
				return
	claimed = true
	_holding = true
	if can_go(at):
		_goal = at
		mode = Mode.GROUND
		_fx.ring(at)
	else:
		_fx.cross(at)


func _press_enemy(enemy: HitBody) -> void:
	_player.targeting.set_target(enemy)
	if _enemy_reachable(enemy):
		_enemy = enemy
		_goal = enemy.global_position
		mode = Mode.ENEMY
		_holding = true
		claimed = not _enemy_in_reach()  # 이미 닿으면 PlayerAttack이 바로 친다
	elif not _enemy_in_reach():
		swing_here = true  # 다가갈 수 없다: 지금처럼 제자리에서 휘두른다


## 누르고 있는 동안: 땅이면 커서를 따라 목표를 옮긴다 (적이면 _update가 따라간다)
func _on_hold() -> void:
	if mode == Mode.ENEMY or _enemy != null:
		return
	var at := point()
	if _blocked_cursor != Vector2.INF:
		if at.distance_to(_blocked_cursor) < 16.0:
			return
		_blocked_cursor = Vector2.INF
	if _near(at):
		stop()
	elif can_go(at):
		_goal = at
		mode = Mode.GROUND
	else:
		stop()


func _near(at: Vector2) -> bool:
	return _player.global_position.distance_to(at) <= _rule("arrive_m", 0.1) * NoiseBus.METER


func _enemy_in_reach() -> bool:
	return _player.attack != null and _player.attack.target_in_reach()


func _update() -> void:
	match mode:
		Mode.GROUND:
			if _near(_goal):
				stop()
		Mode.ENEMY:
			if not is_instance_valid(_enemy) or _enemy.is_dead() or _player.targeting.target != _enemy:
				stop()
				_holding = false  # 쓰러뜨렸다: 다시 눌러야 움직인다
				return
			if _enemy_in_reach():
				# 앉은 채 다가왔으면 일어서서 친다
				if _player.steps and _player.steps.is_crouched:
					_player.steps.stand_for("block")
				if not _holding:
					stop()  # 한 번 클릭: 다가가는 것은 여기까지, 공격은 자동 공격이 잇는다
				return
			if _enemy_reachable(_enemy):
				_goal = _enemy.global_position
			else:
				stop()
				_holding = false


## 테오가 움직인 뒤 Player가 부른다: 무엇이 앞을 막았으면 그 자리에서 멈춘다
func check_blocked(want: Vector2) -> void:
	if mode == Mode.NONE or want.length() < 1.0:
		return
	for i in _player.get_slide_collision_count():
		if want.normalized().dot(-_player.get_slide_collision(i).get_normal()) > 0.2:
			stop()
			_blocked_cursor = point()
			return


# ---------------------------------------------------------------- 갈 수 있는 조건

func can_go(at: Vector2) -> bool:
	return ClickFloor.is_floor(get_tree(), at) and clear_line(at)


func _enemy_reachable(enemy: HitBody) -> bool:
	return ClickFloor.is_floor(get_tree(), enemy.global_position) and clear_line(enemy.global_position, enemy)


## 테오와 at 사이 직선이 트여 있나: 발 너비만큼 벌린 세 줄을 쏜다 (벽 1번 층 + 소품 6번 층 + 물 10번 층)
func clear_line(at: Vector2, except: HitBody = null) -> bool:
	var from := _player.global_position + Vector2(0, -5)
	var to := at + Vector2(0, -5)
	var side := (to - from).normalized().orthogonal() * 9.0
	var skip: Array[RID] = [_player.get_rid()]
	if except:
		skip.append(except.get_rid())
	for off: Vector2 in [Vector2.ZERO, side, -side]:
		var q := PhysicsRayQueryParameters2D.create(from + off, to + off, 1 | 32 | WaterArea.LAYER, skip)
		if not _player.get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


## 클릭한 자리의 사람·물건 (G로 무언가 할 수 있는 것). 사다리는 바닥이 아니라 뺀다
func _thing_at(at: Vector2) -> Interactable:
	var best: Interactable = null
	for n in get_tree().get_nodes_in_group(Interactable.GROUP):
		var it := n as Interactable
		if it == null or it is Ladder or not it.is_visible_in_tree():
			continue
		if Rect2(it.global_position + Vector2(-20, -52), Vector2(40, 60)).has_point(at) \
				and (best == null or it.global_position.y > best.global_position.y):
			best = it
	return best


## 그 앞에 설 자리: 테오 쪽으로, G가 닿는 거리의 0.8. 이미 그 안이면 INF
func _front_of(thing: Interactable) -> Vector2:
	var off := _player.global_position - thing.global_position
	var reach := thing.get_range_px() * 0.8
	return Vector2.INF if off.length() <= reach else thing.global_position + off.normalized() * reach
