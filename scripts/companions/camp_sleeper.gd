class_name CampSleeper
extends Interactable
## 모닥불 둘레에서 자는 일행 (7장 불침번, player.json camp.night_watch.wake). 임시 색 네모.
##   - 다가가 G = 깨우기 (한 사람씩, getup_s 뒤에 일어남). 깨어난 동료는 바로 가까운 적에게 가서 싸운다
##   - 자는 사람 옆까지 적이 오면 hit_after_s 뒤에 먼저 얻어맞고 깬다 (HP를 잃은 채로)
##   - 둘레에 적이 calm_s 동안 없으면 제자리로 돌아가 다시 잔다. 동료는 죽지 않는다: HP 0이면 쓰러져 있다가 싸움이 끝나면 일어난다
## 보통 무기로 싸우므로 밤의 망자는 넘어뜨리기만 한다. 마무리는 테오의 성물. (정식 동료 AI가 생기면 바꿔 끼운다)

enum S { SLEEP, GETUP, FIGHT, DOWN }

@export var who_ko: String = "브람"
@export var body_color: Color = Color(0.5, 0.4, 0.35)
@export var max_hp: float = 60.0
@export var damage: float = 6.0
@export var attack_every_s: float = 1.2
@export var speed_mps: float = 3.0
## 잠자리에서 이 거리 안의 적과 싸운다 (미터). 불가를 서성이는 짐승까지 쫓아가지 않게, 짐승이 못 들어오는 거리(6m)와 같다
@export var fight_m: float = 6.0
## 적이 옆에 온 뒤 얻어맞기까지 (초)
@export var hit_after_s: float = 1.0
@export var calm_s: float = 6.0

var state: S = S.SLEEP
var hp: float = 60.0
var _home: Vector2
var _time: float = 0.0
var _near: float = 0.0
var _calm: float = 0.0
var _cool: float = 0.0
var _swing: float = 0.0
var _target: Undead = null


func _init() -> void:
	kind = "sleeper"
	label_key = "PROMPT_WAKE"
	prompt_offset = Vector2(0, -40)


func _ready() -> void:
	super._ready()
	OverHead.attach(self, _draw_over)
	add_to_group("camp_sleeper")
	hp = max_hp
	_home = global_position


func _wake_rule() -> Dictionary:
	return GameData.player.get("camp", {}).get("night_watch", {}).get("wake", {})


func get_range_px() -> float:
	return float(_wake_rule().get("range_m", 1.2)) * NoiseBus.METER


static func nearest_asleep(tree: SceneTree, at: Vector2) -> CampSleeper:
	var best: CampSleeper = null
	for n in tree.get_nodes_in_group("camp_sleeper"):
		var s := n as CampSleeper
		if s and s.state == S.SLEEP and (best == null or s.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = s
	return best


func _on_interact(_player: Player) -> void:
	if state == S.SLEEP:
		_go(S.GETUP)
		print("%s: 깨움" % who_ko)


func _go(s: S) -> void:
	state = s
	_time = 0.0
	_near = 0.0
	_calm = 0.0
	enabled = s == S.SLEEP
	queue_redraw()


## 가장 가까운 살아 있는 적 (잠자리에서 within_m 안)
func _enemy(within_m: float) -> Undead:
	var best: Undead = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u == null or u.is_dead() or u.hp <= 0.0:
			continue
		var d := u.global_position.distance_to(global_position)
		if u.global_position.distance_to(_home) <= within_m * NoiseBus.METER and d < best_d:
			best = u
			best_d = d
	return best


func _physics_process(delta: float) -> void:
	_time += delta
	_cool = maxf(0.0, _cool - delta)
	_swing = maxf(0.0, _swing - delta)
	match state:
		S.SLEEP:
			var u := _enemy(1.6)
			_near = _near + delta if u else 0.0
			if u and _near >= hit_after_s:
				# 늦었다: 자는 사람을 먼저 친다
				hp = maxf(0.0, hp - u.damage)
				HitFeel.spawn_impact(get_parent(), global_position + Vector2(0, -12), "normal", 1)
				print("%s: 자다가 맞음 (HP %.0f)" % [who_ko, hp])
				_go(S.DOWN if hp <= 0.0 else S.GETUP)
		S.GETUP:
			if _time >= float(_wake_rule().get("getup_s", 0.6)):
				_go(S.FIGHT)
		S.FIGHT:
			_fight(delta)
		S.DOWN:
			_calm = _calm + delta if _enemy(fight_m) == null else 0.0
			if _calm >= calm_s:
				hp = max_hp * 0.2
				_go(S.SLEEP)
	queue_redraw()


func _fight(delta: float) -> void:
	_target = _enemy(fight_m)
	if _target == null:
		_calm += delta
		if _calm >= calm_s:
			# 조용해졌다: 제자리로 가서 다시 잔다
			global_position = global_position.move_toward(_home, speed_mps * NoiseBus.METER * delta)
			if global_position.distance_to(_home) < 2.0:
				_go(S.SLEEP)
		return
	_calm = 0.0
	var to := _target.global_position - global_position
	if to.length() > 1.1 * NoiseBus.METER:
		global_position += to.normalized() * speed_mps * NoiseBus.METER * delta
	elif _cool <= 0.0:
		_cool = attack_every_s
		_swing = 0.15
		var hb := _target.get_node("Hurtbox") as Hurtbox
		hb.take_hit({"damage": damage, "dir": to.normalized(), "from": global_position, "step": 1, "crit": false,
			"grade": "normal", "push_m": 0.2, "knockdown": false, "hit_point": hb.get_center(), "attacker": self})


func _draw() -> void:
	var line := Color(0.15, 0.1, 0.08)
	var skin := Color(0.9, 0.76, 0.62)
	if state in [S.SLEEP, S.DOWN]:
		draw_rect(Rect2(-26, -14, 42, 14), body_color.darkened(0.4 if state == S.DOWN else 0.0))
		draw_rect(Rect2(-26, -14, 42, 14), line, false, 1.0)
		draw_circle(Vector2(22, -8), 8, skin)
		return
	var h := 50.0 if state == S.FIGHT else 28.0
	draw_rect(Rect2(-12, -h * 0.7, 24, h * 0.7), body_color)
	draw_rect(Rect2(-12, -h * 0.7, 24, h * 0.7), line, false, 1.0)
	draw_circle(Vector2(0, -h * 0.7 - 8), 10, skin)
	if name.ends_with("Bram"):
		TownPerson.draw_sleeves(self, h * 0.7)
	if _target and is_instance_valid(_target) and state == S.FIGHT:
		var d := (_target.global_position - global_position).normalized()
		draw_line(Vector2(0, -24), Vector2(0, -24) + d * (30.0 if _swing > 0.0 else 16.0), Color(0.75, 0.75, 0.8), 4.0)


## 머리 위: 잘 때 z, 깨어 있을 때 HP 막대 (맨 위 층)
func _draw_over(c: CanvasItem) -> void:
	if state == S.SLEEP:
		var k := fmod(_time * 0.6, 1.0)
		c.draw_string(ThemeDB.fallback_font, Vector2(26 + k * 6, -18 - k * 12), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 1.0 - k))
	if state in [S.SLEEP, S.DOWN]:
		return
	var h := 50.0 if state == S.FIGHT else 28.0
	c.draw_rect(Rect2(-16, -h - 18, 32, 4), Color(0.1, 0.1, 0.1, 0.8))
	c.draw_rect(Rect2(-16, -h - 18, 32 * hp / max_hp, 4), Color(0.4, 0.8, 0.4))
