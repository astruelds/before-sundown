@tool
class_name BloatedBoss
extends Undead
## 9장 보스: 수로의 부풀어 오른 망자 (임시 색 네모). 수치는 undead.json bosses.boss_bloated, 규칙은 docs/script_review.md 9장.
##   DORMANT → WAKE → CHASE에서 고른다
##     · 독 토하기: SPIT_AIM(1초, 볼이 부풀고 입가가 초록) → SPIT(앞 부채꼴, 맞으면 4초 중독)
##     · 굴러 덮치기: ROLL_AIM → ROLL(곧게, 막기·패링 안 됨) → 벽·기둥에 박히면 WALL 2초 (때릴 틈)
##   HP 70%·40%: SWELL(3초 부풂) → 터짐(독구름 5초) → DIZZY(작아져 5초 휘청, 피해 더 받음)
##   HP 절반: SLAM(바닥을 내리쳐 배수구를 막음) → 물이 차오르고 가끔 쥐 떼. 두 손잡이를 다 돌리면 SLIP(3초 넘어짐)
##   HP 0: 무릎을 꿇는다(KNEEL). 성물로 한 번 더 치면 끝, 아니면 4초(고대 십자가를 차면 6초) 뒤 다시 일어난다

enum B { DORMANT, WAKE, CHASE, SPIT_AIM, SPIT, ROLL_AIM, ROLL, WALL, SWELL, DIZZY, SLAM, SLIP, REST }

signal hp_changed(left: float, full: float)
signal defeated
signal slammed            # 배수구를 막았다 (2단계)
signal rats_wanted(count: int)

var boss: B = B.DORMANT
var phase2: bool = false

var _moves: Dictionary = {}
var _stats: Dictionary = {}
var _dmg_mult: float = 1.0
var _telegraph: float = 1.0
var _t: float = 0.0
var _dir: Vector2 = Vector2.DOWN
var _hit_done: bool = false
var _ran_px: float = 0.0
var _bursts: int = 0          # 몇 번 터졌나 (swell.at의 번호)
var _last_move: String = ""
var _rats_wait: float = 0.0
var _spin: float = 0.0
var _kneeling: bool = false
var _gone: bool = false
var _start: Vector2
var _start_radius: float = 30.0


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		_start = global_position


func _load_data() -> void:
	var rule: Dictionary = GameData.undead_all.get("bosses", {}).get("boss_bloated", {})
	_moves = rule.get("pattern", {}).get("moves", {})
	_stats = rule.get("stats", {})
	var diff := GameData.get_difficulty(GameState.difficulty)
	_dmg_mult = float(diff.get("enemy_damage", 1.0))
	_telegraph = float(diff.get("boss_telegraph_mult", 1.0))
	_data = {"rank": "boss", "tier": "boss", "defense": _stats.get("defense", 0.0)}
	rank = "boss"
	max_hp = float(_stats.get("hp", 620)) * float(diff.get("enemy_hp", 1.0))
	reset()


## 처음 모습으로 (테오가 쓰러졌다 다시 오면)
func reset() -> void:
	hp = max_hp
	phase2 = false
	_bursts = 0
	_parried = false
	_kneeling = false
	_last_move = ""
	_facing = Vector2.LEFT
	_set_state(State.STAND)
	_set_ai(AI.WANDER)
	_enter(B.DORMANT)
	_apply_time_rules()
	if _start != Vector2.ZERO:
		global_position = _start
	hp_changed.emit(hp, max_hp)


func wake() -> void:
	_find_player()
	_set_ai(AI.CHASE)
	_enter(B.WAKE, float(_moves.get("wake_s", 1.4)))
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))


func _move(n: String) -> Dictionary:
	return _moves.get(n, {})


func _apply_time_rules(_night: bool = false) -> void:
	speed = float(_moves.get("speed_mps", 1.5)) * NoiseBus.METER
	damage = _damage_of("vomit")


func _damage_of(n: String) -> float:
	return float(_stats.get(str(_move(n).get("damage", "attack_normal")), 21)) * _dmg_mult


func _on_noise(_at: Vector2, _radius_px: float) -> void:
	pass


func take_stone_hit(_dmg: float, at: Vector2) -> void:
	if boss != B.DORMANT:
		HitFeel.spawn_impact(get_parent(), at + Vector2(0, -20), "normal", 0)


func _enter(b: B, seconds: float = 0.0) -> void:
	boss = b
	_t = seconds
	velocity = Vector2.ZERO
	queue_redraw()


# ---------------------------------------------------------------- 생각

func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint() and boss in [B.REST, B.WALL, B.DIZZY, B.SLIP, B.SWELL]:
		_t -= delta  # 때릴 틈과 부푸는 시간은 맞는 동안에도 흐른다
	super._physics_process(delta)


func _act(delta: float) -> void:
	_find_player()
	if boss == B.DORMANT or _player == null or (_player as Player).health.is_down():
		velocity = Vector2.ZERO
		return
	if boss not in [B.REST, B.WALL, B.DIZZY, B.SLIP, B.SWELL]:
		_t -= delta
	if phase2:
		_rats_wait -= delta
		if _rats_wait <= 0.0:
			var r := _move("rats")
			_rats_wait = float(r.get("every_s", 14))
			var n: Array = r.get("count", [3, 4])
			rats_wanted.emit(randi_range(int(n[0]), int(n[1])))
	match boss:
		B.WAKE, B.REST, B.WALL, B.DIZZY, B.SLIP, B.SLAM:
			if _t <= 0.0:
				_enter(B.CHASE)
		B.CHASE:
			_choose(delta)
		B.SPIT_AIM:
			_look(float(_move("vomit").get("aim_lock_s", 0.3)))
			if _t <= 0.0:
				_spit()
		B.SPIT:
			if _t <= 0.0:
				_enter(B.REST, float(_move("vomit").get("rest_s", 1.6)))
		B.ROLL_AIM:
			_look(float(_move("roll").get("aim_lock_s", 0.35)))
			if _t <= 0.0:
				_ran_px = 0.0
				_hit_done = false
				_enter(B.ROLL)
		B.ROLL:
			_roll(delta)
		B.SWELL:
			if _t <= 0.0:
				_burst()


## 겨누다가 끝나기 직전에 방향이 굳는다
func _look(lock_s: float) -> void:
	if _t > lock_s:
		var to := _player.global_position - global_position
		if to.length() > 1.0:
			_dir = to.normalized()
			_facing = _dir


## 가까우면 토하고, 멀거나 방금 토했으면 구른다
func _choose(delta: float) -> void:
	var to := _player.global_position - global_position
	var dist := to.length() / NoiseBus.METER
	var v := _move("vomit")
	if dist <= float(v.get("range_m", 5)) * 0.85 and _last_move != "vomit":
		_last_move = "vomit"
		_enter(B.SPIT_AIM, float(v.get("windup_s", 1.0)) * _telegraph)
	elif dist >= float(_move("roll").get("min_m", 2.5)):
		_last_move = "roll"
		_enter(B.ROLL_AIM, float(_move("roll").get("windup_s", 0.8)) * _telegraph)
	elif _last_move == "vomit":
		_last_move = ""  # 바로 앞에 붙어 있으면 다시 토한다
	else:
		_walk_to(_player.global_position, speed, delta)


func _spit() -> void:
	var v := _move("vomit")
	_enter(B.SPIT, float(v.get("spray_s", 0.5)))
	SfxCue.play(get_parent(), global_position, "boss_bloated_spit")
	var to := _player.global_position - global_position
	if to.length() <= float(v.get("range_m", 5)) * NoiseBus.METER \
			and absf(_dir.angle_to(to)) <= deg_to_rad(float(v.get("cone_deg", 70)) / 2.0) and _clear_line(_player.global_position):
		var safe: bool = (_player as Player).dodge.is_invincible()
		_strike(_damage_of("vomit"), "normal", false)
		if not safe:
			(_player as Player).poison.infect(float(v.get("poison_s", 4)))


func _roll(delta: float) -> void:
	var r := _move("roll")
	_spin += delta * 14.0
	var step := _dir * float(r.get("speed_mps", 8)) * NoiseBus.METER * delta
	var hit := move_and_collide(step)
	_ran_px += step.length()
	var hb := get_node("Hurtbox") as Hurtbox
	var touch := hb.get_center().distance_to(_player_hurtbox.get_center()) <= hb.radius + _player_hurtbox.radius
	if ((hit and hit.get_collider() is Player) or touch) and not _hit_done:
		_hit_done = true
		_strike(_damage_of("roll"), "heavy", true)
		if hit:
			_enter(B.REST, float(r.get("rest_s", 1.2)))
		return
	if hit and not hit.get_collider() is Player:
		HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
		HitFeel.spawn_impact(get_parent(), hit.get_position() + Vector2(0, -20), "heavy", 3)
		SfxCue.play(get_parent(), global_position, "stone_thud")
		_enter(B.WALL, float(r.get("wall_stun_s", 2.0)))
	elif _ran_px >= float(r.get("max_m", 20)) * NoiseBus.METER:
		_enter(B.REST, float(r.get("rest_s", 1.2)))


## 터진다: 방에 독구름, 몸은 작아져 휘청인다
func _burst() -> void:
	var s := _move("swell")
	SfxCue.play(get_parent(), global_position, "boss_bloated_burst")
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
	PoisonCloud.burst(get_parent(), global_position, float(s.get("radius_m", 6.5)) * NoiseBus.METER, float(s.get("cloud_s", 5)), float(s.get("poison_s", 4)))
	_enter(B.DIZZY, float(s.get("dizzy_s", 5)))


## 배수 손잡이 둘이 다 돌아갔다: 물이 한꺼번에 빠지며 미끄러진다
func slip() -> void:
	if _kneeling or _gone:
		return
	if boss == B.SWELL:
		return  # 부푸는 중이면 그대로 터진다
	_enter(B.SLIP, float(_move("water").get("slip_s", 3)))
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))


func _strike(dmg: float, grade: String, unblockable: bool) -> void:
	_player_hurtbox.take_hit({"damage": dmg, "dir": _dir, "from": _center(), "step": 1, "crit": false,
		"grade": grade, "push_m": 0.0, "knockdown": false, "attacker": self, "unblockable": unblockable,
		"throw_m": 1.6 if unblockable else 0.0,
		"hit_point": HitFeel.hit_point(_player_hurtbox.get_center(), _player_hurtbox.radius, _dir)})


# ---------------------------------------------------------------- 맞기

## 터진 뒤 작아진 몸은 피해를 더 받는다
func _adjust_damage(info: Dictionary) -> float:
	return super._adjust_damage(info) * (float(_move("swell").get("dizzy_damage_mult", 1.5)) if boss == B.DIZZY else 1.0)


func _on_hit_taken(info: Dictionary) -> void:
	if boss in [B.DORMANT, B.WAKE] or _gone:
		return
	super._on_hit_taken(info)
	hp_changed.emit(hp, max_hp)


func _can_hit_while_down() -> bool:
	return _kneeling


func _on_hit(info: Dictionary) -> void:
	if _kneeling:
		if _last_finish and _state_time > 0.35:  # 무릎을 꿇은 그 한 방이 아니라, 새로 친 성물
			_finish()
		return
	if hp <= 0.0:
		_kneeling = true
		_revive_s = maxf(float(_night_rules().get("revive_seconds", 4.0)), float(info.get("revive_s", 0.0)))
		_enter(B.REST, 99.0)
		HitFeel.punch_zoom(get_tree())
		return
	if not _parried:
		_stun_left = 0.0
	_push_left = 0.0
	if boss in [B.SWELL, B.SLAM]:
		return
	if not phase2 and hp <= max_hp * float(GameData.undead_all.get("boss_rules", {}).get("phase2_at_hp", 0.5)):
		_start_phase2()
		return
	var at: Array = _move("swell").get("at", [0.7, 0.4])
	if boss != B.DIZZY and _bursts < at.size() and hp <= max_hp * float(at[_bursts]):
		_bursts += 1
		SfxCue.play(get_parent(), global_position, "boss_bloated_swell")
		_enter(B.SWELL, float(_move("swell").get("swell_s", 3)))


func _start_phase2() -> void:
	phase2 = true
	_rats_wait = float(_move("rats").get("first_s", 8))
	_enter(B.SLAM, float(_move("water").get("slam_s", 1.2)))
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
	HitFeel.punch_zoom(get_tree())
	slammed.emit()


## 무릎을 꿇고 있다: 시간이 지나면 다시 일어나고, 성물로 끝나면 회색 먼지로 흩어진다
func _on_dead_process(delta: float) -> void:
	if _gone:
		_fade += delta / 1.4
		modulate.a = 1.0 - _fade
		if _fade >= 1.0:
			queue_free()
		return
	if _state_time < _revive_s:
		return
	_kneeling = false
	hp = max_hp * float(_moves.get("revive_hp", 0.2))
	hp_changed.emit(hp, max_hp)
	_set_state(State.STAND)
	_set_ai(AI.CHASE)
	_enter(B.CHASE)


func _finish() -> void:
	_gone = true
	_kneeling = false
	_last_holy = true
	HitFeel.punch_zoom(get_tree(), 0.1)
	_finish_fx()
	remove_from_group("targetable")
	defeated.emit()


func _on_staggered() -> void:
	_enter(B.CHASE)


func is_kneeling() -> bool:
	return _kneeling


func awareness() -> String:
	return "" if boss == B.DORMANT or state == State.DEAD else super.awareness()


# ---------------------------------------------------------------- 임시 그림

func _draw() -> void:
	if state != State.DEAD:
		super._draw()
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.05, 0.72))  # 무릎을 꿇은 몸 (눕지 않는다)
	_draw_shape(_flash_white if _flash_left > 0.0 else 0.0, 0.25)
	draw_set_transform(Vector2.ZERO)


## 몸이 부푼 정도 (1 = 보통)
func _puff() -> float:
	match boss:
		B.SWELL:
			return lerpf(1.0, 1.55, clampf(1.0 - _t / maxf(0.1, float(_move("swell").get("swell_s", 3))), 0.0, 1.0)) + 0.03 * sin(_t * 30.0)
		B.DIZZY:
			return 0.68
	return 1.0


func _draw_shape(white: float, dark: float) -> void:
	var col := body_color
	match boss:
		B.SPIT_AIM, B.SPIT: col = col.lerp(Color(0.5, 0.85, 0.25), 0.35)
		B.ROLL_AIM, B.ROLL: col = col.lerp(Color(0.9, 0.3, 0.2), 0.35)
		B.SWELL: col = col.lerp(Color(0.75, 0.85, 0.35), 0.5)
		B.DIZZY, B.WALL, B.SLIP: col = col.lerp(Color(0.5, 0.5, 0.62), 0.4)
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var line := Color(0.1, 0.12, 0.1)
	if boss == B.ROLL_AIM:  # 바닥에 굴러올 길을 보여 준다
		var side := _dir.orthogonal() * body_size.x * 0.5
		var end := _dir * float(_move("roll").get("max_m", 20)) * NoiseBus.METER
		var locked := _t <= float(_move("roll").get("aim_lock_s", 0.35))
		draw_colored_polygon(PackedVector2Array([side, side + end, end - side, -side]), Color(0.9, 0.25, 0.2, 0.35 if locked else 0.18))
	var k := _puff()
	var rx := body_size.x / 2.0 * k
	var ry := body_size.y / 2.0 * k
	if boss == B.ROLL:  # 웅크려 구르는 공
		draw_circle(Vector2(0, -rx), rx, col)
		draw_arc(Vector2(0, -rx), rx, 0, TAU, 28, line, 2.0)
		for i in 3:
			draw_line(Vector2(0, -rx), Vector2(0, -rx) + Vector2.from_angle(_spin + TAU * i / 3.0) * rx, line, 2.0)
		return
	if boss == B.SLIP:
		ry *= 0.55
	var c := Vector2(0, -ry)
	var pts := PackedVector2Array()
	for i in 26:
		var a := TAU * i / 26.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, line, 2.0)
	for s: float in [-1.0, 1.0]:  # 팔
		draw_line(c + Vector2(s * rx * 0.85, -ry * 0.1), c + Vector2(s * (rx + 8.0), ry * (0.1 if boss == B.SLAM else 0.7)), col.darkened(0.2), 9.0)
	var head := c + Vector2(_facing.x * 10.0, -ry - 6.0)
	var cheek := 17.0 if boss == B.SPIT_AIM else 13.0
	draw_circle(head, cheek, col.lightened(0.08))
	draw_arc(head, cheek, 0, TAU, 20, line, 2.0)
	if _facing.y > -0.6:
		var eye := Color(0.12, 0.12, 0.12) if boss == B.DORMANT else Color(0.9, 0.12, 0.12)
		for s: float in [-5.0, 5.0]:
			draw_rect(Rect2(head + Vector2(_facing.x * 4.0 + s - 1.5, -4), Vector2(3, 3)), eye)
		if boss in [B.SPIT_AIM, B.SPIT]:
			draw_circle(head + Vector2(_facing.x * 6.0, 6), 5, Color(0.6, 1.0, 0.3))
	if boss == B.SPIT:  # 독물 부채꼴
		var v := _move("vomit")
		var half := deg_to_rad(float(v.get("cone_deg", 70)) / 2.0)
		var far := float(v.get("range_m", 5)) * NoiseBus.METER * clampf(1.0 - (_t - 0.2) / 0.3, 0.3, 1.0)
		var cone := PackedVector2Array([Vector2(0, -20)])
		for i in 13:
			cone.append(Vector2(0, -20) + _dir.rotated(lerpf(-half, half, i / 12.0)) * far)
		draw_colored_polygon(cone, Color(0.55, 0.85, 0.25, 0.45))
	elif boss == B.SPIT_AIM:  # 어디로 토할지
		var v := _move("vomit")
		var half := deg_to_rad(float(v.get("cone_deg", 70)) / 2.0)
		for s: float in [-half, half]:
			draw_line(Vector2(0, -20), Vector2(0, -20) + _dir.rotated(s) * float(v.get("range_m", 5)) * NoiseBus.METER, Color(0.6, 1.0, 0.3, 0.45), 2.0)
	if boss in [B.DIZZY, B.WALL, B.SLIP]:
		for i in 3:
			var a := Time.get_ticks_msec() / 200.0 + TAU * i / 3.0
			draw_circle(head + Vector2(cos(a) * 18.0, -18 + sin(a) * 5.0), 3, Color(1.0, 0.9, 0.4))


func eye_offsets() -> Array[Vector2]:
	return []
