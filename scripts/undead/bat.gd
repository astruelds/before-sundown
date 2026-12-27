@tool
class_name Bat
extends Undead
## 변이 박쥐 (5장 동굴, 임시 그림). 수치는 undead.json beast_bat, 움직임 값은 그 안의 swarm.
## docs/characters.md: "천장에 모였다가 빛·소리에 떼로 흩어진다".
##   ROOST 천장에 매달려 잠 (너무 높아 때릴 수 없다)
##     ──빛이 닿음 또는 소리가 들림──▶ 같은 무리(flock)가 모두 깨어 SCATTER(사방으로 흩어짐)
##   CIRCLE 테오 둘레를 맴돎 ──차례가 되면──▶ AIM(노란 몸, 제자리 파닥임 = 신호) ──▶ DIVE(곧장 내리꽂기, 막기·패링 됨) ──▶ CIRCLE
##   테오를 오래 못 보면 HOME: 제 천장으로 돌아가 다시 잔다
## 날아다녀서 낮은 물건·다른 적에는 안 부딪히고 벽에만 막힌다. 짐승이라 밤에도 다시 일어나지 않는다.

enum F { ROOST, SCATTER, CIRCLE, AIM, DIVE, HOME }

## 무리 이름: 하나가 깨면 같은 이름이 모두 깬다
@export var flock: String = "a"

var fly: F = F.ROOST
var _f_time: float = 0.0       # 지금 상태의 남은 시간
var _lost: float = 0.0         # 테오를 못 본 시간
var _dir: Vector2 = Vector2.RIGHT
var _spin: float = 1.0         # 맴도는 방향 (1 / -1)
var _bit: bool = false
var _check: float = 0.0


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	collision_mask = 1  # 벽(1번 층)만
	_spin = 1.0 if randf() < 0.5 else -1.0
	_check = randf() * 0.2
	add_to_group("flock_" + flock)
	_set_roost(true)


func _v(key: String, fallback: float) -> float:
	return float(_data.get("swarm", {}).get(key, fallback))


## 천장에 있는 동안은 공격이 닿지 않고 대상으로도 못 고른다
func _set_roost(on: bool) -> void:
	var hb := get_node("Hurtbox") as Hurtbox
	if on:
		fly = F.ROOST
		velocity = Vector2.ZERO
		_set_ai(AI.WANDER)
		hb.remove_from_group("hurtbox")
		remove_from_group("targetable")
	else:
		hb.add_to_group("hurtbox")
		add_to_group("targetable")


func _enter(f: F, seconds: float = 0.0) -> void:
	fly = f
	_f_time = seconds
	queue_redraw()


# ---------------------------------------------------------------- 깨기: 소리와 빛

func _on_noise(at: Vector2, radius_px: float) -> void:
	if fly not in [F.ROOST, F.HOME] or state != State.STAND:
		return
	var d := global_position.distance_to(at)
	var reach := radius_px * _v("hearing_mult", 1.0)
	if d <= reach * (0.7 if _blocked(at) else 1.0):
		get_tree().call_group("flock_" + flock, "wake", at)


## 켜진 빛이 여기까지 닿나 (벽에 막히면 안 닿는다). 천장 틈의 햇빛(Skylight)은 늘 있던 빛이라 괜찮다
func _lit_by() -> Node2D:
	for n in get_tree().get_nodes_in_group("light_lure"):
		var l := n as Node2D
		if l == null or l is Skylight or not l.call("is_lit"):
			continue
		var at: Vector2 = l.call("lure_point")
		var hit := false
		if l is PlayerLight and (l as PlayerLight).is_cone():
			hit = (l as PlayerLight).in_beam(global_position, (l as PlayerLight).cone_length_m() * NoiseBus.METER)
		elif l.has_method("vision_radius_px"):
			hit = global_position.distance_to(at) <= float(l.call("vision_radius_px"))
		if hit and _clear_line(at):
			return l
	return null


## 깼다: at(소리·빛) 반대쪽으로 흩어진 뒤 테오를 찾는다
func wake(at: Vector2) -> void:
	if state != State.STAND or fly not in [F.ROOST, F.HOME]:
		return
	if fly == F.ROOST:
		_set_roost(false)
	_lost = 0.0
	_last_seen = at
	_dir = (global_position - at).normalized().rotated(randf_range(-1.2, 1.2))
	if _dir == Vector2.ZERO:
		_dir = Vector2.from_angle(randf() * TAU)
	_set_ai(AI.CHASE)
	_enter(F.SCATTER, _v("scatter_s", 0.8) * randf_range(0.8, 1.2))


func take_stone_hit(dmg: float, at: Vector2) -> void:
	if fly != F.ROOST:
		super.take_stone_hit(dmg, at)
	get_tree().call_group("flock_" + flock, "wake", at)


# 망자의 "그 자리로 가서 수색"은 쓰지 않는다
func hear(at: Vector2, _look_s: float) -> void:
	wake(at)

func alert_to(at: Vector2) -> void:
	wake(at)

func search_spot(_at: Vector2) -> void:
	pass


# ---------------------------------------------------------------- 날기

func _act(delta: float) -> void:
	_find_player()
	_f_time -= delta
	if fly in [F.ROOST, F.HOME]:
		_check -= delta
		if _check <= 0.0:
			_check = 0.2
			var l := _lit_by()
			if l:
				get_tree().call_group("flock_" + flock, "wake", l.call("lure_point"))
	match fly:
		F.SCATTER:
			_glide(_dir * speed * 1.4)
			if _f_time <= 0.0:
				_circle()
		F.CIRCLE:
			_do_circle(delta)
		F.AIM:
			velocity = Vector2.ZERO
			if _f_time <= 0.0:
				if _prey():
					_dir = (_player_hurtbox.get_center() - _center()).normalized()
				_bit = false
				_enter(F.DIVE, _v("dive_m", 4.0) / maxf(0.1, _v("dive_mps", 7.0)))
				_set_ai(AI.SWING)
		F.DIVE:
			_glide(_dir * _v("dive_mps", 7.0) * NoiseBus.METER)
			_bite()
			if _f_time <= 0.0 or get_slide_collision_count() > 0:
				_circle()
		F.HOME:
			var to := _home - global_position
			_glide(to.normalized() * speed)
			if to.length() < 8.0:
				global_position = _home
				_set_roost(true)
			elif _f_time <= 0.0:
				_home = global_position  # 벽에 걸려 못 돌아가면 여기 천장에 매달린다
				_set_roost(true)


func _glide(v: Vector2) -> void:
	velocity = v
	if v.length() > 1.0:
		_facing = v.normalized()
	move_and_slide()


func _circle() -> void:
	_set_ai(AI.CHASE)
	_enter(F.CIRCLE, randf_range(_v("dive_gap_min_s", 1.2), _v("dive_gap_max_s", 2.6)))


## 쫓을 수 있는 테오인가 (쓰러짐·숨음·쉼터 안이면 아님)
func _prey() -> bool:
	if not is_instance_valid(_player_hurtbox):
		return false
	var p := _player as Player
	if p == null or p.is_hidden() or (p.health and p.health.is_down()):
		return false
	return ShelterCross.find_at(get_tree(), p.global_position) == null \
		and global_position.distance_to(p.global_position) <= _v("lose_m", 9.0) * NoiseBus.METER and _clear_line(p.global_position)


func _do_circle(delta: float) -> void:
	if not _prey():
		_lost += delta
		var to := _last_seen - global_position
		if to.length() > NoiseBus.METER and get_slide_collision_count() == 0:
			_glide(to.normalized() * speed)  # 소리·빛이 난 곳, 마지막으로 본 곳으로
		else:
			_glide(_facing.rotated(_spin * 1.5 * delta) * speed * 0.7)  # 두리번거리며 떠돈다
		if _lost >= _v("lose_s", 4.0):
			_set_ai(AI.WANDER)
			_enter(F.HOME, 12.0)
		return
	_lost = 0.0
	_last_seen = _player.global_position
	var off := global_position - _player.global_position
	var ring := _v("circle_m", 2.5) * NoiseBus.METER
	# 둘레를 돌면서(옆) 거리도 맞춘다(안팎)
	var v := off.normalized().orthogonal() * _spin + off.normalized() * clampf((ring - off.length()) / 24.0, -1.5, 1.5)
	_glide(v.normalized() * speed)
	if get_slide_collision_count() > 0:
		_spin = -_spin
	if _f_time <= 0.0 and off.length() < ring + 40.0:
		if _divers() >= int(_v("max_divers", 2)):
			_f_time = 0.3  # 한꺼번에 다 덤비지 않는다
			return
		_set_ai(AI.WINDUP)
		_enter(F.AIM, _v("aim_s", 0.45))


func _divers() -> int:
	var n := 0
	for b: Bat in get_tree().get_nodes_in_group("flock_" + flock):
		if b.state == State.STAND and b.fly in [F.AIM, F.DIVE]:
			n += 1
	return n


## 내리꽂는 동안 한 번만 문다
func _bite() -> void:
	if _bit or not is_instance_valid(_player_hurtbox) or _too_high():
		return
	if ShelterCross.find_at(get_tree(), _player.global_position) != null:
		return
	var hb := get_node("Hurtbox") as Hurtbox
	if hb.get_center().distance_to(_player_hurtbox.get_center()) > hb.radius + _player_hurtbox.radius:
		return
	_bit = true
	_player_hurtbox.take_hit({"damage": damage, "dir": _dir, "from": _center(), "step": 1, "crit": false,
		"grade": "normal", "push_m": 0.0, "knockdown": false, "attacker": self,
		"hit_point": HitFeel.hit_point(_player_hurtbox.get_center(), _player_hurtbox.radius, _dir)})


func _on_hit(_info: Dictionary) -> void:
	_lost = 0.0
	velocity = Vector2.ZERO
	if hp > 0.0:
		_circle()


func _on_staggered() -> void:
	velocity = Vector2.ZERO
	_circle()


# ---------------------------------------------------------------- 보이기

func is_roosting() -> bool:
	return fly == F.ROOST


func awareness() -> String:
	return "alerted" if state == State.STAND and fly not in [F.ROOST, F.HOME] else ""


func eye_offsets() -> Array[Vector2]:
	return []


func _draw_shape(white: float, dark: float) -> void:
	var col := body_color
	if fly == F.AIM:
		col = col.lerp(Color(0.95, 0.85, 0.3), 0.6)
	elif fly == F.DIVE:
		col = col.lerp(Color(0.9, 0.2, 0.15), 0.6)
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var line := Color(0.1, 0.07, 0.1)
	if state == State.STAND:
		draw_circle(Vector2(0, -2), 7.0, Color(0, 0, 0, 0.25))  # 바닥 그림자
	var t := Time.get_ticks_msec() / 1000.0 + float(get_instance_id() % 97)
	if fly == F.ROOST:
		# 거꾸로 매달려 날개를 접은 모습
		var y := -66.0
		draw_line(Vector2(0, y - 6), Vector2(0, y), line, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-7, y), Vector2(7, y), Vector2(5, y + 16), Vector2(0, y + 21), Vector2(-5, y + 16)]), col.darkened(0.15))
		draw_line(Vector2(0, y + 2), Vector2(0, y + 18), line, 1.0)
		return
	var c := Vector2(0, -30 + sin(t * 9.0) * 3.0) if state == State.STAND else Vector2(0, -8)
	var flap := sin(t * (34.0 if fly == F.AIM else 22.0)) * 9.0 if state == State.STAND else 5.0
	for s: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([c + Vector2(s * 4, -3), c + Vector2(s * 14, -8 - flap), c + Vector2(s * 24, 1 - flap * 0.4), c + Vector2(s * 14, 2), c + Vector2(s * 4, 5)])
		draw_colored_polygon(wing, col.darkened(0.2))
		wing.append(wing[0])
		draw_polyline(wing, line, 1.0)
	draw_circle(c, 7.0, line)
	draw_circle(c, 6.0, col)
	for s: float in [-1.0, 1.0]:
		draw_line(c + Vector2(s * 3, -5), c + Vector2(s * 5, -11), col, 3.0)  # 귀
		draw_rect(Rect2(c + Vector2(s * 3 - 1, -2), Vector2(2, 2)), Color(1.0, 0.2, 0.15))
