@tool
class_name ShelterCross
extends Node2D
## 십자가 쉼터의 "망자가 못 들어오는 동그라미". 십자가 탑·교회·십자가 동굴 자리에 하나 둔다.
## 규칙 (CLAUDE.md 9절 "십자가 쉼터", docs/game_data.md 3절, data/undead.json rules.cross_radius_m):
##   - 망자는 십자가 반경 6m 안으로 들어오지 못한다. 쫓아오다가도 경계에서 멈춰 서성인다
##   - 테오가 반경 안에 있으면 망자는 때리지 못한다 (쉼터는 안전한 곳)
##   - 사람(산적·약탈자)은 망자가 아니라 이 규칙을 받지 않는다 (undead.json rules.human.enters_shelter false — 사람 적을 만들 때)
## 이 노드의 위치 = 동그라미 가운데 (십자가 발밑). 그룹 "shelter_cross"로 망자가 찾는다.

const GROUP := "shelter_cross"
## 1미터 = 32픽셀 (NoiseBus.METER와 같다. 맵 생성기에서도 읽히도록 여기 따로 적음)
const METER := 32.0

## 반경 (미터). 비워 두면(0) undead.json의 cross_radius_m을 쓴다
@export var radius_m: float = 0.0:
	set(v): radius_m = v; queue_redraw()
## 땅에 옅은 동그라미를 그려 보여 줄까 (시제품 확인용. 그림이 생기면 끈다)
@export var show_ring: bool = true:
	set(v): show_ring = v; queue_redraw()
## 망자가 경계를 따라 돌다가, 가려던 쪽과 이만큼(도) 안으로 맞으면 멈춰 선다
@export var pace_stop_deg: float = 8.0


func _ready() -> void:
	add_to_group(GROUP)
	# 맵에서 바닥 층 다음, World(캐릭터) 앞에 두면 땅 위·캐릭터 아래에 그려진다
	queue_redraw()


func get_radius_px() -> float:
	var m := radius_m
	if m <= 0.0:
		m = 6.0
		var gd := get_node_or_null("/root/GameData")  # 편집기·맵 생성기에서는 없을 수 있다
		if gd:
			m = float(gd.undead_all.get("rules", {}).get("cross_radius_m", 6.0))
	return m * METER


func contains(point: Vector2) -> bool:
	return point.distance_to(global_position) < get_radius_px()


## point가 어느 쉼터 안에 있으면 그 쉼터, 아니면 null
static func find_at(tree: SceneTree, point: Vector2) -> ShelterCross:
	for s: ShelterCross in tree.get_nodes_in_group(GROUP):
		if s.contains(point):
			return s
	return null


## 망자의 속도를 고친다. goal = 가려던 곳.
##   - 이미 안에 있으면 바깥으로 밀어낸다
##   - 다음 걸음이 동그라미 안이면: 가려던 곳이 경계 너머 반대쪽이면 경계를 따라 그쪽으로 돌아가고,
##     바로 앞이면 경계에 멈춰 선다 (서성임)
static func keep_out(tree: SceneTree, pos: Vector2, vel: Vector2, delta: float, goal: Vector2) -> Vector2:
	for s: ShelterCross in tree.get_nodes_in_group(GROUP):
		var c := s.global_position
		var r := s.get_radius_px()
		var away := pos - c
		var dist := away.length()
		var n := away / dist if dist > 0.01 else Vector2.RIGHT
		if dist < r:
			return n * maxf(vel.length(), 40.0)  # 안에 있다: 바깥으로
		if (pos + vel * delta).distance_to(c) >= r or vel.dot(n) >= 0.0:
			continue  # 안으로 들어가지 않는 걸음
		# 가려던 곳이 십자가에서 보아 어느 쪽인가 → 그쪽으로 경계를 따라 돈다
		var turn := n.angle_to(goal - c)
		if absf(turn) < deg_to_rad(s.pace_stop_deg):
			return Vector2.ZERO  # 가장 가까운 자리에 닿았다: 경계에 서서 기다린다
		var tangent := n.rotated(PI / 2.0) if turn > 0.0 else n.rotated(-PI / 2.0)  # 각도가 커지는 쪽 = +90°
		return tangent * vel.length()
	return vel


func _draw() -> void:
	if not show_ring:
		return
	var r := get_radius_px()
	# 원근감: 위에서 비스듬히 보니 세로를 조금 눌러 그리지 않고, 판정과 같은 동그라미 그대로 그린다
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 96, Color(1.0, 0.9, 0.55, 0.35), 2.0)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.9, 0.55, 0.05))
