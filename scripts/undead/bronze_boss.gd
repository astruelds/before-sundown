@tool
class_name BronzeBoss
extends Undead
## 5장 보스: 무기고를 지키는 청동기 전사 (임시 색 네모, 몸 1.3배). 수치는 undead.json bosses.boss_bronze_warrior.
## 맞는 몸·방패·동전은 망자(Undead)의 것을 쓰고, 싸우는 방법만 바꾼다:
##   DORMANT(석상처럼 서 있음) → WAKE → CHASE(다가감)에서 하나를 고른다
##     · 창 세 번 찌르기: AIM(바닥에 길 표시) → THRUST(곧게) × 3 → REST(때릴 틈)
##     · 방패 돌진 (방패가 있을 때만): CHARGE_AIM → CHARGE(직진) → 돌기둥이면 방패에 금 + STUCK 3초 + 천장에서 작은 돌, 벽·테오면 REST
##     · 바닥 문양: GLYPH(창을 바닥에 꽂음) → BossFloor가 순서를 보여 주고 같은 순서로 청동 창살
##   HP 절반: 방패를 버리고 빨라진다 (PHASE)
## 맞아도 하던 동작이 끊기지 않는다. 끊기는 것은 패링·돌기둥·방패 부서짐·2단계뿐.

enum B { DORMANT, WAKE, CHASE, AIM, THRUST, CHARGE_AIM, CHARGE, STUCK, GLYPH, REST, PHASE }

signal hp_changed(left: float, full: float)
signal defeated

var boss: B = B.DORMANT
var phase2: bool = false
## 싸우는 방 (이 안에서 부딪힌 벽 칸 = 돌기둥)과 바닥 문양. 장면(BronzeArmory)이 넣어 준다
var floor_fx: BossFloor

var _rule: Dictionary = {}
var _moves: Dictionary = {}
var _stats: Dictionary = {}
var _dmg_mult: float = 1.0
var _telegraph: float = 1.0
var _t: float = 0.0               # 지금 상태의 남은 시간
var _dir: Vector2 = Vector2.DOWN  # 찌르기·돌진 방향
var _thrust_n: int = 0            # 이번 묶음에서 몇 번째 찌르기
var _combos: int = 0              # 돌진 없이 이어 한 찌르기 묶음
var _chase_t: float = 0.0
var _hit_done: bool = false
var _ran_px: float = 0.0
var _glyph_wait: float = 0.0
var _side_left: float = 0.0       # 기둥에 막히면 옆으로 비켜 걷는 시간
var _side_sign: float = 1.0
var _start: Vector2


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		_start = global_position


func _load_data() -> void:
	_rule = GameData.undead_all.get("bosses", {}).get("boss_bronze_warrior", {})
	_moves = _rule.get("pattern", {}).get("moves", {})
	_stats = _rule.get("stats", {})
	var diff := GameData.get_difficulty(GameState.difficulty)
	_dmg_mult = float(diff.get("enemy_damage", 1.0))
	_telegraph = float(diff.get("boss_telegraph_mult", 1.0))
	_data = {"rank": "boss", "tier": "boss", "defense": _stats.get("defense", 0.0),
		"shield_front_block": _moves.get("shield_front_block", 0.6),
		"strong_hits": _rule.get("pattern", {}).get("shield_break", {}).get("strong_hits", {}),
		"drops": _rule.get("drops", {})}
	rank = "boss"
	max_hp = float(_stats.get("hp", 490)) * float(diff.get("enemy_hp", 1.0))
	reset()


## 처음 모습으로 (테오가 쓰러졌다 다시 오면): HP 가득, 방패, 1단계, 제자리에 멈춰 선다
func reset() -> void:
	hp = max_hp
	phase2 = false
	_shield_up = true
	_shield_crack = 0.0
	_combos = 0
	_side_left = 0.0
	_parried = false
	_facing = Vector2.DOWN
	_glyph_wait = float(_move("glyphs").get("first_after_s", 9))
	_set_state(State.STAND)
	_set_ai(AI.WANDER)
	_enter(B.DORMANT)
	_apply_time_rules()
	if _start != Vector2.ZERO:
		global_position = _start
	hp_changed.emit(hp, max_hp)


## 테오가 방에 들어왔다: 눈을 뜬다
func wake() -> void:
	_find_player()
	_set_ai(AI.CHASE)
	_enter(B.WAKE, float(_moves.get("wake_s", 1.4)))
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))


func _move(move_name: String) -> Dictionary:
	return _moves.get(move_name, {})


func _two(key: String, one: float) -> float:
	return float(_move("phase2").get(key, one)) if phase2 else one


## 낮밤에 상관없이 같은 빠르기 (장막 망자가 아니다)
func _apply_time_rules(_night: bool = false) -> void:
	speed = float(_moves.get("speed_mps", 1.8)) * NoiseBus.METER * _two("speed_mult", 1.0)
	damage = _damage_of("thrust")


func _damage_of(move_name: String) -> float:
	return float(_stats.get(str(_move(move_name).get("damage", "attack_normal")), 17)) * _dmg_mult


func _on_noise(_at: Vector2, _radius_px: float) -> void:
	pass  # 소리에 끌리지 않는다. 방에 들어와야 깨어난다


func take_stone_hit(_dmg: float, at: Vector2) -> void:
	if boss != B.DORMANT:
		HitFeel.spawn_impact(get_parent(), at + Vector2(0, -20), "normal", 0)


func _enter(b: B, seconds: float = 0.0) -> void:
	boss = b
	_t = seconds
	_chase_t = 0.0
	velocity = Vector2.ZERO
	if floor_fx and b not in [B.AIM, B.CHARGE_AIM, B.CHARGE]:
		floor_fx.clear_lane()
	queue_redraw()


# ---------------------------------------------------------------- 생각

func _physics_process(delta: float) -> void:
	# 때릴 틈은 맞아서 멈칫하는 동안에도 흐른다 (때릴수록 길어지지 않게)
	if not Engine.is_editor_hint() and boss in [B.REST, B.STUCK]:
		_t -= delta
	super._physics_process(delta)


func _act(delta: float) -> void:
	_find_player()
	_shield_flash = maxf(0.0, _shield_flash - delta)
	if boss == B.DORMANT or _player == null or (_player as Player).health.is_down():
		velocity = Vector2.ZERO
		return
	_glyph_wait -= delta
	if boss not in [B.REST, B.STUCK]:
		_t -= delta
	match boss:
		B.WAKE, B.GLYPH, B.PHASE, B.REST, B.STUCK:
			if _t <= 0.0:
				_enter(B.CHASE)
		B.CHASE:
			_choose(delta)
		B.AIM:
			_aim(_move("thrust"), _reach_m())
			if _t <= 0.0:
				_hit_done = false
				_enter(B.THRUST, float(_move("thrust").get("swing_s", 0.15)))
		B.THRUST:
			_thrust(delta)
		B.CHARGE_AIM:
			_aim(_move("charge"), float(_move("charge").get("max_m", 14)))
			if _t <= 0.0:
				_ran_px = 0.0
				_enter(B.CHARGE)
		B.CHARGE:
			_charge(delta)


func _to_player() -> Vector2:
	return _player.global_position - global_position


func _reach_m() -> float:
	return float(_move("thrust").get("reach_m", 2.6)) + _lunge_m()


func _lunge_m() -> float:
	return _two("lunge_m", float(_move("thrust").get("lunge_m", 0.5)))


## 무엇을 할까: 문양 → (멀거나 찌르기를 거듭했으면) 돌진 → 닿으면 찌르기 → 아니면 다가간다
func _choose(delta: float) -> void:
	_chase_t += delta
	var to := _to_player()
	var dist := to.length() / NoiseBus.METER
	var busy := floor_fx != null and floor_fx.is_busy()
	if floor_fx and not busy and _glyph_wait <= 0.0:
		_start_glyphs()
		return
	var c := _move("charge")
	if _shield_up and not busy and (dist >= float(c.get("min_m", 4)) or _combos >= int(c.get("after_thrusts", 2)) or _chase_t > 3.0):
		_combos = 0
		_enter(B.CHARGE_AIM, _windup(float(c.get("windup_s", 1.0))))
		return
	if dist <= _reach_m() * 0.85 and _clear_line(_player.global_position):
		_combos += 1
		_thrust_n = 0
		_enter(B.AIM, _windup(float(_move("thrust").get("first_windup_s", 0.7))))
		return
	# 다가간다. 기둥에 막히면 잠깐 옆으로 비켜 돈다
	if _side_left > 0.0:
		_side_left -= delta
		if _walk_to(global_position + to.orthogonal().normalized() * _side_sign * 64.0, speed, delta):
			_side_sign = -_side_sign
	elif _walk_to(_player.global_position, speed, delta):
		_side_left = 0.7


## 예고 시간: 2단계 0.8배(0.5초보다 짧아지지 않음), 쉬움 난이도 1.2배
func _windup(s: float) -> float:
	return maxf(0.5, s * _two("windup_mult", 1.0)) * _telegraph


## 예고: 테오를 겨누다가 끝나기 직전에 방향이 굳는다. 바닥에 길을 보여 준다
func _aim(rule: Dictionary, length_m: float) -> void:
	if _t > float(rule.get("aim_lock_s", 0.2)):
		var to := _to_player()
		if to.length() > 1.0:
			_dir = to.normalized()
			_facing = _dir
	if floor_fx:
		var half := float(rule.get("half_width_m", 0.55)) * NoiseBus.METER
		floor_fx.show_lane(global_position, _dir, length_m * NoiseBus.METER, half, _t <= float(rule.get("aim_lock_s", 0.2)))


## 곧게 찌르기: 조금 내디디며, 창이 지나는 길 위에 있으면 맞는다 (한 번 찌를 때 한 번)
func _thrust(delta: float) -> void:
	var r := _move("thrust")
	var from := global_position
	move_and_collide(_dir * _lunge_m() * NoiseBus.METER / float(r.get("swing_s", 0.15)) * delta)
	if not _hit_done:
		var to := _player.global_position - from
		var along := to.dot(_dir)
		var off := absf(to.dot(_dir.orthogonal()))
		if along > -8.0 and along <= float(r.get("reach_m", 2.6)) * NoiseBus.METER + 8.0 \
				and off <= float(r.get("half_width_m", 0.4)) * NoiseBus.METER + 8.0 and _clear_line(_player.global_position):
			_hit_done = true
			_strike(_damage_of("thrust"), "normal")
			if boss != B.THRUST:
				return  # 패링당했다
	if _t > 0.0:
		return
	_thrust_n += 1
	if _thrust_n < int(r.get("count", 3)):
		_enter(B.AIM, _windup(float(r.get("next_windup_s", 0.5))))
	else:
		_rest()


func _rest() -> void:
	_enter(B.REST, _two("rest_s", float(_moves.get("rest_s", 2.5))))


func _charge(delta: float) -> void:
	var c := _move("charge")
	var step := _dir * float(c.get("speed_mps", 7.5)) * NoiseBus.METER * delta
	var hit := move_and_collide(step)
	_ran_px += step.length()
	var hb := get_node("Hurtbox") as Hurtbox
	if (hit and hit.get_collider() is Player) or hb.get_center().distance_to(_player_hurtbox.get_center()) <= hb.radius + _player_hurtbox.radius:
		_strike(_damage_of("charge"), "heavy")
		if boss == B.CHARGE:
			_rest()
		return
	if hit:
		HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
		NoiseBus.make_noise(global_position, 8.0)
		# 방 안쪽에 있는 벽 칸 = 돌기둥 (방 네모 밖의 벽은 그냥 벽)
		if floor_fx and hit.get_collider() is TileMapLayer and floor_fx.room.has_point(hit.get_position() - hit.get_normal() * 4.0):
			_hit_pillar(hit.get_position())
		else:
			_rest()
		return
	if _ran_px >= float(c.get("max_m", 14)) * NoiseBus.METER:
		_rest()


## 돌기둥에 박혔다: 방패에 금이 가고 한동안 못 움직인다
func _hit_pillar(at: Vector2) -> void:
	HitFeel.spawn_impact(get_parent(), at + Vector2(0, -20), "heavy", 3)
	crack_shield(float(_rule.get("pattern", {}).get("shield_break", {}).get("pillar_crack", 0.34)))
	if floor_fx:
		var st := _move("falling_stones")
		floor_fx.drop_stones(at, st, _damage_of("falling_stones") * float(st.get("damage_mult", 0.5)), self, get_parent() as Node2D)
	_enter(B.STUCK, float(_move("charge").get("pillar_stun_s", 3.0)))
	print("청동기 전사: 돌기둥에 박힘 (방패 금 %.2f)" % _shield_crack)


func _start_glyphs() -> void:
	var g := _move("glyphs")
	_glyph_wait = _two("glyph_every_s", float(g.get("every_s", 16)))
	var n := int(_two("glyph_count", float(g.get("count", 4))))
	floor_fx.start(n, g, _damage_of("glyphs"), self)
	var hold := float(g.get("show_each_s", 0.55)) * n + float(g.get("wait_s", 0.7))
	if not phase2:
		hold += float(g.get("burst_each_s", 0.9)) * n  # 1단계는 창살이 다 들어갈 때까지 창을 꽂고 있다 (때릴 틈). 2단계는 창살과 함께 덤빈다
	_enter(B.GLYPH, hold)


func _strike(dmg: float, grade: String) -> void:
	_player_hurtbox.take_hit({"damage": dmg, "dir": _dir, "from": _center(), "step": 1, "crit": false,
		"grade": grade, "push_m": 0.0, "knockdown": false, "attacker": self,
		"hit_point": HitFeel.hit_point(_player_hurtbox.get_center(), _player_hurtbox.radius, _dir)})


# ---------------------------------------------------------------- 맞기

func _on_hit_taken(info: Dictionary) -> void:
	if boss in [B.DORMANT, B.WAKE]:
		return
	super._on_hit_taken(info)
	hp_changed.emit(hp, max_hp)


func _on_hit(info: Dictionary) -> void:
	if hp <= 0.0:
		if state == State.STAND:
			_enter(B.REST, 99.0)
			HitFeel.punch_zoom(get_tree(), 0.1)  # 마지막 한 방은 더 크게
			defeated.emit()
		return
	# 버팀: 하던 동작이 끊기지 않고 밀리지 않는다. 패링당해 휘청이는 동안만 그대로 굳어 있다
	if not _parried:
		_stun_left = 0.0
	_push_left = 0.0
	if info.get("crit", false):
		HitFeel.punch_zoom(get_tree())
	if not phase2 and hp <= max_hp * float(GameData.undead_all.get("boss_rules", {}).get("phase2_at_hp", 0.5)):
		_start_phase2()


## HP 절반: 방패를 버리고 빨라진다 (방패가 먼저 부서졌으면 그대로 빨라진다)
func _start_phase2() -> void:
	phase2 = true
	_parried = false
	_stun_left = 0.0
	if _shield_up:
		_shield_up = false
		if floor_fx:
			floor_fx.drop_shield(global_position, _facing)
		Toast.say(get_tree(), tr("TOAST_BOSS_DROPS_SHIELD"))
	_apply_time_rules()
	_enter(B.PHASE, float(_move("phase2").get("pause_s", 1.2)))
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
	HitFeel.punch_zoom(get_tree())
	print("청동기 전사: 2단계")


## 돌기둥에 박혀 있을 때는 방패를 들지 못한다: 앞에서 쳐도 다 들어가고, 강한 공격은 금도 낸다
func _shield_mult(info: Dictionary) -> float:
	var m := super._shield_mult(info)
	return 1.0 if boss == B.STUCK else m


func crack_shield(amount: float) -> void:
	var had := _shield_up
	super.crack_shield(amount)
	if had and not _shield_up:
		HitFeel.punch_zoom(get_tree())
		_enter(B.REST, float(_moves.get("shield_broken_stun_s", 2.0)))


func _on_staggered() -> void:
	_enter(B.CHASE)


func _drop_coins() -> void:
	super._drop_coins()
	_drop_items()


func awareness() -> String:
	return "" if boss == B.DORMANT else super.awareness()


# ---------------------------------------------------------------- 임시 그림

func _draw_shape(white: float, dark: float) -> void:
	var col := body_color
	match boss:
		B.DORMANT: col = Color(0.42, 0.41, 0.38)
		B.AIM, B.CHARGE_AIM: col = col.lerp(Color(0.95, 0.85, 0.3), 0.5)
		B.THRUST, B.CHARGE: col = col.lerp(Color(0.9, 0.2, 0.15), 0.5)
		B.STUCK, B.REST: col = col.lerp(Color(0.5, 0.5, 0.6), 0.35)
	if phase2 and state != State.DEAD:
		col = col.lerp(Color(0.55, 0.2, 0.55), 0.25)
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var line := Color(0.12, 0.1, 0.08)
	var w := body_size.x
	var h := body_size.y
	var behind := _facing.y < -0.3
	if behind:
		_draw_shield(dark)
		_draw_spear(dark)
	draw_rect(Rect2(-w / 2, -h, w, h), col)
	draw_rect(Rect2(-w / 2, -h, w, h), line, false, 1.5)
	draw_rect(Rect2(-w / 2 - 2, -h - 4, w + 4, 12), Color(0.72, 0.52, 0.28).darkened(dark))  # 청동 투구
	draw_rect(Rect2(-3, -h - 14, 6, 10), Color(0.6, 0.2, 0.18).darkened(dark))              # 투구 장식
	if _facing.y > -0.5:
		var ex := roundf(_facing.x * w * 0.25)
		var eye := Color(0.1, 0.1, 0.1) if boss == B.DORMANT else Color(0.9, 0.1, 0.1)
		draw_rect(Rect2(ex - 8, -h + 13, 4, 4), eye)
		draw_rect(Rect2(ex + 4, -h + 13, 4, 4), eye)
	if not behind:
		_draw_spear(dark)
		_draw_shield(dark)


## 창: 겨눌 때 뒤로 당기고, 찌를 때 길게 뻗는다. 문양을 부를 때는 바닥에 꽂는다
func _draw_spear(dark: float) -> void:
	if state == State.DEAD:
		return
	var hand := Vector2(-_facing.y, _facing.x) * 12.0 + Vector2(0, -34)
	var d := _facing
	var tip := 44.0
	match boss:
		B.AIM: tip = 24.0
		B.THRUST: tip = 84.0
		B.GLYPH:
			d = Vector2.DOWN
			hand = Vector2(22, -46)
		B.DORMANT, B.WAKE:
			d = Vector2.UP
			hand = Vector2(22, -30)
	var a := hand + d * (tip - 78.0)
	var b := hand + d * tip
	draw_line(a, b, Color(0.42, 0.3, 0.18).darkened(dark), 4.0)
	draw_line(b, b + d * 14.0, Color(0.8, 0.6, 0.32).darkened(dark), 7.0)


func eye_offsets() -> Array[Vector2]:
	if boss == B.DORMANT or _facing.y <= -0.5:
		return []
	var ex := roundf(_facing.x * body_size.x * 0.25)
	return [Vector2(ex - 6, -body_size.y + 15), Vector2(ex + 6, -body_size.y + 15)]
