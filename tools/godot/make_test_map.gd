extends SceneTree
## 1-1 테스트 맵을 한 번에 만드는 도구 (게임이 쓰는 스크립트가 아니다).
## 실행 (저장소 폴더에서): Godot --headless --path . --script "$PWD/tools/godot/make_test_map.gd"
## (tools/는 .gdignore로 Godot가 안 읽는 폴더라 res:// 대신 실제 경로로 부른다)
##   → assets/tiles/test_tileset.tres, scenes/levels/test_map.tscn 을 새로 만든다.
## 맵을 만든 뒤에는 에디터에서 직접 칠해 고친다. 이 도구를 다시 돌리면 손으로 고친 것이 덮어써지니 주의.

const T := 32
const W := 60  # 맵 가로 칸
const H := 40  # 맵 세로 칸

# test_color_tiles.png 안의 칸 번호 (가로로 한 줄)
const GRASS := Vector2i(0, 0)
const GRASS_ALT := Vector2i(1, 0)
const DIRT := Vector2i(2, 0)
const GRAVE_SOIL := Vector2i(3, 0)
const FOREST := Vector2i(4, 0)
const FENCE := Vector2i(5, 0)
const ROCK := Vector2i(6, 0)
const HOUSE_WALL := Vector2i(7, 0)
const FLOWERS := Vector2i(8, 0)
const TALL_GRASS := Vector2i(9, 0)
const SOLID := [FOREST, FENCE, ROCK, HOUSE_WALL]  # 부딪히는 칸

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 7
	var tileset := _make_tileset()
	ResourceSaver.save(tileset, "res://assets/tiles/test_tileset.tres")
	tileset = load("res://assets/tiles/test_tileset.tres")
	var scene := _make_map(tileset)
	var packed := PackedScene.new()
	packed.pack(scene)
	print("save map: ", ResourceSaver.save(packed, "res://scenes/levels/test_map.tscn"))
	quit()


func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)  # 1번 층 = world
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/test_color_tiles.png")
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	for i in 10:
		src.create_tile(Vector2i(i, 0))
	var h := T / 2.0
	var full := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for c: Vector2i in SOLID:
		var data := src.get_tile_data(c, 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, full)
	return ts


func _make_map(ts: TileSet) -> Node2D:
	var root := Node2D.new()
	root.name = "TestMap"

	var ground := _layer("Ground", ts, root, root)
	var decor := _layer("Decor", ts, root, root)

	# 앞뒤가 있는 것들은 모두 World 안에 (Y Sort). 테오도 나중에 여기 들어간다.
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	root.add_child(world)
	world.owner = root
	var walls := _layer("Walls", ts, world, root)
	walls.y_sort_enabled = true

	# --- 바닥: 풀 (가끔 다른 풀)
	for y in H:
		for x in W:
			ground.set_cell(Vector2i(x, y), 0, GRASS_ALT if rng.randf() < 0.15 else GRASS)
	# 흙길: 가로 큰길 3칸, 세로 길 2칸
	_fill(ground, Rect2i(2, 19, 57, 3), DIRT)
	_fill(ground, Rect2i(29, 3, 2, 36), DIRT)
	# 집 앞 골목
	for hx in [10, 20, 40]:
		_fill(ground, Rect2i(hx, 15, 1, 4), DIRT)
	# 묘지 땅
	_fill(ground, Rect2i(41, 27, 13, 9), GRAVE_SOIL)
	# 십자가 탑 둘레 흙
	_fill(ground, Rect2i(12, 29, 5, 4), DIRT)
	_fill(ground, Rect2i(13, 22, 2, 7), DIRT)

	# --- 벽: 숲 가장자리(위·왼쪽), 울타리(오른쪽·아래)
	_fill(walls, Rect2i(0, 0, W, 3), FOREST)
	_fill(walls, Rect2i(0, 0, 2, H), FOREST)
	_fill(walls, Rect2i(W - 1, 3, 1, H - 3), FENCE)
	_fill(walls, Rect2i(2, H - 1, W - 3, 1), FENCE)
	# 숲이 들쭉날쭉하게
	for x in range(2, W - 1):
		if rng.randf() < 0.35:
			walls.set_cell(Vector2i(x, 3), 0, FOREST)
	# 묘지 울타리 (위쪽 가운데는 입구)
	_fill(walls, Rect2i(40, 26, 15, 1), FENCE)
	_fill(walls, Rect2i(40, 36, 15, 1), FENCE)
	_fill(walls, Rect2i(40, 26, 1, 11), FENCE)
	_fill(walls, Rect2i(54, 26, 1, 11), FENCE)
	for x in [46, 47, 48]:
		walls.erase_cell(Vector2i(x, 26))
	# 바위 몇 개
	for c in [Vector2i(6, 10), Vector2i(7, 10), Vector2i(24, 30), Vector2i(52, 9), Vector2i(35, 33), Vector2i(8, 35)]:
		walls.set_cell(c, 0, ROCK)

	# --- 장식: 꽃, 긴 풀 (길·묘지·벽 위에는 두지 않음)
	for y in range(4, H - 1):
		for x in range(2, W - 1):
			var c := Vector2i(x, y)
			if ground.get_cell_atlas_coords(c) != GRASS or walls.get_cell_source_id(c) != -1:
				continue
			var r := rng.randf()
			if r < 0.04:
				decor.set_cell(c, 0, FLOWERS)
			elif r < 0.09:
				decor.set_cell(c, 0, TALL_GRASS)

	# --- 소품 (발밑 위치 = 칸 좌표 × 32)
	var house_wall := Color(0.62, 0.55, 0.45)
	_prop(world, root, "House1", ColorProp.Shape.BOX, Vector2(10, 15), Vector2(160, 128), house_wall, Color(0.55, 0.25, 0.18), Vector2(160, 40), "집 1")
	_prop(world, root, "House2", ColorProp.Shape.BOX, Vector2(20, 15), Vector2(128, 128), house_wall, Color(0.45, 0.35, 0.2), Vector2(128, 40), "집 2")
	_prop(world, root, "House3", ColorProp.Shape.BOX, Vector2(40, 15), Vector2(192, 144), house_wall, Color(0.35, 0.38, 0.45), Vector2(192, 40), "집 3 (이장)")
	_prop(world, root, "CrossTower", ColorProp.Shape.CROSS, Vector2(14.5, 31), Vector2(48, 160), Color(0.56, 0.54, 0.5), Color(0.9, 0.78, 0.45), Vector2(48, 24), "십자가 탑")
	for i in 5:
		var gx := 43.5 + i * 2.2
		var gy := 30.0 if i % 2 == 0 else 33.0
		_prop(world, root, "Grave%d" % (i + 1), ColorProp.Shape.GRAVE, Vector2(gx, gy), Vector2(36, 36), Color(0.35, 0.28, 0.22), Color(0.6, 0.6, 0.62), Vector2(36, 12), "무덤 %d" % (i + 1))
	var tree_spots := [Vector2(5, 6), Vector2(16, 7), Vector2(35, 6), Vector2(50, 6), Vector2(56, 14), Vector2(4, 24), Vector2(22, 26), Vector2(26, 36), Vector2(36, 28), Vector2(57, 31)]
	for i in tree_spots.size():
		_prop(world, root, "Tree%d" % (i + 1), ColorProp.Shape.TREE, tree_spots[i], Vector2(64, 96), Color(0.36, 0.23, 0.15), Color(0.27, 0.42, 0.22), Vector2(16, 10), "")

	# Y Sort 시험용 테오 크기 네모 (충돌 없음). 에디터에서 끌어 집 앞뒤로 옮겨 본다. 1-2에서 진짜 테오로 바꾼다.
	var tester := _prop(world, root, "YSortTester", ColorProp.Shape.BOX, Vector2(30, 20), Vector2(32, 60), Color(0.3, 0.5, 0.9), Color(0.85, 0.75, 0.6), Vector2.ZERO, "테오 크기")
	tester.collision_layer = 0

	# 테오가 시작할 자리
	var start := Marker2D.new()
	start.name = "PlayerStart"
	start.position = Vector2(30, 20) * T
	root.add_child(start)
	start.owner = root
	return root


func _layer(n: String, ts: TileSet, parent: Node, owner_node: Node) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = ts
	parent.add_child(l)
	l.owner = owner_node
	return l


func _fill(layer: TileMapLayer, r: Rect2i, atlas: Vector2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			layer.set_cell(Vector2i(x, y), 0, atlas)


func _prop(parent: Node, owner_node: Node, n: String, shape: ColorProp.Shape, cell: Vector2, size: Vector2,
		body: Color, top: Color, foot: Vector2, text: String) -> ColorProp:
	var p := ColorProp.new()
	p.name = n
	p.shape = shape
	p.body_size = size
	p.body_color = body
	p.top_color = top
	p.label = text
	p.position = cell * T
	parent.add_child(p)
	p.owner = owner_node
	if foot != Vector2.ZERO:
		var cs := CollisionShape2D.new()
		cs.name = "Foot"
		var rect := RectangleShape2D.new()
		rect.size = foot
		cs.shape = rect
		cs.position = Vector2(0, -foot.y / 2)  # 발밑에서 위로 foot.y만큼
		p.add_child(cs)
		cs.owner = owner_node
	return p
