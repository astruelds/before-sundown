class_name NoiseRings
extends CanvasLayer
## 소리 고리 (2026-12-16, player.json hiding.noise_ring): 소리가 나면 그 자리에서 옅은 고리가 소리 거리만큼 0.4초 동안 퍼진다.
## 고리 안의 망자가 그 소리를 듣는다 (벽 너머는 70%까지만). 흰색 반투명, 밤엔 조금 더 진하게.
## 설정 "소리 고리 보이기"(Settings.show_noise_ring)로 끈다.
## 화면 층 6 (밤 시야 셰이더 위)에 카메라를 따라 그린다 (VisionCones와 같은 방법).

## 퍼지는 시간 (초)
@export var spread_s: float = 0.4
## 낮 / 밤 진하기 (처음 투명도)
@export var day_alpha: float = 0.35
@export var night_alpha: float = 0.5
@export var line_px: float = 2.0

var _rings: Array = []   # [자리, 반지름 픽셀, 지난 시간]
var _drawer: Node2D


func _ready() -> void:
	layer = 6
	_drawer = Node2D.new()
	_drawer.name = "Drawer"
	_drawer.draw.connect(_on_draw)
	add_child(_drawer)
	NoiseBus.noise_made.connect(_on_noise)


func _on_noise(at: Vector2, radius_px: float) -> void:
	if not Settings.show_noise_ring or radius_px <= 0.0:
		return
	_rings.append([at, radius_px, 0.0])


func _process(delta: float) -> void:
	for r in _rings:
		r[2] += delta
	_rings = _rings.filter(func(r): return r[2] < spread_s)
	_drawer.transform = get_viewport().get_canvas_transform()  # 카메라를 따라 세상 좌표 그대로
	_drawer.queue_redraw()


func _on_draw() -> void:
	var a0 := night_alpha if TimeManager.is_night() else day_alpha
	for r in _rings:
		var t: float = r[2] / spread_s
		var radius: float = r[1] * (1.0 - pow(1.0 - t, 2.0))   # 빠르게 퍼졌다 느려짐
		var a := a0 * (1.0 - t)
		_drawer.draw_arc(r[0], radius, 0.0, TAU, 64, Color(1, 1, 1, a), line_px)
		_drawer.draw_arc(r[0], radius - line_px, 0.0, TAU, 64, Color(1, 1, 1, a * 0.35), line_px)
