class_name AwarenessIcons
extends CanvasLayer
## 망자 머리 위 눈 표시 (1-12-1 4단계, player.json hiding.awareness_icons).
##   노란 반쯤 뜬 눈 = 의심 (소리 난 곳으로 와서 두리번, 수색)
##   붉은 눈 = 발견 (추격). 알아챈 망자는 몸의 두 눈도 붉게 빛난다 (alerted_look.eye_glow_layer)
## 화면 층(CanvasLayer) 6 = 밤 시야 셰이더(5) 위, HUD(10) 아래. 그래서 밤에 흑백·어둠 속에서도 색이 그대로 보인다.
## 세상 좌표 → 화면 좌표는 망자의 get_global_transform_with_canvas()로 바꾼다 (카메라가 움직여도 맞음).

## 눈 아이콘 크기 (화면 픽셀)
@export var icon_size: Vector2 = Vector2(26, 14)
## 붉은 눈 빛 반지름 (화면 픽셀)
@export var eye_glow_px: float = 3.0

var _drawer: Node2D


func _ready() -> void:
	layer = 6
	_drawer = Node2D.new()
	_drawer.name = "Drawer"
	_drawer.draw.connect(_on_draw)
	add_child(_drawer)


func _process(_delta: float) -> void:
	_drawer.queue_redraw()


func _on_draw() -> void:
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u == null or not u.is_visible_in_tree():
			continue
		var level := u.awareness()
		if level == "":
			continue
		var xf := u.get_global_transform_with_canvas()
		_draw_icon(xf * u.awareness_icon_offset(), level == "alerted")
		if level == "alerted":
			for e: Vector2 in u.eye_offsets():
				var at := xf * e
				_drawer.draw_circle(at, eye_glow_px, Color(1.0, 0.15, 0.1, 0.35))  # 번진 빛
				_drawer.draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.2, 0.15))


## 눈 모양: 아몬드(위아래 호) + 눈동자. 의심이면 위 눈꺼풀이 반쯤 내려온 노란 눈
func _draw_icon(c: Vector2, alerted: bool) -> void:
	var w := icon_size.x / 2.0
	var h := icon_size.y / 2.0
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		var x := lerpf(-w, w, t)
		var y := sin(t * PI) * h
		top.append(c + Vector2(x, -y))
		bottom.append(c + Vector2(x, y))
	var eye := top.duplicate()
	for i in range(bottom.size() - 2, 0, -1):
		eye.append(bottom[i])
	var outline := Color(0.08, 0.04, 0.04)
	var white := Color(1.0, 0.92, 0.85) if alerted else Color(1.0, 0.95, 0.7)
	_drawer.draw_colored_polygon(eye, white)
	var iris := Color(0.85, 0.1, 0.08) if alerted else Color(0.9, 0.7, 0.1)
	_drawer.draw_circle(c, h * 0.85, iris)
	_drawer.draw_circle(c, h * 0.35, outline)
	if not alerted:
		# 반쯤 감긴 위 눈꺼풀: 눈 위쪽 절반을 노란 꺼풀로 덮는다
		_drawer.draw_colored_polygon(top, Color(0.95, 0.78, 0.2))  # 위 호 + 가운데 직선으로 닫힌 모양
		_drawer.draw_line(c + Vector2(-w, 0), c + Vector2(w, 0), outline, 1.5)
	_drawer.draw_polyline(top, outline, 2.0)
	_drawer.draw_polyline(bottom, outline, 2.0)
