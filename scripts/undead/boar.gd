@tool
class_name Boar
extends Undead
## 멧돼지 (6장, 임시 색 네모). 우두머리(beast_boar_elite)와 새끼(beast_boar_piglet). 수치는 undead.json charge·after_stun.
## 망자(Undead)의 배회·보기·듣기를 그대로 쓰고, 싸우는 방법만 바꾼다:
##   땅 긁기 SCRATCH(신호) → 돌진 CHARGE(직진만) → 무엇에 박았나
##     · 돌담(boar_wall 그룹) → 기절 STUN 5초, 머리 위 뱅글뱅글, 방어 크게 감소 → 이때 때린다
##     · 울타리(BoarFence) → 금이 간다
##     · 테오 → 우두머리는 막기·패링이 안 통하고 튕겨 나가 다친다. 새끼는 막기·패링 가능(패링하면 나가떨어짐)
##   기절이 풀리면 melee_s 동안 가까이서 보통 공격(엄니·들이받기, 막기·패링 가능). far_m보다 멀어지면 다시 돌진
## 어미(mother)가 있는 새끼: 어미 뒤 2~3m를 꽥꽥거리며 따라다니고, 테오가 가까우면 짧게 들이받기만 한다. 어미가 어지러우면 곁에 바짝 붙고,
##   어미가 쓰러지면 숲으로 달아난다 (undead.json beast_boar_piglet.follow, flee_path)
## 새끼 다섯 가운데 셋이 쓰러지면 남은 둘은 달아난다 (quests.json siege_buddlemok.day.piglets)

## 돌진이 끝났다: player(테오를 받음) / ally(자경단원을 받음) / wall(돌담) / fence(울타리) / miss(그 밖)
signal charge_over(what: String)

enum B { NONE, SCRATCH, CHARGE, STUN, REST, FLEE }

## 새끼 무리 이름 (같은 이름끼리 쓰러진 수를 센다). 비면 무리 없음
@export var herd: String = ""
## 돌진할 때 자경단원까지 살피는 거리 (미터). 시야 배율(undead.json sight_mult)이 곱해진다
@export var ally_notice_m: float = 10.0

## 이야기 장면 동안 서 있기만 한다
var hold: bool = false
## 이번 돌진이 노리는 상대 (테오 또는 자경단원)
var _mark: Node2D = null
var boar: B = B.NONE
var melee_left: float = 0.0     # 기절이 풀린 뒤 가까이서 싸우는 시간
var _b_time: float = 0.0
var _charge_dir: Vector2 = Vector2.RIGHT
var _charged_px: float = 0.0
var _melee_mult: float = 1.0
var _big: bool = true
var _counted: bool = false
## 따라다니는 어미 (6장 골목의 새끼 둘). 없으면 혼자 싸운다
var mother: Boar = null
## 어미 뒤에서 옆으로 벌어지는 쪽 (-1 왼쪽, 1 오른쪽)
var side_of_mother: float = 1.0
## 달아날 때 차례로 지나는 자리. 비면 테오 반대쪽으로 달아난다
var flee_path: PackedVector2Array = PackedVector2Array()
var _ram_wait: float = 0.0
var _squeal_wait: float = 0.0


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	_big = rank == "elite"
	if _big and can_target:
		add_to_group("boar_boss")
	attack_range_m = 1.4 if _big else 0.9
	var k := float(_data.get("scale", 1.0))
	if k != 1.0:
		body_size *= k
		hp_bar_y *= k
		var foot := get_node("Foot") as CollisionShape2D
		var shape := foot.shape.duplicate() as RectangleShape2D
		shape.size *= k
		foot.shape = shape
		var hb := get_node("Hurtbox") as Hurtbox
		hb.radius *= k
		hb.position *= k
	if herd != "":
		add_to_group("herd_" + herd)


## 화난 우두머리는 뒤로 돌아가도 테오를 놓치지 않는다 (거리 안이고 벽에 가리지 않으면)
func _can_see_player() -> bool:
	if _big and ai in [AI.CHASE, AI.WINDUP, AI.SWING, AI.RECOVER] and _player is Player and is_instance_valid(_player_hurtbox):
		var p := _player as Player
		if p.is_hidden() or (p.health and p.health.is_down()):
			return false
		return global_position.distance_to(p.global_position) <= sight_px and _clear_line(p.global_position)
	return super._can_see_player()


func _rule() -> Dictionary:
	return _data.get("charge", {})


## 돌진이 테오에게 닿기도 전에 끝났나 (너무 멀리서 달려와 아직 앞에 있다)
func fell_short() -> bool:
	return _player != null and _charge_dir.dot(_player.global_position - global_position) > 40.0


func is_stunned() -> bool:
	return boar == B.STUN


const UNDEAD_LAYER := 4   # 3번 층(undead)


## 어미를 따라다니게 한다. 어미와 새끼는 서로 길을 막지 않는다
func follow(who: Boar, side: float, path: PackedVector2Array) -> void:
	mother = who
	side_of_mother = side
	flee_path = path
	_squeal_wait = randf_range(0.2, 1.5)
	collision_mask &= ~UNDEAD_LAYER
	add_collision_exception_with(who)
	who.add_collision_exception_with(self)


func _enter(s: B, seconds: float = 0.0) -> void:
	boar = s
	_b_time = seconds
	velocity = Vector2.ZERO
	queue_redraw()


func _physics_process(delta: float) -> void:
	# 기절·쉬는 시간은 맞아서 굳는 동안에도 흐른다 (때릴수록 기절이 길어지지 않게)
	if not Engine.is_editor_hint() and boar in [B.STUN, B.REST]:
		_b_time -= delta
	super._physics_process(delta)


func _act(delta: float) -> void:
	_find_player()
	if hold and boar != B.FLEE:
		velocity = Vector2.ZERO
		return
	melee_left = maxf(0.0, melee_left - delta)
	if mother != null and boar != B.FLEE:
		_squeal(delta)
		if not is_instance_valid(mother) or mother.hp <= 0.0:
			run_away()
			return
		if boar == B.NONE:
			_follow(delta)
			return
	match boar:
		B.STUN:
			if _b_time <= 0.0:
				melee_left = float(_data.get("after_stun", {}).get("melee_s", 8.0))
				_enter(B.NONE)
				_set_ai(AI.CHASE)
				print("%s: 정신을 차렸다" % name)
		B.REST:
			if _b_time <= 0.0:
				_enter(B.NONE)
		B.SCRATCH:
			_scratch(delta)
		B.CHARGE:
			_charge(delta)
		B.FLEE:
			_run(delta)
		B.NONE:
			if ai == AI.CHASE and _wants_charge():
				_mark = _pick_mark()
				_enter(B.SCRATCH, float(_rule().get("windup_s", 1.0)))
			else:
				super._act(delta)


func _follow_rule() -> Dictionary:
	return _data.get("follow", {})


## 어미 뒤를 졸졸 따라간다. 테오가 가까우면 짧게 들이받는다 (어미가 어지러우면 곁을 지키느라 들이받지 않는다)
func _follow(delta: float) -> void:
	var r := _follow_rule()
	_ram_wait -= delta
	var m := NoiseBus.METER
	var near: bool = _player != null and _player.global_position.distance_to(global_position) <= float(r.get("ram_near_m", 1.8)) * m
	if near and _ram_wait <= 0.0 and not mother.is_stunned() and _can_see_player():
		_ram_wait = float(r.get("ram_every_s", 3.0))
		_mark = _player
		_enter(B.SCRATCH, float(_rule().get("windup_s", 0.7)))
		return
	var back := -mother._facing.normalized() if mother._facing != Vector2.ZERO else Vector2.LEFT
	var goal := mother.global_position + back * float(r.get("behind_m", 2.4)) * m + back.orthogonal() * side_of_mother * float(r.get("apart_m", 0.7)) * m
	if mother.is_stunned():
		goal = mother.global_position + mother._charge_dir.orthogonal() * side_of_mother * float(r.get("beside_m", 1.5)) * m  # 박은 돌담을 따라 양옆
	var to := goal - global_position
	if to.length() < 8.0:
		velocity = Vector2.ZERO
		_facing = mother._facing if not mother.is_stunned() else (mother.global_position - global_position).normalized()
		return
	# 어미가 돌진해 멀어지면 부리나케 쫓아간다
	var fast := float(r.get("catch_up_mps", 8.0)) if to.length() > 1.5 * m else float(r.get("speed_mps", 4.5))
	velocity = to.normalized() * minf(fast * m, to.length() / maxf(delta, 0.001))
	_facing = to.normalized()
	move_and_slide()


## 꽥꽥 (sfx_cues.json piglet_squeal): 새끼마다 제멋대로
func _squeal(delta: float) -> void:
	_squeal_wait -= delta
	if _squeal_wait > 0.0:
		return
	var every: Array = _follow_rule().get("squeal_every_s", [1.6, 4.0])
	_squeal_wait = randf_range(float(every[0]), float(every[1]))
	SfxCue.play(get_parent(), global_position, "piglet_squeal")


## 돌진할 때인가: 테오가 보이고, 우두머리는 (기절 뒤 가까이 싸우는 때가 아니면) 늘, 새끼는 닿지 않는 거리일 때
func _wants_charge() -> bool:
	if not _can_see_player() or ShelterCross.find_at(get_tree(), _player.global_position) != null:
		return false
	var d := global_position.distance_to(_player.global_position)
	if _big:
		return melee_left <= 0.0 or d >= float(_rule().get("far_m", 4.0)) * NoiseBus.METER
	return d > (attack_range_m + 0.8) * NoiseBus.METER and d <= float(_rule().get("max_m", 5.0)) * NoiseBus.METER


## 가끔은 테오 대신 서 있는 자경단원을 노린다 (undead.json charge.ally_chance)
func _pick_mark() -> Node2D:
	if _big and randf() < float(_rule().get("ally_chance", 0.0)):
		var near: Array[Node2D] = []
		for n in get_tree().get_nodes_in_group("militia"):
			var m := n as Militia
			if m.state == State.STAND and m.global_position.distance_to(global_position) < ally_notice_m * sight_mult() * NoiseBus.METER:
				near.append(m)
		if not near.is_empty():
			return near.pick_random()
	return _player


## 앞발로 땅 긁기: 테오를 노려보다가, 끝나기 직전 방향이 정해진다 (그 뒤로는 직진만)
func _scratch(delta: float) -> void:
	_b_time -= delta
	if _b_time > 0.25:
		var goal := _mark if is_instance_valid(_mark) else _player
		_charge_dir = (goal.global_position - global_position).normalized()
		_facing = _charge_dir
	if _b_time <= 0.0:
		_charged_px = 0.0
		_enter(B.CHARGE)


func _charge(delta: float) -> void:
	var step := _charge_dir * float(_rule().get("speed_mps", 8.0)) * NoiseBus.METER * delta
	var hit := move_and_collide(step)
	_charged_px += step.length()
	if _touches_player():
		_ram_player()
		return
	for n in get_tree().get_nodes_in_group("militia"):
		var m := n as Militia
		if _big and m.state == State.STAND and m.global_position.distance_to(global_position) < 34.0:
			m.run_over(_charge_dir, self)
			_enter(B.REST, float(_rule().get("rest_s", 1.0)))
			charge_over.emit("ally")
			return
	if hit:
		var body := hit.get_collider() as Node
		if body is Player:
			_ram_player()
		elif body and body.is_in_group("boar_wall"):
			_crash()
		else:
			if body is BoarFence and _big:
				(body as BoarFence).hit(int(_rule().get("fence_damage_per_hit", 1)))
			_enter(B.REST, float(_rule().get("rest_s", 1.0)))
			charge_over.emit("fence" if body is BoarFence else "miss")
		return
	var reach := float(_rule().get("max_m", 14.0))
	if mother != null:
		reach = float(_follow_rule().get("ram_max_m", 2.2))  # 짧게 들이받기만
	if _charged_px >= reach * NoiseBus.METER:
		_enter(B.REST, float(_rule().get("rest_s", 1.0)))
		charge_over.emit("miss")


func _touches_player() -> bool:
	if not is_instance_valid(_player_hurtbox) or _too_high():
		return false
	var hb := get_node("Hurtbox") as Hurtbox
	return hb.get_center().distance_to(_player_hurtbox.get_center()) <= hb.radius + _player_hurtbox.radius


## 테오를 들이받았다
func _ram_player() -> void:
	_enter(B.REST, float(_rule().get("rest_s", 1.0)))
	charge_over.emit("player")
	if not is_instance_valid(_player_hurtbox) or _too_high():
		return
	_player_hurtbox.take_hit({"damage": damage, "dir": _charge_dir, "from": _center(), "step": 1, "crit": false,
		"grade": "heavy", "push_m": 0.0, "knockdown": false, "attacker": self,
		"unblockable": bool(_rule().get("unblockable", false)),
		"throw_m": float(_rule().get("throw_m", 0.0)),
		"hit_point": HitFeel.hit_point(_player_hurtbox.get_center(), _player_hurtbox.radius, _charge_dir)})


## 돌담에 박았다: 기절 (새끼는 잠깐 어질)
func _crash() -> void:
	var s := float(_rule().get("wall_hit_stun_s", 1.0))
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	HitFeel.spawn_impact(get_parent(), global_position + _charge_dir * 20.0 + Vector2(0, -16), "heavy", 3)
	NoiseBus.make_noise(global_position, 8.0)
	_set_ai(AI.CHASE)
	_enter(B.STUN, s)
	charge_over.emit("wall")
	print("%s: 돌담에 박음 — %.0f초 기절" % [name, s])


# ---------------------------------------------------------------- 맞기·패링

func get_defense() -> float:
	if is_stunned() and _data.has("defense_stunned"):
		return float(_data["defense_stunned"])
	return super.get_defense()


func _on_hit(info: Dictionary) -> void:
	if boar in [B.STUN, B.FLEE]:
		return
	if _big and hp > 0.0:
		# 버팀: 가죽이 두꺼워 하던 동작이 끊기지 않고 밀리지도 않는다
		_stun_left = 0.0
		_push_left = 0.0
		_pending_fly = false
		if ai in [AI.WANDER, AI.SEARCH]:
			super._on_hit(info)
		return
	if boar != B.NONE:
		_enter(B.NONE)
	super._on_hit(info)


## 패링당했다: 돌진하던 새끼는 나가떨어진다. 보통 공격 중이던 우두머리는 휘청인다
func stagger(seconds: float) -> void:
	var was_charging := boar in [B.CHARGE, B.REST]
	super.stagger(seconds)
	if not _big and was_charging and state == State.STAND:
		_enter(B.NONE)
		_fly_dir = -_charge_dir
		_pending_fly = true


## 돌을 맞으면 화가 나서 던진 테오에게 달려든다 (유인)
func take_stone_hit(dmg: float, at: Vector2) -> void:
	super.take_stone_hit(0.0 if _big else dmg, at)
	_find_player()
	if state == State.STAND and _player:
		alert_to(_player.global_position)


## 보통 공격: 엄니 휘두르기·들이받기 가운데 하나 (피해 배율이 다름)
func _try_hit_player() -> void:
	var list: Array = _data.get("after_stun", {}).get("attacks", [])
	_melee_mult = float(list.pick_random().get("damage_mult", 1.0)) if not list.is_empty() else 1.0
	var full := damage
	damage *= _melee_mult
	super._try_hit_player()
	damage = full


# ---------------------------------------------------------------- 무리

func _on_dead_process(delta: float) -> void:
	if herd != "" and not _counted:
		_counted = true
		var key := "herd_kills_" + herd
		var kills := int(get_parent().get_meta(key, 0)) + 1
		get_parent().set_meta(key, kills)
		var need := int(GameData.quests_all.get("siege_buddlemok", {}).get("day", {}).get("piglets", {}).get("flee_after_kills", 3))
		if kills >= need:
			get_tree().call_group("herd_" + herd, "run_away")
	super._on_dead_process(delta)


## 끽끽대며 달아난다 (5초 뒤 사라짐)
func run_away() -> void:
	if is_dead() or hp <= 0.0 or boar == B.FLEE:
		return
	_enter(B.FLEE, 12.0 if not flee_path.is_empty() else 5.0)
	collision_mask &= ~UNDEAD_LAYER
	SfxCue.play(get_parent(), global_position, "piglet_squeal")
	print("%s: 달아남" % name)


func _run(delta: float) -> void:
	_b_time -= delta
	if _player:
		_facing = (global_position - _player.global_position).normalized()
	if not flee_path.is_empty():
		var to := flee_path[0] - global_position
		if to.length() < 14.0:
			flee_path.remove_at(0)
			if flee_path.is_empty():
				_b_time = 0.0  # 숲속으로 사라졌다
		_facing = to.normalized()
	velocity = _facing * 5.0 * NoiseBus.METER
	move_and_slide()
	if _b_time <= 0.0:
		queue_free()


func awareness() -> String:
	return "" if boar in [B.STUN, B.FLEE] or mother != null else super.awareness()


# ---------------------------------------------------------------- 임시 그림

func _draw_shape(white: float, dark: float) -> void:
	var col := body_color
	if boar == B.CHARGE:
		col = col.lerp(Color(0.9, 0.2, 0.15), 0.45)
	elif state == State.STAND and ai == AI.WINDUP:
		col = col.lerp(Color(0.95, 0.85, 0.3), 0.5)
	elif boar == B.STUN:
		col = col.lerp(Color(0.5, 0.5, 0.6), 0.4)
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var line := Color(0.12, 0.08, 0.06)
	var w := body_size.x
	var h := body_size.y
	var side := 1.0 if _facing.x >= 0.0 else -1.0
	var shake := sin(Time.get_ticks_msec() / 25.0) * 1.5 if boar == B.SCRATCH else 0.0
	draw_rect(Rect2(-w / 2 + shake, -h, w, h * 0.8), col)
	draw_rect(Rect2(-w / 2 + shake, -h, w, h * 0.8), line, false, 1.0)
	for x: float in [-0.35, 0.3]:
		draw_rect(Rect2(x * w, -h * 0.25, w * 0.12, h * 0.25), col.darkened(0.3))  # 다리
	var head := Vector2(side * w * 0.55 + shake, -h * 0.55)
	draw_circle(head, h * 0.32, col.lightened(0.08))
	draw_line(head + Vector2(side * h * 0.15, h * 0.1), head + Vector2(side * h * 0.45, -h * 0.12), Color(0.95, 0.92, 0.82), 3.0)  # 엄니
	draw_circle(head + Vector2(side * 2, -h * 0.08), 2.0, Color(0.85, 0.1, 0.1) if ai == AI.CHASE else Color(0.05, 0.05, 0.05))
	if boar == B.SCRATCH:
		# 앞발로 땅 긁기: 발밑 흙먼지가 뒤로 튄다 (돌진 신호)
		var t := fmod(Time.get_ticks_msec() / 220.0, 1.0)
		for i in 4:
			draw_circle(Vector2(side * w * 0.35 - side * t * (10.0 + i * 7.0), -2.0 - t * (4.0 + i * 3.0)), 3.5 - t * 2.0, Color(0.6, 0.48, 0.32, 1.0 - t))


func _draw_overlay(c: CanvasItem) -> void:
	super._draw_overlay(c)
	if boar == B.STUN and state == State.STAND:
		var t := Time.get_ticks_msec() / 220.0
		for i in 4:  # 머리 위 뱅글뱅글
			var a := t + TAU * i / 4.0
			c.draw_circle(Vector2(cos(a) * 20.0, hp_bar_y + 14.0 + sin(a) * 6.0), 3.0, Color(1, 0.9, 0.35))


func eye_offsets() -> Array[Vector2]:
	return []
