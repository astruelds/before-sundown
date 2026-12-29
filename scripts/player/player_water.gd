class_name PlayerWater
extends Node
## 물가에서 일어나는 일 (2026-12-29, data/player.json deep_water). 테오(Player)의 자식 노드 "Water".
## 물에 못 들어가게 막는 일은 여기서 하지 않는다: 물 타일(assets/tiles/test_tileset.tres 1번 묶음)의 충돌 모양이 막는다.
##   - 깊은 물 타일이 가까울수록, 상류(북쪽)일수록 물 흐르는 소리가 커진다 (sfx_cues.json water_flow)
##   - 처음 물가에 닿으면 테오가 한 번만 혼잣말한다 (dialogue.json bark_deep_water)
## 타일에 적어 둔 값 "water": deep = 깊은 물(막힘), shallow = 얕은 물(걸을 수 있음)

const CELL := 32.0
const FLAG := "deep_water_said"

var _player: Player
var _deep: PackedVector2Array = PackedVector2Array()   # 깊은 물 칸 가운데 (맵이 열릴 때 한 번 모은다)
var _ready_done: bool = false
var _left: float = 0.0
var _north: float = INF    # 물길의 북쪽 끝(상류)과 남쪽 끝(하류)
var _south: float = -INF
var _sound: AudioStreamPlayer2D
var _base_db: float = 0.0
var _spot: Node2D       # 가장 가까운 물 자리. 여기서 물소리가 난다


func _ready() -> void:
	_player = get_parent() as Player


static func _rule() -> Dictionary:
	return GameData.player.get("deep_water", {})


## 이 자리의 물 타일: "deep" / "shallow" / "" (물이 아님)
static func kind_at(tree: SceneTree, at: Vector2) -> String:
	for l in _layers(tree):
		var d := l.get_cell_tile_data(l.local_to_map(l.to_local(at)))
		var k := str(d.get_custom_data("water")) if d else ""
		if k != "":
			return k
	return ""


static func _layers(tree: SceneTree) -> Array[TileMapLayer]:
	var out: Array[TileMapLayer] = []
	if tree.current_scene:
		for n in tree.current_scene.get_children():
			var l := n as TileMapLayer
			if l and l.visible and l.tile_set and l.tile_set.get_custom_data_layer_by_name("water") >= 0:
				out.append(l)
	return out


func _collect() -> void:
	_ready_done = true
	for l in _layers(get_tree()):
		for c in l.get_used_cells():
			var d := l.get_cell_tile_data(c)
			if d and str(d.get_custom_data("water")) == "deep":
				var at := l.to_global(l.map_to_local(c))
				_deep.append(at)
				_north = minf(_north, at.y)
				_south = maxf(_south, at.y)


## 테오 발에서 가장 가까운 깊은 물 자리 (없으면 INF)
func nearest(at: Vector2) -> Vector2:
	var best := Vector2.INF
	var d := INF
	for c in _deep:
		var p := at.clamp(c - Vector2.ONE * CELL / 2.0, c + Vector2.ONE * CELL / 2.0)
		if p.distance_squared_to(at) < d:
			d = p.distance_squared_to(at)
			best = p
	return best


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = 0.15
	if not _ready_done and get_tree().current_scene:
		_collect()
	if _deep.is_empty():
		return
	var at := _player.global_position + Vector2(0, -5)  # 발 상자 가운데
	var p := nearest(at)
	if _spot == null:
		_spot = Node2D.new()
		_player.get_parent().add_child(_spot)
		_sound = SfxCue.loop_on(_spot, "water_flow", float(_rule().get("hear_m", 14)) * NoiseBus.METER, Ambience.bus())
		_base_db = _sound.volume_db if _sound else 0.0
		_spot.global_position = p
	_spot.global_position = _spot.global_position.lerp(p, 0.35)  # 가까운 물길이 바뀌어도 소리가 툭 튀지 않게
	if _sound:  # 물은 북쪽에서 남쪽으로 흐른다: 상류로 거슬러 갈수록 물살 소리가 세다
		var near := 1.0 - clampf(at.distance_to(p) / (float(_rule().get("near_m", 3)) * NoiseBus.METER), 0.0, 1.0)
		_sound.volume_db = _base_db + near * float(_rule().get("near_db", 0)) + float(_rule().get("downstream_db", 0)) * clampf((p.y - _north) / maxf(1.0, _south - _north), 0.0, 1.0)
	if not GameState.flags.get(FLAG, false) and at.distance_to(p) <= float(_rule().get("touch_m", 0.6)) * NoiseBus.METER \
			and not _player.is_locked_pose() and not _player.health.is_down():
		GameState.flags[FLAG] = true
		SpeechBubble.say(_player, "bark_deep_water")
