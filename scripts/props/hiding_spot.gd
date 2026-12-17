class_name HidingSpot
extends Interactable
## 숨을 곳 (1-12-1, player.json hiding.spot_kinds·spots_catalog·detection).
##   behind (뒤에 숨기): 옆(1.2m)에서 앉아(Ctrl) 멈추면 저절로 숨는다 (PlayerSteps, 2026-12-17). 이 물건은 "낮은 가림"(물리 6번 층 props)이라
##          앉은 테오와 망자 사이에 있으면 망자 눈의 선을 막는다. 망자가 돌아 들어와 반대편에서 보면 들킨다.
##   inside (속에 숨기): Ctrl → 0.5초 동안 들어가며 작은 소리(2m) → 어느 쪽에서도 안 보인다.
## 서서 가리기(큰 나무·벽·바위)는 숨을 곳 노드가 아니라 1번 층(world) 물건이 그대로 선을 막는다.
## 이 노드의 위치(원점) = 소품의 발밑 가운데. 그림이 생기기 전까지 색 모양으로 그린다.

enum Look { BUSH, HAYSTACK, BARREL, CRATE, LOW_WALL }

## 그림 모양 (임시)
@export var look: Look = Look.BUSH:
	set(v): look = v; queue_redraw()
## 숨는 방식: behind = 뒤에 앉기, inside = 속에 들어가기 (player.json hiding.spot_kinds)
@export_enum("behind", "inside") var hide_kind: String = "behind"
## 몸 크기 (픽셀). 앉은 테오(키 약 30)를 가릴 만큼
@export var body_size: Vector2 = Vector2(56, 36):
	set(v): body_size = v; queue_redraw()
## 바닥에 닿는 띠 (부딪힘 + 망자 눈의 선을 막는 곳). 가로 × 세로 (발밑에서 위로)
@export var foot_size: Vector2 = Vector2(48, 16)

var _body: StaticBody2D


func _init() -> void:
	kind = "hide_spot"
	action = "crouch"
	prompt_offset = Vector2(0, -56)


func _ready() -> void:
	super._ready()
	# 서 있을 때 안내: 뒤에 숨기 = [Ctrl] 앉기 (앉아 멈추면 저절로 숨음), 속에 숨기 = [Ctrl] 속에 숨기
	label_key = "PROMPT_HIDE_IN" if hide_kind == "inside" else "PROMPT_CROUCH"
	# 바닥 띠: 6번 층(props) = 낮은 가림. 테오·망자가 부딪히고, 앉은 테오를 가린다
	_body = StaticBody2D.new()
	_body.name = "Cover"
	_body.collision_layer = 32
	_body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = foot_size
	cs.shape = rect
	cs.position = Vector2(0, -foot_size.y / 2.0)
	_body.add_child(cs)
	add_child(_body)


func cover_body() -> StaticBody2D:
	return _body


## 속에 숨을 때 테오가 있을 자리 (세상 좌표)
func inside_point() -> Vector2:
	return global_position + Vector2(0, -foot_size.y / 2.0)


## 숨기 (Ctrl은 PlayerSteps가 받아 PlayerHide.hide_in을 부른다. 이 함수는 예전 길, G 등으로 부를 때)
func _on_interact(player: Player) -> void:
	if player.hiding:
		player.hiding.hide_in(self)


func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	var outline := Color(0.12, 0.1, 0.08)
	match look:
		Look.BUSH:  # 수풀: 둥근 덩어리 셋
			for i in 3:
				var c := Vector2((i - 1) * w * 0.3, -h * (0.45 if i == 1 else 0.35))
				var r := w * (0.3 if i == 1 else 0.26)
				draw_circle(c, r, Color(0.22, 0.4, 0.2).lightened(0.06 * i))
				draw_arc(c, r, 0, TAU, 24, outline, 1.0)
		Look.HAYSTACK:  # 건초더미: 누런 둔덕
			var pts := PackedVector2Array([Vector2(-w / 2, 0), Vector2(-w * 0.35, -h * 0.8), Vector2(0, -h),
				Vector2(w * 0.35, -h * 0.8), Vector2(w / 2, 0)])
			draw_colored_polygon(pts, Color(0.8, 0.66, 0.3))
			pts.append(pts[0])
			draw_polyline(pts, outline, 1.0)
		Look.BARREL:  # 통: 갈색 네모 + 테 두 줄
			var r := Rect2(-w / 2, -h, w, h)
			draw_rect(r, Color(0.45, 0.3, 0.17))
			draw_rect(r, outline, false, 1.0)
			for y in [-h * 0.25, -h * 0.75]:
				draw_line(Vector2(-w / 2, y), Vector2(w / 2, y), Color(0.3, 0.3, 0.32), 2.0)
		Look.CRATE:  # 상자 더미: 나무 상자 두 개
			for i in 2:
				var r := Rect2(-w / 2 + i * w / 2, -h, w / 2, h)
				draw_rect(r, Color(0.6, 0.45, 0.25).darkened(0.1 * i))
				draw_rect(r, outline, false, 1.0)
				draw_line(r.position, r.end, outline, 1.0)
		Look.LOW_WALL:  # 낮은 담: 회색 돌 띠
			var r := Rect2(-w / 2, -h, w, h)
			draw_rect(r, Color(0.55, 0.53, 0.5))
			draw_rect(r, outline, false, 1.0)
			for x in range(1, int(w / 16.0)):
				draw_line(Vector2(-w / 2 + x * 16.0, -h), Vector2(-w / 2 + x * 16.0, 0), outline, 1.0)
