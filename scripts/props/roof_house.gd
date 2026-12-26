@tool
class_name RoofHouse
extends StaticBody2D
## 지붕 위를 걸을 수 있는 집 (4장 오크링 빈집, 임시 색 네모). 위치(원점) = 앞벽 발밑 가운데.
## 아래 = 앞벽(wall_h), 그 위 = 평평한 지붕(roof_depth). 사다리(Ladder)로만 오르내린다.
## 높이는 진짜 3D가 아니다: 지붕에 오르면 테오의 부딪힘을 끄고, 지붕 네모 안에서만 걷게 자리를 묶는다.
## 망자는 지붕에 오르지 못하고(undead.json rules.cannot_climb), 지붕 위 테오를 때리지도 못한다.

@export var width: float = 200.0:
	set(v): width = v; queue_redraw()
@export var wall_h: float = 88.0:
	set(v): wall_h = v; queue_redraw()
@export var roof_depth: float = 72.0:
	set(v): roof_depth = v; queue_redraw()
@export var wall_color: Color = Color(0.5, 0.44, 0.38):
	set(v): wall_color = v; queue_redraw()
@export var roof_color: Color = Color(0.45, 0.28, 0.24):
	set(v): roof_color = v; queue_redraw()

var ladders: Array[Node2D] = []   # 기대 있는 사다리들 (Ladder가 적는다)
var _player: Player = null   # 지금 지붕 위에 있는 테오


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("roof_house")
	process_physics_priority = 10  # 테오가 움직인 뒤에 자리를 묶는다
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, roof_depth)
	cs.shape = shape
	cs.position = Vector2(0, -roof_depth / 2.0)
	add_child(cs)


## 지붕 위에서 발을 디딜 수 있는 네모 (맵 좌표)
func roof_rect() -> Rect2:
	return Rect2(global_position + Vector2(-width / 2.0 + 14, -wall_h - roof_depth + 8), Vector2(width - 28, roof_depth - 12))


func near_ladder(at: Vector2) -> bool:
	return ladders.any(func(l: Node2D) -> bool: return l.global_position.distance_to(at) < NoiseBus.METER)


func enter(player: Player) -> void:
	_player = player
	player.set_elevated(wall_h)


func leave() -> void:
	_player = null


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _player == null or _player.pose == "climb":
		return
	if _player.health and _player.health.is_down():
		return
	var r := roof_rect()
	_player.global_position = _player.global_position.clamp(r.position, r.end)


func _draw() -> void:
	var line := Color(0.16, 0.12, 0.09)
	var wall := Rect2(-width / 2, -wall_h, width, wall_h)
	draw_rect(wall, wall_color)
	draw_rect(wall, line, false, 1.0)
	draw_rect(Rect2(width / 2 - 60, -46, 28, 46), wall_color.darkened(0.5))
	var roof := Rect2(-width / 2 - 6, -wall_h - roof_depth, width + 12, roof_depth + 6)
	draw_rect(roof, roof_color)
	for i in range(1, int(roof_depth / 12.0)):
		var y := roof.position.y + i * 12.0
		draw_line(Vector2(roof.position.x, y), Vector2(roof.end.x, y), roof_color.darkened(0.2), 1.0)
	draw_rect(roof, line, false, 1.0)
