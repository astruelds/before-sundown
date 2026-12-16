class_name VisionCones
extends CanvasLayer
## 망자 시야 부채꼴 (숨기 3단계, player.json hiding.detection.show_cone_ko).
## 테오가 숨어 있는 동안(Ctrl) 가까운 망자의 앞쪽 부채꼴(120°, 낮 6m·밤 4m)을 바닥에 옅게 그린다.
## 테오가 부채꼴 안에 있고 실제로 보이면(가림이 없으면) 붉게. 설정 "망자 시야 표시"(Settings.show_vision_cone)로 끈다.
## 화면 층 6 (밤 시야 셰이더 5 위)에 그린다: 셰이더 아래면 밤의 흑백 시야에서 색이 빠져 안 보이기 때문.
## 그리는 Node2D에 카메라 변환(get_canvas_transform)을 그대로 씌워 세상 좌표로 그린다.

## 이 거리(미터) 안의 망자만 그린다 (보는 거리 + 이만큼)
@export var near_extra_m: float = 3.0
## 평소 색 / 들켰을 때 색 (반투명)
@export var calm_color: Color = Color(1.0, 0.95, 0.6, 0.14)
@export var seen_color: Color = Color(1.0, 0.15, 0.1, 0.30)
## 부채꼴 둥근 끝을 나누는 조각 수
@export var segments: int = 24

var player: Player
var _drawer: Node2D


func _ready() -> void:
	layer = 6
	_drawer = Node2D.new()
	_drawer.name = "Drawer"
	_drawer.draw.connect(_on_draw)
	add_child(_drawer)


func _process(_delta: float) -> void:
	_drawer.transform = get_viewport().get_canvas_transform()  # 카메라를 따라 세상 좌표 그대로
	_drawer.queue_redraw()


func _on_draw() -> void:
	if player == null or not is_instance_valid(player) or not Settings.show_vision_cone:
		return
	if not player.is_hidden():
		return
	var det: Dictionary = GameData.player.get("hiding", {}).get("detection", {})
	var half_normal := deg_to_rad(float(det.get("vision_cone_deg", 120))) / 2.0
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u == null or u.state != HitBody.State.STAND:
			continue
		var r := u.sight_px
		var half := half_normal
		if u.is_cautious():  # 경계 중: 120°·+1m (hiding.caution)
			var cau: Dictionary = GameData.player.get("hiding", {}).get("caution", {})
			half = deg_to_rad(float(cau.get("vision_cone_deg", 120))) / 2.0
			r += float(cau.get("vision_add_m", 1.0)) * NoiseBus.METER
		if u.global_position.distance_to(player.global_position) > r + near_extra_m * NoiseBus.METER:
			continue
		var c := u.global_position + Vector2(0, -4)
		var dir := u._facing.angle()
		var pts := PackedVector2Array([c])
		for i in segments + 1:
			pts.append(c + Vector2.RIGHT.rotated(dir - half + 2.0 * half * i / segments) * r)
		var col := seen_color if u._can_see_player() else calm_color
		_drawer.draw_colored_polygon(pts, col)
		pts.append(c)
		_drawer.draw_polyline(pts, Color(col.r, col.g, col.b, minf(1.0, col.a * 2.5)), 1.0)
