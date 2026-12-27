class_name PlayerRush
extends Node2D
## 기술 "대쉬 차징": 방패를 앞세우고 곧장 달려 앞의 적을 모두 밀어낸다. 테오(Player)의 자식 노드 "Rush".
## 규칙 (data/player.json sk_shield_rush.stages·rush): 달리는 동안
##   - 부딪힌 적마다 한 번씩 맞고, 지나갈 길이 나게 비스듬히 밀려난다. 강한 공격이라 적의 방패에 금이 간다
##   - 정예·보스는 밀리지 않으니 거기서 멈춘다. 벽에 부딪혀도 멈춘다
##   - 앞에서 온 공격은 방패로 막은 셈(막을 수 없는 공격은 그대로). 맞아도 밀리거나 끊기지 않는다. 무적은 아니다
## 몸을 움직이는 일은 PlayerDodge.roll이 한다 (그래서 달리는 동안 공격·막기·바꿔 들기가 저절로 안 된다).

var _player: Player
var _on: bool = false
var _dir: Vector2 = Vector2.RIGHT
var _stage: Dictionary = {}
var _hit: Array[Hurtbox] = []
var _last_at: Vector2
var _stuck_s: float = 0.0
var hits: int = 0                 # 이번에 밀어낸 적 수


func _ready() -> void:
	_player = get_parent() as Player
	_player.dodge.rolled_out.connect(_stop)


func is_rushing() -> bool:
	return _on


func dir() -> Vector2:
	return _dir


func start(to: Vector2, st: Dictionary) -> void:
	_dir = to.normalized()
	_stage = st
	_hit.clear()
	hits = 0
	_stuck_s = 0.0
	_last_at = _player.global_position
	_player.attack.reset_combo()
	_player.collision_mask &= ~4  # 달리는 동안은 적의 몸에 걸리지 않는다 (밀어내며 지나간다)
	_on = true
	_player.dodge.roll(_dir, float(st.get("reach_m", 4.0)) * NoiseBus.METER, float(st.get("seconds", 0.5)), 0.0)
	SfxCue.play(_player.get_parent() as Node2D, _player.global_position, "skill_shield_rush")
	queue_redraw()


func _stop() -> void:
	if not _on:
		return
	_on = false
	if not _player.is_elevated():
		_player.collision_mask |= 4
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _on:
		return
	if _player.health.is_down():
		_player.dodge.end_roll()
		return
	queue_redraw()
	if _push_all():
		_player.dodge.end_roll()
		return
	# 벽: 두 프레임 넘게 거의 못 나아갔다
	var went := (_player.global_position - _last_at).dot(_dir)
	_last_at = _player.global_position
	_stuck_s = _stuck_s + delta if went < _player.dodge.get_velocity().length() * delta * 0.3 else 0.0
	if _stuck_s > 0.05:
		HitFeel.shake_camera(get_tree(), HitFeel.grade("normal"))
		_player.make_noise("attack_block")
		_player.dodge.end_roll()


## 방패 앞에 닿은 적을 모두 친다. 밀리지 않는 큰 적에게 막혔으면 true
func _push_all() -> bool:
	var origin := _player.global_position + _player.aim_origin
	var ahead := float(_stage.get("front_m", 0.7)) * NoiseBus.METER
	var side := float(_stage.get("half_width_m", 0.7)) * NoiseBus.METER
	var blocked := false
	for hb: Hurtbox in get_tree().get_nodes_in_group("hurtbox"):
		if hb in _hit or _player.is_ancestor_of(hb):
			continue
		var body := hb.get_parent()
		if body is Brawler and ((body as Brawler).side == "villager" or (body as Brawler).yielded):
			continue
		if body is HitBody and (body as HitBody).is_dead():
			continue
		var to := hb.get_center() - origin
		var f := to.dot(_dir)
		var s := to.dot(_dir.orthogonal())
		if f < -hb.radius or f > ahead + hb.radius or absf(s) > side + hb.radius:
			continue
		_hit.append(hb)
		hits += 1
		# 길이 나게: 앞으로 밀되 치우친 쪽으로 조금 비껴서
		var part := clampf(absf(s) / side, float(_stage.get("spread_min", 0.6)), 1.0) * (1.0 if s >= 0.0 else -1.0)
		var out := _dir.rotated(deg_to_rad(float(_stage.get("spread_deg", 35))) * part)
		_strike(hb, out)
		if body is HitBody and (body as HitBody).rank in ["elite", "boss"]:
			blocked = true
	return blocked


func _strike(hb: Hurtbox, out: Vector2) -> void:
	var info := {
		"damage": _player.attack.skill_damage(float(_stage.get("dmg", 1.0))),
		"dir": out, "from": _player.global_position, "step": 4, "crit": false, "grade": "heavy",
		"push_m": float(_stage.get("push_m", 2.0)), "knockdown": false, "shove": true, "strong": true, "ignore_shield": false,
		"line": "shield", "hit_point": HitFeel.hit_point(hb.get_center(), hb.radius, _dir), "attacker": _player,
	}
	info.merge(_player.attack.holy_state())
	hb.take_hit(info)
	if hits == 1:  # 여럿이 한꺼번에 부딪혀도 소리와 흔들림은 한 번
		HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
		SfxCue.play(_player.get_parent() as Node2D, hb.get_center(), "skill_shield_rush_hit")
		_player.make_noise("attack_block")


## 임시 그림: 앞세운 방패와 뒤로 날리는 흙먼지
func _draw() -> void:
	if not _on:
		return
	var back := -_dir
	for i in 6:
		var k := fmod(_player.dodge.get_progress() * 3.0 + i / 6.0, 1.0)
		draw_circle(back * (10.0 + 44.0 * k) + _dir.orthogonal() * (i % 3 - 1) * 9.0 + Vector2(0, -4.0 - 8.0 * k), 4.0 + 5.0 * k, Color(0.72, 0.62, 0.46, 0.55 * (1.0 - k)))
	if GameState.hand_gear().get("id", "") in GameData.shields:
		var at := _player.aim_origin + _dir * 20.0
		draw_set_transform(at, _dir.angle(), Vector2(0.5, 1.0))
		draw_circle(Vector2.ZERO, 19, Color(0.15, 0.1, 0.06))
		draw_circle(Vector2.ZERO, 16.5, Color(0.58, 0.42, 0.26))
		draw_circle(Vector2.ZERO, 5, Color(0.75, 0.75, 0.78))
		draw_set_transform(Vector2.ZERO)
