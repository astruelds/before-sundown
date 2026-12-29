@tool
class_name MuralWall
extends Node2D
## 십자가 동굴 입구의 벽화 다섯 칸 (docs/script_review.md 5장, 그림 assets/murals/cave_entrance):
##   1 하늘로 두 팔을 든 부족 → 2 쓰러진 사람의 피가 거울로 빨려 듦 → 3 보랏빛 달과 일어나는 망자
##   → 4 왼팔에 십자가 무늬가 있는 사람이 피를 거울에 흘림 → 5 하얀 달, 망자가 누워 가루로 흩어짐
## 위치 = 벽 아래 가운데. glow(i) = i번째 칸이 환해진다 (0부터). pattern = 넷째 칸 사람의 팔 무늬가 빛나는 정도.

const PICTURES: Array[Texture2D] = [
	preload("res://assets/murals/cave_entrance/cave_mural_1.png"),
	preload("res://assets/murals/cave_entrance/cave_mural_2.png"),
	preload("res://assets/murals/cave_entrance/cave_mural_3.png"),
	preload("res://assets/murals/cave_entrance/cave_mural_4.png"),
	preload("res://assets/murals/cave_entrance/cave_mural_5.png"),
]
const PANELS := 5
## 팔에 십자가 무늬가 있는 사람의 칸 (0부터 세어 3 = 넷째 칸)
const CROSS_PANEL := 3
## 그 칸 그림 안에서 무늬의 자리 (원본 340×380 그림의 픽셀)
const CROSS_AT := Vector2(150, 244)
## 십자가 반점의 색: 몽고반점 같은 푸르스름한 잿빛 (docs/art/props/cross_motif.png)
const PATTERN := Color(0.4, 0.46, 0.58)

## 한 칸의 크기. 다섯 칸을 합친 폭이 예전 네 칸과 거의 같다 (620픽셀). 그림 비율 340:380
@export var panel_size: Vector2 = Vector2(116, 130):
	set(v): panel_size = v; queue_redraw()
@export var gap: float = 10.0

var lights: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var pattern: float = 0.0:
	set(v): pattern = v; queue_redraw()


func _init() -> void:
	# 큰 그림을 3분의 1로 줄여 그리므로, 이 노드만 부드럽게 줄이는 필터를 쓴다 (게임 기본값 Nearest는 선이 깨진다)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func glow(i: int, amount: float = 1.0, seconds: float = 0.8) -> void:
	create_tween().tween_method(func(v: float):
		lights[i] = v
		queue_redraw(), lights[i], amount, seconds)


## i번째 칸의 아래 가운데 (이 노드 기준)
func panel_at(i: int) -> Vector2:
	return Vector2((i - (PANELS - 1) / 2.0) * (panel_size.x + gap), 0)


## 부족의 무늬: 십자가. 테오의 십자가 반점과 같다. 세로가 조금 길고 네 끝이 살짝 넓어진다 (docs/art/props/cross_motif.png)
## at = 가로대와 세로대가 만나는 곳, r = 전체 높이의 절반
static func draw_pattern(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var thin := maxf(r * 0.105, 0.6)
	var wide := maxf(r * 0.18, 1.0)
	var up := -r * 0.71
	var down := r * 1.29
	var side := r * 0.79
	var pts := PackedVector2Array([
		Vector2(-wide, up), Vector2(wide, up), Vector2(thin, -thin),
		Vector2(side, -wide), Vector2(side, wide), Vector2(thin, thin),
		Vector2(wide, down), Vector2(-wide, down), Vector2(-thin, thin),
		Vector2(-side, wide), Vector2(-side, -wide), Vector2(-thin, -thin)])
	for i in pts.size():
		pts[i] += at
	c.draw_colored_polygon(pts, col)


func _draw() -> void:
	for i in PANELS:
		var k := lights[i]
		var box := Rect2(panel_at(i) + Vector2(-panel_size.x / 2, -panel_size.y), panel_size)
		draw_texture_rect(PICTURES[i], box, false, Color(0.62, 0.58, 0.55).lerp(Color.WHITE, k))
		if k > 0.0:
			draw_rect(box.grow(2), Color(1.0, 0.82, 0.45, k), false, 3.0)
		if i == CROSS_PANEL and pattern > 0.0:
			var at := box.position + CROSS_AT * panel_size / PICTURES[i].get_size()
			draw_circle(at, 14.0, Color(0.9, 0.95, 1.0, 0.4 * pattern))
			draw_pattern(self, at, 10.0, Color(PATTERN, pattern))
