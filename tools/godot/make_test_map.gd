extends SceneTree
## 테스트 맵을 한 번에 만드는 도구 (게임이 쓰는 스크립트가 아니다).
## 실행 (저장소 폴더에서): Godot --headless --path . --script "$PWD/tools/godot/make_test_map.gd"
## (tools/는 .gdignore로 Godot가 안 읽는 폴더라 res:// 대신 실제 경로로 부른다)
##   → assets/tiles/test_tileset.tres, scenes/levels/test_map.tscn 을 새로 만든다 (테오·카메라 포함).
## 맵을 만든 뒤에는 에디터에서 직접 칠해 고친다. 이 도구를 다시 돌리면 손으로 고친 것이 덮어써지니 주의.
##
## 1-1: 60x40칸 마을. 1-3 뒤(12-12): 화면(60x34칸)보다 커야 카메라가 보여서 120x70칸으로 넓힘.
## 마을(예전 60x40 배치)은 그대로 가운데로 옮기고(VILLAGE 만큼), 둘레에 들판·숲 덩어리·나무를 붙였다.

const T := 32
const W := 120  # 맵 가로 칸 (화면 약 2배)
const H := 70   # 맵 세로 칸 (화면 약 2배)
const VILLAGE := Vector2i(30, 15)  # 마을 왼쪽 위 칸 (예전 맵의 0,0 자리)
const SNEAK_YARD := Rect2i(94, 39, 24, 17)  # 잠입 연습 마당 (1-12-1 5단계): 마을 오른쪽 아래 들판, 숲·나무 없이 비움
const SMALL_HOUSE := Rect2i(98, 59, 7, 5)  # 문 닫히는 작은 집 (2026-12-16 실내 빛 시험): 잠입 마당 아래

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


## 마을 안 좌표(예전 60x40 맵 기준) → 이 맵의 칸 좌표
func v(x: float, y: float) -> Vector2:
	return Vector2(VILLAGE) + Vector2(x, y)

func vr(x: int, y: int, w: int, h: int) -> Rect2i:
	return Rect2i(VILLAGE.x + x, VILLAGE.y + y, w, h)


func _make_map(ts: TileSet) -> Node2D:
	var root := Node2D.new()
	root.name = "TestMap"

	var ground := _layer("Ground", ts, root, root)
	var decor := _layer("Decor", ts, root, root)

	# 앞뒤가 있는 것들은 모두 World 안에 (Y Sort).
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	root.add_child(world)
	world.owner = root
	var walls := _layer("Walls", ts, world, root)
	walls.y_sort_enabled = true

	# ---------------- 바닥: 풀 (가끔 다른 풀)
	for y in H:
		for x in W:
			ground.set_cell(Vector2i(x, y), 0, GRASS_ALT if rng.randf() < 0.15 else GRASS)
	# 흙길: 가로 큰길 3칸은 맵 끝에서 끝까지, 세로 길 2칸도 위에서 아래까지
	_fill(ground, Rect2i(2, VILLAGE.y + 19, W - 3, 3), DIRT)
	_fill(ground, Rect2i(VILLAGE.x + 29, 3, 2, H - 4), DIRT)
	for hx in [10, 20, 40]:  # 집 앞 골목
		_fill(ground, vr(hx, 15, 1, 4), DIRT)
	_fill(ground, vr(41, 27, 13, 9), GRAVE_SOIL)  # 묘지 땅
	_fill(ground, vr(12, 29, 5, 4), DIRT)          # 십자가 탑 둘레
	_fill(ground, vr(13, 22, 2, 7), DIRT)

	# ---------------- 벽: 맵 가장자리 (위·왼쪽 숲, 오른쪽·아래 울타리)
	_fill(walls, Rect2i(0, 0, W, 3), FOREST)
	_fill(walls, Rect2i(0, 0, 2, H), FOREST)
	_fill(walls, Rect2i(W - 1, 3, 1, H - 3), FENCE)
	_fill(walls, Rect2i(2, H - 1, W - 3, 1), FENCE)
	for x in range(2, W - 1):  # 숲이 들쭉날쭉하게
		if rng.randf() < 0.35:
			walls.set_cell(Vector2i(x, 3), 0, FOREST)
	for y in range(3, H - 1):
		if rng.randf() < 0.35:
			walls.set_cell(Vector2i(2, y), 0, FOREST)

	# 마을 바깥 숲 덩어리 (마을·길과 겹치지 않게)
	var village_rect := Rect2i(VILLAGE - Vector2i(3, 3), Vector2i(66, 46))
	var clumps := [Vector2i(12, 12), Vector2i(18, 48), Vector2i(8, 60), Vector2i(100, 10), Vector2i(108, 50),
		Vector2i(95, 62), Vector2i(48, 63), Vector2i(75, 6), Vector2i(20, 30), Vector2i(112, 28)]
	for c: Vector2i in clumps:
		_forest_clump(walls, ground, c, rng.randi_range(3, 5), village_rect)
	# 잠입 연습 마당: 숲을 걷어 내고, 위·아래를 울타리로 (위쪽 왼편은 큰길에서 들어오는 입구)
	_fill_clear(walls, SNEAK_YARD)
	_fill(walls, Rect2i(SNEAK_YARD.position.x + 4, SNEAK_YARD.position.y, SNEAK_YARD.size.x - 4, 1), FENCE)
	_fill(walls, Rect2i(SNEAK_YARD.position.x, SNEAK_YARD.end.y - 1, SNEAK_YARD.size.x, 1), FENCE)

	# 묘지 울타리 (위쪽 가운데는 입구)
	_fill(walls, vr(40, 26, 15, 1), FENCE)
	_fill(walls, vr(40, 36, 15, 1), FENCE)
	_fill(walls, vr(40, 26, 1, 11), FENCE)
	_fill(walls, vr(54, 26, 1, 11), FENCE)
	for x in [46, 47, 48]:
		walls.erase_cell(Vector2i(VILLAGE.x + x, VILLAGE.y + 26))
	# 바위 (마을 안 + 들판에 몇 개)
	for c in [Vector2i(6, 10), Vector2i(7, 10), Vector2i(24, 30), Vector2i(52, 9), Vector2i(35, 33), Vector2i(8, 35)]:
		walls.set_cell(VILLAGE + c, 0, ROCK)
	for i in 14:
		var c := Vector2i(rng.randi_range(4, W - 3), rng.randi_range(5, H - 3))
		if not village_rect.has_point(c) and ground.get_cell_atlas_coords(c) != DIRT:
			walls.set_cell(c, 0, ROCK)

	# ---------------- 장식: 꽃, 긴 풀 (풀 위, 벽 없는 곳만)
	for y in range(4, H - 1):
		for x in range(3, W - 1):
			var c := Vector2i(x, y)
			if ground.get_cell_atlas_coords(c) != GRASS or walls.get_cell_source_id(c) != -1:
				continue
			var r := rng.randf()
			if r < 0.04:
				decor.set_cell(c, 0, FLOWERS)
			elif r < 0.09:
				decor.set_cell(c, 0, TALL_GRASS)

	# ---------------- 소품 (발밑 위치 = 칸 좌표 × 32)
	var house_wall := Color(0.62, 0.55, 0.45)
	_prop(world, root, "House1", ColorProp.Shape.BOX, v(10, 15), Vector2(160, 128), house_wall, Color(0.55, 0.25, 0.18), Vector2(160, 40), "집 1")
	_prop(world, root, "House2", ColorProp.Shape.BOX, v(20, 15), Vector2(128, 128), house_wall, Color(0.45, 0.35, 0.2), Vector2(128, 40), "집 2")
	_prop(world, root, "House3", ColorProp.Shape.BOX, v(40, 15), Vector2(192, 144), house_wall, Color(0.35, 0.38, 0.45), Vector2(192, 40), "집 3 (이장)")
	_prop(world, root, "CrossTower", ColorProp.Shape.CROSS, v(14.5, 31), Vector2(48, 160), Color(0.56, 0.54, 0.5), Color(0.9, 0.78, 0.45), Vector2(48, 24), "십자가 탑")
	# 십자가 쉼터 (1-10): 탑 발밑을 가운데로 반경 6m, 망자가 못 들어옴. 땅 위에 그려야 해서 World 밖(땅 바로 위)에 둔다
	var shelter := ShelterCross.new()
	shelter.name = "CrossShelter"
	shelter.set_script(load("res://scripts/shelters/shelter_cross.gd"))
	shelter.position = v(14.5, 31) * 32.0
	root.add_child(shelter)
	root.move_child(shelter, world.get_index())  # 바닥(Ground·Decor) 위, 캐릭터(World) 아래에 그려지게
	shelter.owner = root
	# 십자가 앞 기도 (1-10b): 탑 발밑, G 1.5m
	var prayer: Node2D = (load("res://scenes/shelters/cross_prayer.tscn") as PackedScene).instantiate()
	prayer.name = "CrossPrayer"
	prayer.position = v(14.5, 31) * 32.0
	root.add_child(prayer)
	prayer.owner = root
	# 쉼터 모닥불 (1-10b): 십자가 오른쪽 아래, 반경 안. 앞뒤 가림이 있어 World 안에
	var fire: Node2D = (load("res://scenes/shelters/campfire.tscn") as PackedScene).instantiate()
	fire.name = "Campfire"
	fire.position = v(17.5, 33) * 32.0
	world.add_child(fire)
	fire.owner = root
	# 들판 모닥불 (1-11): 쉼터 밖, 망자들 가까이. G로 켜고 끄고, 켜면 6m 안 망자가 다가온다
	var field_fire: Node2D = (load("res://scenes/shelters/field_fire.tscn") as PackedScene).instantiate()
	field_fire.name = "FieldFire"
	field_fire.position = v(40, 32) * 32.0
	world.add_child(field_fire)
	field_fire.owner = root
	# 숨을 곳 (1-12-1): [자리, 모양, 숨는 방식, 몸 크기, 바닥 띠]
	#   낮은 가림(앉으면 가려짐): 수풀·통·상자 더미·낮은 담 / 속에 숨기: 건초더미
	#   큰 가림(서 있어도 가려짐): 돌기둥 (1번 층 world 소품)
	var hide_spots := [
		[v(27, 22), HidingSpot.Look.BUSH, "behind", Vector2(56, 36), Vector2(48, 16)],
		[v(38, 29), HidingSpot.Look.HAYSTACK, "inside", Vector2(60, 40), Vector2(56, 18)],
		# 숨기 연습 마당 (시작 자리 오른쪽 아래, 연습 망자 하나가 돈다)
		[v(32, 25), HidingSpot.Look.CRATE, "behind", Vector2(52, 34), Vector2(48, 16)],
		[v(35.5, 27), HidingSpot.Look.LOW_WALL, "behind", Vector2(96, 22), Vector2(96, 12)],
		[v(39, 25), HidingSpot.Look.BARREL, "behind", Vector2(32, 40), Vector2(28, 14)],
	]
	for i in hide_spots.size():
		var hs := HidingSpot.new()
		hs.name = "HidingSpot%d" % (i + 1)
		hs.look = hide_spots[i][1]
		hs.hide_kind = hide_spots[i][2]
		hs.body_size = hide_spots[i][3]
		hs.foot_size = hide_spots[i][4]
		hs.position = hide_spots[i][0] * 32.0
		world.add_child(hs)
		hs.owner = root
	# 버려진 짐 (1-13): 큰길 아래쪽 길가에 궤짝·보따리·보급 마차 [자리, 모양, loot.json caches 종류]
	var caches := [
		[v(5, 23.5), Cache.Look.CHEST, "abandoned_home"],
		[v(8.5, 23.2), Cache.Look.BUNDLE, "refugee_bundle"],
		[v(23, 23.2), Cache.Look.BUNDLE, "refugee_bundle"],
		[v(46, 23.8), Cache.Look.WAGON, "supply_wagon"],
		[v(51, 23.5), Cache.Look.CHEST, "abandoned_home"],
	]
	for i in caches.size():
		var c := Cache.new()
		c.name = "Cache%d" % (i + 1)
		c.cache_id = "test_cache_%d" % (i + 1)
		c.look = caches[i][1]
		c.cache_type = caches[i][2]
		c.position = caches[i][0] * T
		world.add_child(c)
		c.owner = root
	_prop(world, root, "StonePillar", ColorProp.Shape.PILLAR, v(35.5, 23.5), Vector2(34, 84), Color(0.5, 0.5, 0.52), Color(0.62, 0.62, 0.64), Vector2(30, 16), "돌기둥 (큰 가림)")
	for i in 5:
		var gy := 30.0 if i % 2 == 0 else 33.0
		# 무덤은 묘지 배경 (2026-12-15 무덤 파기 없앰): 지나갈 수 없는 소품
		_prop(world, root, "Grave%d" % (i + 1), ColorProp.Shape.GRAVE, v(43.5 + i * 2.2, gy), Vector2(36, 36), Color(0.35, 0.28, 0.22), Color(0.6, 0.6, 0.62), Vector2(36, 12), "무덤 %d" % (i + 1))
	# 나무: 마을 안 10그루 + 들판에 흩어진 나무
	var tree_spots: Array[Vector2] = []
	for p in [Vector2(5, 6), Vector2(16, 7), Vector2(35, 6), Vector2(50, 6), Vector2(56, 14), Vector2(4, 24), Vector2(22, 26), Vector2(26, 36), Vector2(33, 31), Vector2(57, 31)]:
		tree_spots.append(v(p.x, p.y))
	var tries := 0
	while tree_spots.size() < 40 and tries < 500:
		tries += 1
		var c := Vector2i(rng.randi_range(5, W - 4), rng.randi_range(6, H - 3))
		if village_rect.has_point(c) or SNEAK_YARD.grow(1).has_point(c) or SMALL_HOUSE.grow(2).has_point(c) or ground.get_cell_atlas_coords(c) == DIRT or walls.get_cell_source_id(c) != -1:
			continue
		tree_spots.append(Vector2(c) + Vector2(0.5, 1.0))
	for i in tree_spots.size():
		_prop(world, root, "Tree%d" % (i + 1), ColorProp.Shape.TREE, tree_spots[i], Vector2(64, 96), Color(0.36, 0.23, 0.15), Color(0.27, 0.42, 0.22), Vector2(16, 10), "")

	# ---------------- 테오, 시작 자리, 카메라
	var start := Marker2D.new()
	start.name = "PlayerStart"
	start.position = v(30, 20) * T
	root.add_child(start)
	start.owner = root

	var player: Node2D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	player.name = "Player"
	player.position = start.position
	world.add_child(player)
	player.owner = root

	var cam: Camera2D = (load("res://scenes/camera/follow_camera.tscn") as PackedScene).instantiate()
	cam.name = "FollowCamera"
	root.add_child(cam)
	cam.owner = root
	cam.set("target", player)
	cam.set("bounds_layer", ground)

	# 화면 표시 (1-9b): 왼쪽 위 테오의 상태
	var hud: Node = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	hud.owner = root

	# 연습용 허수아비 (1-4): 시작 자리 오른쪽에 하나, 조금 더 가서 셋 (여럿 맞히기 시험)
	var scarecrow_scene := load("res://scenes/props/scarecrow.tscn") as PackedScene
	var spots := [Vector2(110, 0), Vector2(270, -40), Vector2(300, 5), Vector2(270, 50)]
	for i in spots.size():
		var s: Node2D = scarecrow_scene.instantiate()
		s.name = "Scarecrow%d" % (i + 1)
		s.position = start.position + spots[i]
		world.add_child(s)
		s.owner = root

	# 농부 망자 셋 (1-5): 묘지 땅(41~54, 27~36칸) 안
	var undead_scene := load("res://scenes/undead/undead.tscn") as PackedScene
	var undead_spots := [v(44, 30), v(49, 34), v(52, 29), v(35.5, 25)]  # 넷째 = 숨기 연습 마당
	for i in undead_spots.size():
		var u: Node2D = undead_scene.instantiate()
		u.name = "Undead%d" % (i + 1)
		u.position = undead_spots[i] * 32.0
		world.add_child(u)
		u.owner = root
	_make_sneak_yard(root, world, undead_scene)
	_make_small_house(root, world, ground, walls)
	return root


## 잠입 연습 마당 (1-12-1 5단계): 왼쪽 출발 → 오른쪽 깃발. 가운데를 망자 셋이 순찰하고, 사이사이 숨을 곳.
## 좌표는 칸 단위 (× 32 = 픽셀)
func _make_sneak_yard(root: Node2D, world: Node2D, undead_scene: PackedScene) -> void:
	var course := SneakCourse.new()
	course.name = "SneakCourse"
	course.position = Vector2(96, 44) * T
	course.start_rect = Rect2(0, 0, 3 * T, 6 * T)       # 칸 96~98, 44~49
	course.goal_rect = Rect2(17 * T, 0, 3 * T, 6 * T)   # 칸 113~115, 44~49
	root.add_child(course)
	root.move_child(course, world.get_index())  # 바닥 위, World(캐릭터·소품) 아래
	course.owner = root
	# 소리 나는 바닥 (noise_m.floor): [종류, 왼쪽 위 칸, 크기(칸)]. 칸 4개 중 1개쯤은 비워 골라 밟게 한다
	var floors := [
		["twigs", Vector2i(101, 48), Vector2i(2, 6)],      # 낮은 담 뒤 → 수풀 사이 (왼쪽 순찰 길)
		["puddle", Vector2i(99, 42), Vector2i(2, 3)],      # 출발 위쪽
		["crockery", Vector2i(104, 41), Vector2i(2, 3)],   # 통 → 돌기둥 사이
		["gravel", Vector2i(108, 46), Vector2i(2, 3)],     # 짚더미 오른쪽
		["glass", Vector2i(104, 53), Vector2i(2, 2)],      # 수풀 아래 → 돌기둥
		["bottles", Vector2i(112, 50), Vector2i(2, 3)],    # 깃발 앞 낮은 담 아래
	]
	for i in floors.size():
		var nf := NoisyFloor.new()
		nf.name = "SneakFloor%d" % (i + 1)
		nf.floor_type = floors[i][0]
		nf.position = Vector2(floors[i][1]) * T
		var list: Array[Vector2i] = []
		for x in floors[i][2].x:
			for y in floors[i][2].y:
				if (x + y * 3 + i) % 4 != 0:   # 빈 자리 남기기
					list.append(Vector2i(x, y))
		nf.cells = list
		root.add_child(nf)
		root.move_child(nf, world.get_index())  # 바닥 위, 캐릭터·소품 아래
		nf.owner = root
	# 숨을 곳: [칸 자리, 모양, 숨는 방식, 몸 크기, 바닥 띠]
	var spots := [
		[Vector2(100.5, 47), HidingSpot.Look.LOW_WALL, "behind", Vector2(96, 22), Vector2(96, 12)],
		[Vector2(103, 43), HidingSpot.Look.BARREL, "behind", Vector2(32, 40), Vector2(28, 14)],
		[Vector2(103.5, 51.5), HidingSpot.Look.BUSH, "behind", Vector2(56, 36), Vector2(48, 16)],
		[Vector2(106.5, 47.5), HidingSpot.Look.HAYSTACK, "inside", Vector2(60, 40), Vector2(56, 18)],
		[Vector2(109.5, 43.5), HidingSpot.Look.CRATE, "behind", Vector2(52, 34), Vector2(48, 16)],
		[Vector2(109, 52), HidingSpot.Look.BARREL, "behind", Vector2(32, 40), Vector2(28, 14)],
		[Vector2(111.5, 48), HidingSpot.Look.LOW_WALL, "behind", Vector2(96, 22), Vector2(96, 12)],
	]
	for i in spots.size():
		var hs := HidingSpot.new()
		hs.name = "SneakSpot%d" % (i + 1)
		hs.look = spots[i][1]
		hs.hide_kind = spots[i][2]
		hs.body_size = spots[i][3]
		hs.foot_size = spots[i][4]
		hs.position = spots[i][0] * T
		world.add_child(hs)
		hs.owner = root
	_prop(world, root, "SneakPillar1", ColorProp.Shape.PILLAR, Vector2(106.5, 42.5), Vector2(34, 84), Color(0.5, 0.5, 0.52), Color(0.62, 0.62, 0.64), Vector2(30, 16), "돌기둥 (큰 가림)")
	_prop(world, root, "SneakPillar2", ColorProp.Shape.PILLAR, Vector2(106.5, 53), Vector2(34, 84), Color(0.5, 0.5, 0.52), Color(0.62, 0.62, 0.64), Vector2(30, 16), "돌기둥 (큰 가림)")
	# 부딪히면 '쨍그랑'(1.5배) 하는 쇠 양동이·항아리 (noise_m.bump): 낮은 물건(6번 층), 앉으면 뒤에 가려짐
	var bucket := _prop(world, root, "SneakBucket", ColorProp.Shape.BUCKET, Vector2(99.5, 50.5), Vector2(22, 22), Color(0.55, 0.58, 0.62), Color(0.78, 0.8, 0.84), Vector2(20, 10), "쇠 양동이")
	bucket.material_kind = "bucket"
	bucket.collision_layer = 32
	var pot := _prop(world, root, "SneakPot", ColorProp.Shape.POT, Vector2(112.5, 44), Vector2(24, 28), Color(0.66, 0.4, 0.26), Color(0.5, 0.3, 0.2), Vector2(20, 10), "항아리")
	pot.material_kind = "pottery"
	pot.collision_layer = 32
	# 던질 돌 (G로 줍기 → 퀵슬롯 5번, T로 던져 망자를 꾀어냄): 출발 자리 근처
	for i in 3:
		var stone := StonePickup.new()
		stone.name = "SneakStone%d" % (i + 1)
		stone.position = Vector2(96.0 + i * 0.8, 52.5 + (i % 2) * 0.6) * T
		world.add_child(stone)
		stone.owner = root
	# 나뭇가지 두 곳(1~3개씩)과 천 한 장: G로 주워 가방에 → 시험용 F6으로 횃불 만들기 (나뭇가지 1 + 천 1 + 기름 1)
	var forage := [["branch", Vector2(94.5, 50.5)], ["branch", Vector2(93.5, 53.5)], ["cloth", Vector2(95.5, 54.5)]]
	for i in forage.size():
		var f := ForagePickup.new()
		f.item_id = forage[i][0]
		if f.item_id == "cloth":
			f.min_count = 1
			f.max_count = 1
		f.name = "Forage%d_%s" % [i + 1, f.item_id]
		f.position = forage[i][1] * T
		world.add_child(f)
		f.owner = root
	# 순찰하는 망자 셋: 왼쪽 세로 길, 가운데 네모 길, 오른쪽 세로 길 (서로 엇갈리게)
	var patrols := [
		[Vector2(101.5, 41), Vector2(101.5, 53.5)],
		[Vector2(104.5, 45), Vector2(108.5, 45), Vector2(108.5, 50), Vector2(104.5, 50)],
		[Vector2(110.5, 53.5), Vector2(110.5, 41)],
	]
	for i in patrols.size():
		var u: Node2D = undead_scene.instantiate()
		u.name = "SneakGuard%d" % (i + 1)
		var pts := PackedVector2Array()
		for c: Vector2 in patrols[i]:
			pts.append(c * T)
		u.position = pts[0]
		course.guard_routes.append(pts)  # 망자 스크립트는 이 도구에서 안 읽혀서, 게임 시작 때 마당이 나눠 준다
		u.add_to_group("sneak_guard", true)
		world.add_child(u)
		u.owner = root


## 칸을 비운다 (숲 걷어 내기)
func _fill_clear(layer: TileMapLayer, r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			layer.erase_cell(Vector2i(x, y))


## 둥근 숲 덩어리. 가운데 c, 반지름 r칸. 마을 칸과 흙길은 비켜 간다.
func _forest_clump(walls: TileMapLayer, ground: TileMapLayer, c: Vector2i, r: int, avoid: Rect2i) -> void:
	for y in range(c.y - r - 1, c.y + r + 2):
		for x in range(c.x - r - 1, c.x + r + 2):
			var p := Vector2i(x, y)
			if x < 3 or y < 4 or x > W - 3 or y > H - 3 or avoid.has_point(p):
				continue
			if ground.get_cell_atlas_coords(p) == DIRT:
				continue
			if Vector2(p - c).length() <= r + rng.randf_range(-0.8, 0.8):
				walls.set_cell(p, 0, FOREST)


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


## 문 닫히는 작은 집 (2026-12-16, light_slot.light_seen_by_los): 벽은 집 벽 칸(1번 층, 빛·시야를 막음).
## 앞(아래) 벽 가운데 = 여닫는 문(HouseDoor), 왼쪽 벽 가운데 = 창문(6번 층: 몸은 막고 빛은 새어 나감).
## 안에서 빛을 켜고 문을 닫으면 밖 망자는 못 본다. 문을 열거나 창문 쪽에서는 새어 나간다.
func _make_small_house(root: Node2D, world: Node2D, ground: TileMapLayer, walls: TileMapLayer) -> void:
	var r := SMALL_HOUSE
	_fill_clear(walls, r.grow(3))   # 둘레 숲 비움 (창문·문 밖에서 볼 수 있게)
	_fill_clear(walls, Rect2i(r.position.x - 8, r.position.y - 1, 8, r.size.y + 2))  # 창문 밖 마당
	_fill(ground, r, DIRT)   # 안 바닥 (임시: 흙)
	var door_x := r.position.x + r.size.x / 2
	var window_y := r.position.y + r.size.y / 2
	for x in range(r.position.x, r.end.x):
		walls.set_cell(Vector2i(x, r.position.y), 0, HOUSE_WALL)           # 뒷벽
		if x != door_x:
			walls.set_cell(Vector2i(x, r.end.y - 1), 0, HOUSE_WALL)      # 앞벽 (문 자리 비움)
	for y in range(r.position.y, r.end.y):
		if y != window_y:
			walls.set_cell(Vector2i(r.position.x, y), 0, HOUSE_WALL)     # 왼벽 (창문 자리 비움)
		walls.set_cell(Vector2i(r.end.x - 1, y), 0, HOUSE_WALL)          # 오른벽
	var door := HouseDoor.new()
	door.name = "HouseDoor"
	door.position = Vector2(door_x + 0.5, r.end.y) * T
	world.add_child(door)
	door.owner = root
	var win := _prop(world, root, "HouseWindow", ColorProp.Shape.BOX, Vector2(r.position.x + 0.5, window_y + 1), Vector2(30, 30), Color(0.35, 0.5, 0.65), Color(0.45, 0.32, 0.2), Vector2(32, 32), "창문")
	win.collision_layer = 32   # 몸은 막고 빛·시야(1번 층 검사)는 통과
