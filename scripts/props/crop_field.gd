class_name CropField
extends Node2D
## 키 큰 옥수수밭 (8장, data/terrain.json fields.tall_crop, 임시 그림). 바닥 층(ground)에서 밭흙(SOIL)으로 칠한 칸이 모두 밭이다.
##   - 밭 속에 있으면 서 있어도 안 보인다. 서로 inside_sight_m(2m) 안에서만 보인다 (Undead._can_see_player가 hides를 묻는다)
##   - 밭 안에서는 75% 속도, 헤치는 소리는 noise_m.crop. 낮에는 이따금 센 바람이 그 소리를 덮는다
##   - 테오가 있는 칸 35%, 바로 옆 65%, 그다음 85%로 옅어진다 (player.json occlusion.crop_tiles). 화면 효과일 뿐 망자에게는 그대로 가려져 있다

const GROUP := "crop_field"
const CELL := 32
## 밭흙 타일의 번호 (test_tileset)
const SOIL_ATLAS_X := 3
## 옥수수 그림 한 칸의 높이 (픽셀)
const TALL := 84

@export var ground: NodePath = ^"../Ground"
## 0 = 옥수수, 1 = 갈대
@export var look: int = 0

var _cells: Dictionary = {}
var _tex: ImageTexture
var _player: Player
var _wind_left: float = 0.0
var _calm_left: float = 4.0
var _paint_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	z_index = 3
	var g := get_node(ground) as TileMapLayer
	for c in g.get_used_cells():
		if g.get_cell_atlas_coords(c).x == SOIL_ATLAS_X:
			_cells[c] = true
	_tex = _make_picture()


static func find(tree: SceneTree) -> CropField:
	return tree.get_first_node_in_group(GROUP) as CropField


func has_at(at: Vector2) -> bool:
	return _cells.has(Vector2i((at / CELL).floor()))


## from에서 to가 밭에 가려 안 보이나 (둘 중 하나라도 밭 속이고, 2m보다 멀다)
static func hides(tree: SceneTree, from: Vector2, to: Vector2) -> bool:
	var f := find(tree)
	if f == null or not (f.has_at(from) or f.has_at(to)):
		return false
	var see := float(GameData.terrain.get("fields", {}).get("tall_crop", {}).get("inside_sight_m", 2.0))
	return from.distance_to(to) > see * NoiseBus.METER


static func speed_mult(tree: SceneTree, at: Vector2) -> float:
	var f := find(tree)
	return float(GameData.terrain.get("move_mult_in_field", 0.75)) if f and f.has_at(at) else 1.0


## 밭을 헤치는 소리 (미터). 밭이 아니면 -1
static func rustle_m(tree: SceneTree, at: Vector2, how: String) -> float:
	var f := find(tree)
	if f == null or not f.has_at(at):
		return -1.0
	if f.is_gust() and how != "sprint":
		return 0.0  # 센 바람이 덮는다
	var table: Dictionary = GameData.player.get("noise_m", {})
	var key := "night" if GameState.is_night else "day"
	var m := float(table.get("crop", {}).get({"sneak": "crouch"}.get(how, how), {}).get(key, 0.0))
	return maxf(m, float(table.get("sprint", {}).get(key, 0.0))) if how == "sprint" else m


func is_gust() -> bool:
	return _wind_left > 0.0


func _process(delta: float) -> void:
	_time += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	var w: Dictionary = GameData.terrain.get("wind", {})
	if _wind_left > 0.0:
		_wind_left -= delta
	elif not GameState.is_night:
		_calm_left -= delta
		if _calm_left <= 0.0:
			var every: Array = w.get("gust_every_s", [6, 10])
			_calm_left = randf_range(float(every[0]), float(every[1]))
			_wind_left = float(w.get("gust_s", 3))
	_paint_left -= delta
	if _paint_left <= 0.0:
		_paint_left = 0.05
		queue_redraw()


func _draw() -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var a := Vector2i((view.position / CELL).floor())
	var b := Vector2i((view.end / CELL).floor()) + Vector2i(0, 3)
	var me := Vector2i((_player.global_position / CELL).floor()) if _player else Vector2i(-99, -99)
	var fade: Dictionary = GameData.player.get("occlusion", {}).get("crop_tiles", {}).get("alpha", {})
	var alphas: Array[float] = [float(fade.get("on_tile", 0.35)), float(fade.get("ring1", 0.65)), float(fade.get("ring2", 0.85))]
	alphas[0] = 1.0 - pow(1.0 - alphas[0], 1.0 / 3.0)  # 세 칸이 겹쳐 덮으므로 합쳐서 그 진하기가 되게
	alphas[1] = 1.0 - pow(1.0 - alphas[1], 1.0 / 2.0)
	var bend := 7.0 if is_gust() else 1.5
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if not _cells.has(Vector2i(x, y)):
				continue
			# 아래 칸의 옥수수가 위로 솟아 몸을 덮으므로, 테오보다 두 칸 아래까지 '같은 칸'으로 친다
			var dy := y - me.y
			var ring := maxi(absi(x - me.x), 0 if dy >= 0 and dy <= 2 else (dy - 2 if dy > 2 else -dy))
			var alpha := alphas[ring] if ring < 3 else 1.0
			var sway := roundf(sin(_time * (6.0 if is_gust() else 1.6) + x * 0.7 + y * 0.4) * bend + (bend if is_gust() else 0.0))
			draw_texture(_tex, Vector2(x * CELL - 4 + sway, (y + 1) * CELL - TALL), Color(1, 1, 1, alpha))


## 임시 그림: 옥수숫대 세 줄기
func _make_picture() -> ImageTexture:
	var img := Image.create(CELL + 8, TALL, false, Image.FORMAT_RGBA8)
	if look == 1:
		img.fill_rect(Rect2i(4, TALL - 34, CELL, 34), Color(0.42, 0.42, 0.24))
		for i in 6:
			var rx := 5 + i * 5
			var rt := 14 + (i * 11) % 18
			img.fill_rect(Rect2i(rx - 1, rt, 4, TALL - rt), Color(0.35, 0.36, 0.2))
			img.fill_rect(Rect2i(rx, rt, 2, TALL - rt), Color(0.66, 0.64, 0.38))
			img.fill_rect(Rect2i(rx - 1, rt - 8, 4, 12), Color(0.5, 0.34, 0.2))
		return ImageTexture.create_from_image(img)
	var dark := Color(0.25, 0.33, 0.13)
	img.fill_rect(Rect2i(4, TALL - 40, CELL, 40), Color(0.3, 0.38, 0.16))
	for i in 3:
		var x := 7 + i * 11
		var top := 6 + (i * 7) % 12
		img.fill_rect(Rect2i(x - 5, top + 12, 12, TALL - top - 12), dark)
		img.fill_rect(Rect2i(x - 4, top + 13, 10, TALL - top - 18), Color(0.45, 0.55, 0.22))
		img.fill_rect(Rect2i(x, top + 4, 3, TALL - top - 4), Color(0.62, 0.66, 0.3))
		img.fill_rect(Rect2i(x + 2, top + 24, 5, 12), Color(0.9, 0.74, 0.3))
		img.fill_rect(Rect2i(x, top, 3, 8), Color(0.8, 0.68, 0.4))
	return ImageTexture.create_from_image(img)
