@tool
class_name Thief
extends Brawler
## 나루 강도 (8장 창고, 임시 색 네모). 들키기 전에는 제 할 일을 하고(calm), 들키면 Brawler로 싸운다.
##   job: door 문을 도끼로 찍음 / lookout 둑길 쪽을 오가며 봄 / rest 갈대밭에서 쉼
##   사람 눈: 앞 부채꼴 안 sight_m까지, notice_s초 보이면 소리친다(alarmed) → 모두 덤빈다
##   소리: 듣고 그쪽을 돌아본다. 항아리 소리(go_look)면 그 자리로 가 본다. 뒤에서 기습하면 한 번에 쓰러진다

signal alarmed

@export_enum("door", "lookout", "rest") var job: String = "door"
## 사람 눈이 닿는 거리와 알아채는 시간 (시험값)
@export var sight_m: float = 7.0
@export var notice_s: float = 0.8

var calm: bool = true
## 물가에서 망자와 엉켰다: 망자가 남아 있는 동안, 테오가 때리지 않으면 망자만 상대한다
var tangled: bool = false
var beat: PackedVector2Array = PackedVector2Array()   # lookout이 오가는 자리
var _seen_s: float = 0.0
var _look_left: float = 0.0
var _goal_at: Vector2 = Vector2.INF
var _post: Vector2
var _beat_i: int = 0
var _beat_wait: float = 0.0
var _chop: float = 0.0


static func make_thief(at: Vector2, what: String) -> Thief:
	var n := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Node
	n.set_script(load("res://scripts/undead/thief.gd"))
	var t := n as Thief
	t.side = "raider"
	t.kind = "human_river_thief"
	t.body_color = Color(0.45, 0.36, 0.5)
	t.job = what
	t.position = at
	return t


func _ready() -> void:
	super._ready()
	ambush_kill = true
	_post = global_position
	_facing = Vector2.UP if job == "door" else (Vector2.LEFT if job == "rest" else Vector2.DOWN)
	WaterArea.let_block(self)


func _apply_time_rules(_night: bool = false) -> void:
	super._apply_time_rules(_night)
	sight_px = sight_m * NoiseBus.METER


func is_unaware() -> bool:
	return calm and state == State.STAND


func sees_player_now() -> bool:
	return calm and state == State.STAND and _can_see_player()


## 들켰다: 소리쳐 모두를 부른다 (Ferry가 나머지도 깨운다)
func alert_to(_at: Vector2) -> void:
	if calm and state == State.STAND:
		alarmed.emit()


func wake_up() -> void:
	calm = false
	_set_ai(AI.CHASE)


func _is_foe(n: Variant) -> bool:
	if tangled and is_instance_valid(n) and n is Player \
			and get_tree().get_nodes_in_group(BRAWLERS).any(func(b: Node): return (b as Brawler).side == "undead" and (b as Brawler).hp > 0.0):
		return false
	return super._is_foe(n)


func _on_noise(at: Vector2, radius_px: float) -> void:
	if not calm or state != State.STAND or _goal_at != Vector2.INF:
		return
	if ambush_kill and _ambush_left <= 0.0 and global_position.distance_to(at) <= 3.0 * NoiseBus.METER:
		_ambush_facing = _facing
		_ambush_left = 0.5
	if global_position.distance_to(at) <= radius_px:
		_facing = (at - global_position).normalized()
		_look_left = 2.0


## 큰 소리가 난 자리로 가 본다 (항아리)
func go_look(at: Vector2) -> void:
	_goal_at = at


func _on_hit_taken(info: Dictionary) -> void:
	var was := calm and state == State.STAND
	super._on_hit_taken(info)
	if info.get("attacker") is Player:
		tangled = false
	if was and hp > 0.0:
		alarmed.emit()


func _act(delta: float) -> void:
	if not calm:
		super._act(delta)
		return
	_find_player()
	_ambush_left -= delta
	velocity = Vector2.ZERO
	_chop += delta
	queue_redraw()
	_seen_s = _seen_s + delta if _can_see_player() else maxf(0.0, _seen_s - delta * 0.5)
	if _seen_s >= notice_s:
		alarmed.emit()
		return
	if _goal_at != Vector2.INF:
		if global_position.distance_to(_goal_at) > 40.0:
			_go(_goal_at, delta)
		return
	_look_left -= delta
	if _look_left > 0.0:
		return
	if job == "lookout" and beat.size() > 1:
		_beat_wait -= delta
		if _beat_wait > 0.0:
			_facing = Vector2.DOWN  # 끝에 서면 둑길 쪽을 본다
			return
		if global_position.distance_to(beat[_beat_i]) < 8.0:
			_beat_i = (_beat_i + 1) % beat.size()
			_beat_wait = 2.5
			return
		_go(beat[_beat_i], delta)
		velocity *= 0.6
	elif global_position.distance_to(_post) > 20.0:
		_go(_post, delta)
	else:
		_facing = Vector2.UP if job == "door" else Vector2.LEFT


func _draw_shape(white: float, dark: float) -> void:
	if calm and state == State.STAND and job == "rest" and _goal_at == Vector2.INF:
		draw_rect(Rect2(-14, -26, 28, 26), body_color)
		draw_circle(Vector2(0, -33), 10, Color(0.87, 0.72, 0.6))
		return
	super._draw_shape(white, dark)
	if calm and state == State.STAND and job == "door" and _goal_at == Vector2.INF:
		var up := sin(_chop * 4.0) * 14.0
		draw_line(Vector2(12, -40), Vector2(20, -62 - up), Color(0.45, 0.32, 0.2), 4.0)
		draw_rect(Rect2(14, -72 - up, 14, 8), Color(0.7, 0.72, 0.75))
	if _seen_s > 0.05 and calm:
		draw_rect(Rect2(-14, hp_bar_y - 10, 28, 5), Color(0, 0, 0, 0.6))  # 들키기까지
		draw_rect(Rect2(-14, hp_bar_y - 10, 28 * clampf(_seen_s / notice_s, 0, 1), 5), Color(1.0, 0.7, 0.25))
