@tool
class_name SiegeUndead
extends Brawler
## 수성전의 망자 (6장 밤, quests.json siege_buddlemok.siege.barricade). 무리 싸움(Brawler)의 망자 편.
##   - 울타리 틈으로 곧장 온다. 바리케이드 3m 안에 오면 무조건 달라붙어 뚫림 막대를 채운다
##   - 틈이 비어 있으면 마당으로 들어가 가까운 사람을 친다. 오는 길에 테오가 아주 가까우면(near_m) 테오를 친다
## 자경단원이 넘어뜨리면 4초 뒤 일어나고, 테오가 성물로 치면 끝난다 (밤 규칙은 Undead 그대로).

## 노리는 틈의 가운데 (맵 좌표)
var gap: Vector2
## 오는 길에 이보다 가까운 테오는 친다 (미터, 시험값)
@export var near_m: float = 1.6

var _biting: PushProp = null


static func make(of_kind: String, at: Vector2, to_gap: Vector2) -> SiegeUndead:
	var n := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Node
	n.set_script(load("res://scripts/undead/siege_undead.gd"))
	var u := n as SiegeUndead
	u.side = "undead"
	u.kind = of_kind
	u.body_color = Color(0.38, 0.46, 0.36)
	u.position = at
	u.gap = to_gap
	return u


## 틈을 막은 물건 가운데 가장 가까운 것 (3m 안)
func _barricade() -> PushProp:
	var reach := float(Buddlemok.rules().get("siege", {}).get("barricade", {}).get("attach_radius_m", 3)) * NoiseBus.METER
	var best: PushProp = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("push_prop"):
		var p := n as PushProp
		if not SiegeNight.in_gap(p, gap):
			continue
		var d := edge_distance(p)
		if d <= reach and d < best_d:
			best = p
			best_d = d
	return best


func edge_distance(p: PushProp) -> float:
	var a := p.area()
	return global_position.distance_to(global_position.clamp(a.position, a.end))


func is_biting() -> bool:
	return _biting != null and is_instance_valid(_biting) and state == State.STAND


func _act(delta: float) -> void:
	_biting = null
	var b := _barricade() if global_position.y > gap.y - 8.0 else null
	if b and ai not in [AI.WINDUP, AI.SWING, AI.RECOVER]:
		_find_player()
		if edge_distance(b) > 22.0:
			_go(b.global_position, delta)
		else:
			_biting = b
			velocity = Vector2.ZERO
			_facing = (b.global_position - global_position).normalized()
			b.gnaw(delta * float(Buddlemok.rules().get("siege", {}).get("barricade", {}).get("fill_per_undead_s", 1.0)))
		return
	if global_position.y > gap.y - 8.0 and ai == AI.CHASE or ai in [AI.WANDER, AI.SEARCH]:
		_find_player()
		if not (_is_foe(_player) and _player.global_position.distance_to(global_position) < near_m * NoiseBus.METER) or _too_high():
			_go(gap + Vector2(0, -40), delta)
			return
	super._act(delta)


func _draw_shape(white: float, dark: float) -> void:
	super._draw_shape(white, dark)
	if is_biting():  # 물어뜯는 팔
		var k := sin(Time.get_ticks_msec() / 90.0) * 6.0
		draw_line(Vector2(0, -30), Vector2(0, -30) + _facing * (18.0 + k), Color(0.3, 0.38, 0.28), 5.0)


## 울타리를 물어뜯는 동안도 싸움이다 (전투 음악)
func is_in_fight() -> bool:
	return not hold
