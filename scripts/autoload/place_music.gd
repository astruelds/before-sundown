class_name PlaceMusic
extends Node
## 배경 음악 (docs/script_review.md "공통 규칙 — 배경 음악과 주변 소리", data/bgm.json rules·maps·scenes).
##   도착하면 2초에 걸쳐 들어와 한 곡을 한 번 틀고, 끝나기 4초 전부터 줄어든다. 그 뒤에는 주변 소리만.
##   다른 맵에 갔다 오거나 같은 곳에 5분 있으면 다시 한 번. 밤이 되거나 아침이 될 때, 쉼터에 들어설 때도 그 곡을 한 번.
##   적이 테오를 알아채면 전투 음악(보통·많은 적·엘리트 세 곡)이 1초 만에 들어오고, 싸움이 끝나면 3초 동안 줄어든다. 보스전 음악(BossMusic)이 있으면 그쪽에 맡긴다.
##   이야기 장면(StoryScene) 동안에는 음악을 줄인다.
## TimeManager가 자식으로 하나 만든다 (장면이 바뀌어도 남아 있다). 창이 떠서 게임이 멈춰도 음악은 이어진다.

## 이 무리에 든 노드가 있으면 이야기가 정한 큰 싸움이다 → combat_horde (수성전, 난전, 쫓기는 중)
const HORDE_GROUP := "horde_fight"
## 전투 곡의 크기 차례. 싸우는 도중에는 뒤쪽으로만 바뀐다 (곡이 왔다 갔다 하지 않게)
const BATTLES: Array[String] = ["combat", "combat_elite", "combat_horde"]

var battle_key: String = ""    # 지금 전투 곡 (BATTLES). "" = 싸움 아님
var scene_key: String = ""     # 지금 곡의 이름 (bgm.json scenes). "" = 음악 없음
var fighting: bool = false

var _map: Dictionary = {}
var _map_path: String = ""
var _here_s: float = 0.0       # 이 장소의 음악을 튼 뒤 흐른 시간
var _pending: bool = false     # 도착했지만 아직 못 틀었다 (이야기 장면·싸움 중)
var _was_night: bool = false
var _shelter_s: float = INF    # 쉼터 곡을 튼 뒤 흐른 시간
var _in_shelter: bool = false
var _calm_s: float = 0.0
var _look: float = 0.0
var _now: AudioStreamPlayer
var _battle: AudioStreamPlayer
var _ending: bool = false


func _ready() -> void:
	name = "PlaceMusic"
	process_mode = Node.PROCESS_MODE_ALWAYS


func rule(key: String, fallback: float) -> float:
	return float(GameData.bgm.get("rules", {}).get(key, fallback))


func is_playing() -> bool:
	return _now != null


## 맵에 들어왔다 (Ambience가 부른다). 쓰러져서 같은 맵을 다시 열었으면 새로 도착한 것으로 치지 않는다
func arrive(map_path: String) -> void:
	_drop_battle(0.0)
	_in_shelter = false
	if map_path == _map_path:
		return
	_map_path = map_path
	_map = GameData.bgm.get("maps", {}).get(map_path.get_file().get_basename(), {})
	_was_night = GameState.is_night
	_shelter_s = INF
	_pending = true


func _process(delta: float) -> void:
	if _map_path == "":
		return
	_here_s += delta
	_shelter_s += delta
	_fade_near_end()
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	var boss := get_tree().get_nodes_in_group(BossMusic.GROUP).any(func(b: BossMusic) -> bool: return b.is_on())
	_update_battle(boss)
	if boss or fighting:
		_stop_now(rule("combat_in_s", 1))  # 장소 음악은 비켜 준다
		return
	if _in_story():
		if _now and _here_s < 10.0:
			_pending = true  # 막 들어오던 음악은 장면이 끝난 뒤 다시
		_stop_now(rule("fade_in_s", 2))
		return
	_update_place()


## 어떤 곡을 언제 한 번 틀지
func _update_place() -> void:
	if GameState.is_night != _was_night:
		_was_night = GameState.is_night
		if _map.has("night"):
			_pending = true
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var inside := player != null and ShelterCross.find_at(get_tree(), player.global_position) != null
	if inside and not _in_shelter and not _map.is_empty() and _shelter_s >= rule("again_after_s", 300):
		_shelter_s = 0.0
		_pending = false
		_play("shelter")
	_in_shelter = inside
	if _pending or _here_s >= rule("again_after_s", 300):
		_pending = false
		_play(str(_map.get("night" if GameState.is_night and _map.has("night") else "day", "")))


func _play(key: String) -> void:
	_here_s = 0.0
	if key == scene_key and _now and not _ending:
		return  # 옆 맵으로 넘어가도 같은 곡이면 이어서 듣는다
	_stop_now(rule("fade_in_s", 2))
	if str(GameData.bgm.get("scenes", {}).get(key, {}).get("file", "")) == "":
		return
	scene_key = key
	_now = _start(key, false, rule("fade_in_s", 2))
	_now.finished.connect(_on_finished.bind(_now))


func _on_finished(p: AudioStreamPlayer) -> void:
	if p == _now:
		_now = null
		scene_key = ""
	p.queue_free()


func _fade_near_end() -> void:
	if _now == null or _ending or not _now.playing:
		return
	var left := _now.stream.get_length() - _now.get_playback_position()
	if left <= rule("fade_out_s", 4):
		_ending = true
		_now.create_tween().tween_property(_now, "volume_linear", 0.0, maxf(0.05, left))


func _stop_now(seconds: float) -> void:
	if _now:
		_fade_out(_now, seconds)
	_now = null
	_ending = false
	scene_key = ""


# ---------------------------------------------------------------- 싸움

func _update_battle(boss: bool) -> void:
	var want := "" if boss or str(_map.get("combat", "combat")) == "" else _pick_battle()
	_calm_s = 0.0 if want != "" else _calm_s + 0.25
	if want != "" and BATTLES.find(want) > BATTLES.find(battle_key):
		if _battle:
			_fade_out(_battle, rule("combat_in_s", 1))
		fighting = true
		battle_key = want
		_battle = _start(want, true, rule("combat_in_s", 1))
	elif fighting and (boss or _calm_s >= rule("combat_calm_s", 2)):
		_drop_battle(rule("combat_out_s", 3))


func _drop_battle(seconds: float) -> void:
	fighting = false
	battle_key = ""
	if _battle:
		_fade_out(_battle, seconds)
	_battle = null


## 지금 싸움에 맞는 전투 곡. 테오를 알아챈 적이 없으면 ""
func _pick_battle() -> String:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.health.is_down():
		return ""
	var count := 0
	var elite := false
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and u.is_visible_in_tree() and u.is_in_fight() \
				and u.global_position.distance_to(player.global_position) <= rule("combat_hear_m", 25) * NoiseBus.METER:
			count += 1
			elite = elite or u.rank == "elite"
	if count == 0:
		return ""
	if get_tree().get_first_node_in_group(HORDE_GROUP) != null:
		return "combat_horde"
	if elite:
		return "combat_elite"
	return "combat_horde" if count >= int(rule("horde_count", 4)) else "combat"


func _in_story() -> bool:
	return get_tree().get_first_node_in_group(StoryScene.GROUP) != null


# ---------------------------------------------------------------- 틀고 줄이기

func _start(key: String, loop: bool, fade_s: float) -> AudioStreamPlayer:
	var info: Dictionary = GameData.bgm["scenes"][key]
	var file := str(info["file"])
	var s := (load("res://assets/audio/music/bgm/" + file) as AudioStream).duplicate() as AudioStream
	s.set("loop", loop)
	if loop and info.has("loop_to_s"):
		# 되풀이 구간: loop_to_s에 닿으면 loop_from_s로 돌아간다. 엔진은 끝을 '박자 수'로만 받아서 1박 = 0.1초로 적는다
		s.set("loop_offset", float(info["loop_from_s"]))
		s.set("bpm", 600.0)
		s.set("beat_count", roundi(float(info["loop_to_s"]) * 10.0))
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_linear = 0.0
	add_child(p)
	p.play()
	var db := float(info.get("volume_db", rule("volume_db", -12)))
	p.create_tween().tween_property(p, "volume_linear", db_to_linear(db) * Settings.volume_music, fade_s)
	print("음악: %s (%s)" % [key, file])
	return p


func _fade_out(p: AudioStreamPlayer, seconds: float) -> void:
	var t := p.create_tween()
	t.tween_property(p, "volume_linear", 0.0, maxf(0.01, seconds))
	t.tween_callback(p.queue_free)
