class_name BaliHelper
extends Node2D
## 싸움을 돕는 발리 (4장 새벽 난전, 임시 색 네모). 평소에는 테오 곁에서 조용히 따라다닌다.
## 테오가 밀릴 때(HP가 낮거나 방금 맞았을 때) 크게 짖고, 상대(target)의 뒤로 돌아가 뒷다리를 물고 바로 빠진다.
## 물린 상대는 잠시 휘청이며 테오에게 등을 보인다. 발리는 맞지 않는다 (동료는 죽지 않는다).

enum Mode { FOLLOW, RUSH, AWAY }

var target: Brawler = null
var rule: Dictionary = {}       # quests.json M04 dawn.bali
var _mode: Mode = Mode.FOLLOW
var _cool: float = 3.0
var _last_hp: float = 0.0
var _hurt_left: float = 0.0
var _away: Vector2
var _face: float = 1.0
var bites: int = 0
var _fetch := BaliFetch.new()   # 둘레 4m의 동전 줍기 (싸우는 동안은 쉰다)


func _ready() -> void:
	_fetch.busy = func() -> bool: return _mode != Mode.FOLLOW
	add_child(_fetch)


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	_cool -= delta
	_hurt_left -= delta
	if GameState.energy < _last_hp - 1.0:
		_hurt_left = 1.5  # 방금 맞았다
	_last_hp = GameState.energy
	var can := is_instance_valid(target) and target.hp > 0.0 and not target.hold and not p.health.is_down()
	match _mode:
		Mode.FOLLOW:
			_run(p.global_position + Vector2(-34, 14), 3.6, delta, 26.0)
			var low := GameState.energy < GameState.energy_max * float(rule.get("help_below_hp", 0.6))
			if can and _cool <= 0.0 and (low or _hurt_left > 0.0) and global_position.distance_to(target.global_position) < 12.0 * NoiseBus.METER:
				_mode = Mode.RUSH
				SpeechBubble.say(self, "ch4_bali_bark")
		Mode.RUSH:
			if not can:
				_mode = Mode.FOLLOW
				return
			var back := (target.global_position - p.global_position).normalized()
			if _run(target.global_position + back * 22.0, float(rule.get("rush_mps", 6.5)), delta, 10.0):
				bites += 1
				target._facing = back  # 돌아본다: 테오에게 등을 보인다
				target.stagger(float(rule.get("stagger_s", 1.6)))
				target._facing = back
				HitFeel.spawn_alert(target.get_parent(), target.global_position + Vector2(0, target.hp_bar_y))
				_away = target.global_position + back.rotated(0.6) * 5.0 * NoiseBus.METER
				_mode = Mode.AWAY
				_hurt_left = 0.0
				_cool = float(rule.get("cooldown_s", 12.0))
				print("발리가 두목의 뒷다리를 물었다")
		Mode.AWAY:
			if _run(_away, float(rule.get("rush_mps", 6.5)), delta, 12.0):
				_mode = Mode.FOLLOW


## 그 자리로 달린다. 닿았으면 true
func _run(to: Vector2, mps: float, delta: float, near: float) -> bool:
	var d := to - global_position
	if d.length() <= near:
		return true
	if absf(d.x) > 2.0:
		_face = signf(d.x)
	global_position += d.normalized() * minf(d.length(), mps * NoiseBus.METER * delta)
	queue_redraw()
	return false


func _draw() -> void:
	var fur := Color(0.86, 0.78, 0.62)
	var line := Color(0.2, 0.14, 0.09)
	draw_set_transform(_fetch.lift())  # 동전을 받으면 깡충
	draw_rect(Rect2(-14, -20, 28, 12), fur)
	draw_rect(Rect2(-14, -20, 28, 12), line, false, 1.0)
	for x: float in [-11.0, 7.0]:
		draw_rect(Rect2(x, -8, 4, 8), fur.darkened(0.2))
	draw_circle(Vector2(_face * 16, -24), 7, fur)
	draw_line(Vector2(-_face * 14, -18), Vector2(-_face * 21, -26), fur, 3.0)
