class_name PlayerLeap
extends Node2D
## 기술 "플라잉 메테오": 앞의 적에게 달려가 뛰어올라 내려찍는다. 테오(Player)의 자식 노드 "Leap".
## 규칙 (data/player.json sk_leap_strike.stages, 방패는 shield_variant.stages):
##   달리기(적과 leap_m가 될 때까지, 최대 reach_m) → 도약(jump_s, 높이 jump_px) → 착지 타격(PlayerAttack.start_skill_strike)
##   달려가고 뛰는 동안 막기·구르기·공격은 안 된다. 무적이 아니다. 몸을 옮기는 일은 PlayerDodge.roll이 한다.

enum Step { NONE, RUN, JUMP }

var _player: Player
var _now: Step = Step.NONE
var _dir: Vector2 = Vector2.RIGHT
var _stage: Dictionary = {}
var _target: Hurtbox


func _ready() -> void:
	_player = get_parent() as Player
	_player.dodge.rolled_out.connect(_next)


func is_on() -> bool:
	return _now != Step.NONE


## 앞쪽 부채꼴(cone_deg) 안, search_m까지에서 가장 가까운 적
func _find_target(dir: Vector2) -> Hurtbox:
	var best: Hurtbox = null
	var near := float(_stage.get("search_m", 6.0)) * NoiseBus.METER
	for hb: Hurtbox in get_tree().get_nodes_in_group("hurtbox"):
		var body := hb.get_parent()
		if _player.is_ancestor_of(hb) or (body is HitBody and (body as HitBody).is_dead()):
			continue
		if body is Brawler and ((body as Brawler).side == "villager" or (body as Brawler).yielded):
			continue
		var to := hb.get_center() - _player.global_position - _player.aim_origin
		if to.length() < near and absf(dir.angle_to(to)) <= deg_to_rad(float(_stage.get("cone_deg", 60))) / 2.0:
			near = to.length()
			best = hb
	return best


func start(dir: Vector2, st: Dictionary) -> void:
	_stage = st
	_target = _find_target(dir)
	_dir = dir.normalized()
	_player.attack.reset_combo()
	var leap := float(st.get("leap_m", 1.5)) * NoiseBus.METER
	var gap := 0.0
	if _target:
		var to := (_target.get_parent() as Node2D).global_position - _player.global_position
		_dir = to.normalized()
		gap = minf(to.length() - leap - 20.0, float(st.get("reach_m", 4.0)) * NoiseBus.METER)
	if gap > 8.0:
		_now = Step.RUN
		_player.dodge.roll(_dir, gap, gap / (float(st.get("run_mps", 9.0)) * NoiseBus.METER), 0.0)
	else:
		_jump()


func _jump() -> void:
	_now = Step.JUMP
	var px := float(_stage.get("leap_m", 1.5)) * NoiseBus.METER
	if is_instance_valid(_target):
		var to := (_target.get_parent() as Node2D).global_position - _player.global_position
		_dir = to.normalized()
		px = clampf(to.length() - 26.0, 4.0, px)  # 적 바로 앞에 내린다
	_player.self_modulate.a = 0.0  # 뜬 몸은 여기서 그린다
	_player.dodge.roll(_dir, px, float(_stage.get("jump_s", 0.35)), 0.0)


func _next() -> void:
	if _now == Step.NONE:
		return
	if _player.health.is_down():
		_end()
		return
	if _now == Step.RUN:
		_jump()
		return
	_end()
	_player.attack.start_skill_strike(_dir, float(_stage.get("dmg", 2.2)), float(_stage.get("ring_m", 1.2)), float(_stage.get("ring_mult", 1.0)))


func _end() -> void:
	_now = Step.NONE
	_player.self_modulate.a = 1.0
	queue_redraw()


func _process(_delta: float) -> void:
	if _now == Step.NONE:
		return
	if _player.health.is_down():
		_end()
	queue_redraw()


## 임시 그림: 뛰어오른 몸 + 땅에 남은 그림자
func _draw() -> void:
	if _now != Step.JUMP:
		return
	var up := sin(_player.dodge.get_progress() * PI) * float(_stage.get("jump_px", 12)) * 3.0
	var w := _player.body_size.x
	var h := _player.body_size.y
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
	draw_circle(Vector2.ZERO, w * 0.4, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2(0, -up))
	draw_rect(Rect2(-w / 2, -h * 0.66, w, h * 0.66), _player.body_color)
	draw_circle(Vector2(0, -h * 0.78), w * 0.45, Color(0.93, 0.8, 0.66))
	draw_line(Vector2(0, -h * 0.7), Vector2(0, -h * 0.7) + Vector2(_dir.x * 14.0, -30), Color(0.85, 0.85, 0.9), 4.0)
