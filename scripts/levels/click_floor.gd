@tool
class_name ClickFloor
extends Polygon2D
## 클릭 이동 바닥: 이 다각형 안의 땅만 클릭해서 걸어갈 수 있다 (장면마다 칠해 둔다, 게임 중에는 안 보임).
## 에디터에서 칠하는 법: 이 노드를 고르고 화면 위 도구 줄의 점 편집으로 꼭짓점을 옮기거나 더한다.
##   - 초록(blocked 끔) = 걸어갈 수 있는 땅·길
##   - 빨강(blocked 켬) = 그 안에서 빼는 곳 (지붕, 담 위, 물, 건물 안 특별한 곳). 초록과 겹치면 빨강이 이긴다

@export var blocked: bool = false:
	set(v):
		blocked = v
		color = Color(0.95, 0.25, 0.2, 0.3) if v else Color(0.3, 0.9, 0.4, 0.15)


func _ready() -> void:
	blocked = blocked
	if not Engine.is_editor_hint():
		add_to_group("click_floor")
		visible = false


func has_floor_point(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(to_local(at), polygon)


## 이 자리(맵 좌표)가 클릭해서 갈 수 있는 바닥인가. 바닥을 하나도 칠하지 않은 장면에서는 늘 false
static func is_floor(tree: SceneTree, at: Vector2) -> bool:
	var ok := false
	for f: ClickFloor in tree.get_nodes_in_group("click_floor"):
		if f.has_floor_point(at):
			if f.blocked:
				return false
			ok = true
	return ok
