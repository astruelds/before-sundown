class_name HidingSpot
extends Interactable
## 숨을 곳 (1-12-1 2단계): 수풀·건초더미·통·수레 밑·옷장·낮은 담 (player.json hiding.crouch_spots).
## 옆(1.2m)에 가면 머리 위에 "[Ctrl] 숨기" 안내가 뜨고, Ctrl(crouch)을 누르면 테오가 그 뒤에 앉아 숨는다.
## 이 노드의 위치(원점) = 소품의 발밑 가운데. 그림이 생기기 전까지 색 모양으로 그린다.
## 테오는 hide_offset 자리(소품 바로 뒤 = 조금 위)에 앉는다. Y Sort 때문에 소품이 테오 앞에 그려져 몸을 가린다.

enum Look { BUSH, HAYSTACK, BARREL }

## 그림 모양 (임시)
@export var look: Look = Look.BUSH:
	set(v): look = v; queue_redraw()
## 몸 크기 (픽셀). 앉은 테오(키 약 30)를 가릴 만큼
@export var body_size: Vector2 = Vector2(56, 36):
	set(v): body_size = v; queue_redraw()
## 숨는 자리: 발밑에서 이만큼 (위쪽 = 뒤쪽)
@export var hide_offset: Vector2 = Vector2(0, -6)


func _init() -> void:
	kind = "hide_spot"
	label_key = "PROMPT_HIDE"
	action = "crouch"
	prompt_offset = Vector2(0, -56)


## 테오가 숨을 자리 (세상 좌표)
func hide_point() -> Vector2:
	return global_position + hide_offset


## Ctrl을 누르면 숨는다 (일어서기는 PlayerHide가 맡는다)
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
