class_name Ambience
extends Node
## 주변 소리 (data/sfx_cues.json ambience): 장소 종류 × 낮/밤마다 되풀이하는 소리(loops)와 가끔 한 번씩 나는 소리(shots)를 아주 작게 깐다.
##   - 한 번씩 나는 소리는 정해진 사이(every)에서 무작위 간격, 무작위 높낮이, 테오 둘레 아무 방향에서
##   - 망자가 가까우면 -6dB로 숨을 죽이고, 먼 신음·긁는 소리가 드물게 섞인다
##   - 동굴·던전·수로(reverb)에서는 효과음과 주변 소리가 모두 Underground 버스(울림)를 거친다
##   - 크기는 오디오 버스 "Ambience"(땅 위)·"AmbienceDeep"(땅 밑) 하나로 조절: 설정의 '주변 소리 크기' + 망자가 가까울 때
## TimeManager가 자식으로 하나 만든다. 맵이 바뀌면 스스로 알아챈다.

const BUSES: Array[StringName] = [&"Ambience", &"AmbienceDeep"]

var place: String = ""          # 지금 장소 종류 (field, forest, village, city, river, cave, swamp, keep)
var night: bool = false
var undead_near: bool = false

var music: PlaceMusic
var _loops: Array[AudioStreamPlayer] = []
var _shots: Array[Dictionary] = []   # {cue, every, left}
var _near_left: float = 0.0
var _look: float = 0.0
var _duck_db: float = 0.0


func _init(place_music: PlaceMusic) -> void:
	name = "Ambience"
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = place_music


## 지금 주변 소리가 거쳐 갈 버스 (물길·폭포처럼 자리가 있는 되풀이 소리도 이것을 쓴다)
static func bus() -> StringName:
	return &"AmbienceDeep" if SfxCue.bus == &"Underground" else &"Ambience"


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	for n in get_tree().root.get_children():  # 편집기에서 장면 하나만 실행하면 맵이 먼저 들어와 있다
		_on_node_added(n)


## 새 맵이 나무에 들어오는 순간 (자식들의 _ready보다 먼저라 모닥불·폭포 소리도 맞는 버스를 고른다)
func _on_node_added(n: Node) -> void:
	if n.get_parent() != get_tree().root or not n.scene_file_path.begins_with("res://scenes/"):
		return
	var id := n.scene_file_path.get_file().get_basename()
	place = str(_data().get("maps", {}).get(id, ""))
	SfxCue.underground(bool(_data().get("places", {}).get(place, {}).get("reverb", false)))
	_switch()
	music.arrive(n.scene_file_path)


func _process(delta: float) -> void:
	if GameState.is_night != night:
		_switch()
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		undead_near = _is_undead_near()
	_duck_db = move_toward(_duck_db, float(_rule("near_db", -6)) if undead_near else 0.0, delta * float(_rule("duck_db_per_s", 6)))
	for b in BUSES:
		var i := AudioServer.get_bus_index(b)
		AudioServer.set_bus_mute(i, Settings.ambience_volume <= 0.0)
		AudioServer.set_bus_volume_db(i, _duck_db + linear_to_db(maxf(0.001, Settings.ambience_volume)))
	if get_tree().paused:
		return
	for s in _shots:
		s["left"] -= delta
		if s["left"] <= 0.0:
			s["left"] = _gap(s["every"])
			_shoot(str(s["cue"]))
	if undead_near and place != "":
		_near_left -= delta
		if _near_left <= 0.0:
			_near_left = _gap(_rule("near_every", [20, 45]))
			_shoot(str((_rule("near_cues", ["amb_far_groan"]) as Array).pick_random()))


# ---------------------------------------------------------------- 장소·낮밤 바꾸기

func _switch() -> void:
	night = GameState.is_night
	for p in _loops:
		var t := p.create_tween()
		t.tween_property(p, "volume_linear", 0.0, 2.0)
		t.tween_callback(p.queue_free)
	_loops.clear()
	_shots.clear()
	_near_left = _gap(_rule("near_every", [20, 45]))
	var here: Dictionary = _data().get("places", {}).get(place, {})
	var set_now: Dictionary = here.get("night", here.get("day", {})) if night else here.get("day", {})
	for cue: String in set_now.get("loops", []):
		_loop(cue)
	for s: Dictionary in set_now.get("shots", []):
		_shots.append({"cue": s["cue"], "every": s["every"], "left": _gap(s["every"]) * randf_range(0.3, 1.0)})


func _loop(cue: String) -> void:
	var p := SfxCue.loop_flat(self, cue, bus())
	if p == null:
		return
	var loud := p.volume_linear
	p.volume_linear = 0.0
	p.create_tween().tween_property(p, "volume_linear", loud, 2.0)
	_loops.append(p)


## 테오 둘레 아무 방향, shot_m 떨어진 곳에서 한 번
func _shoot(cue: String) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var far: Array = _rule("shot_m", [5, 11])
	var at := player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(float(far[0]), float(far[1])) * NoiseBus.METER
	SfxCue.play(self, at, cue, 0.0, bus())


## 쓰러지지 않은 망자가 가까이 있나 (짐승·사람은 아니다)
func _is_undead_near() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return false
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and u.is_undead() and u.state != HitBody.State.DEAD and u.is_visible_in_tree() \
				and u.global_position.distance_to(player.global_position) <= float(_rule("near_m", 8)) * NoiseBus.METER:
			return true
	return false


func _gap(span: Array) -> float:
	return randf_range(float(span[0]), float(span[1]))


func _rule(key: String, fallback: Variant) -> Variant:
	return _data().get("rules", {}).get(key, fallback)


func _data() -> Dictionary:
	return GameData.sfx_cues.get("ambience", {})
