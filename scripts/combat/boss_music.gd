class_name BossMusic
extends Node
## 보스전 음악 (data/bgm.json scenes.boss). 보스 체력이 줄면 이음 곡(intro)을 한 번 튼 뒤 다음 단계 곡을 되풀이한다.
## start() = 시작, set_hp() = 보스 체력이 바뀔 때, stop() = 줄이며 끄기. 효과음이 아니라서 지하 울림(Underground 버스)을 거치지 않는다.

const GROUP := "boss_music"

var phase: int = -1

var _now: AudioStreamPlayer
var _phases: Array = []
var _db: float = -10.0


func _ready() -> void:
	add_to_group(GROUP)  # 켜져 있는 동안 장소·전투 음악은 비켜 준다 (PlaceMusic)
	process_mode = Node.PROCESS_MODE_ALWAYS  # 창을 열어 게임이 멈춰도 음악은 이어진다
	var rule: Dictionary = GameData.bgm.get("scenes", {}).get("boss", {})
	_phases = rule.get("phases", [])
	_db = float(rule.get("volume_db", -10)) + linear_to_db(maxf(0.0001, Settings.volume_music))


func is_on() -> bool:
	return phase >= 0


func start() -> void:
	if not is_on():
		_go(0)


func set_hp(left: float, full: float) -> void:
	if not is_on() or left <= 0.0:
		return
	var want := phase
	for i in range(phase + 1, _phases.size()):
		if left / maxf(1.0, full) < float(_phases[i].get("hp_below", 0.0)):
			want = i
	if want != phase:
		_go(want)


func stop(fade_s: float = 0.8) -> void:
	phase = -1
	_fade_out(fade_s)


func _go(i: int) -> void:
	phase = i
	_fade_out(0.4)
	var p: Dictionary = _phases[i]
	if p.has("intro"):
		_play(str(p["intro"]), false)
		var player := _now
		player.finished.connect(func():
			if _now == player:  # 그사이 꺼지거나 다음 단계로 넘어가지 않았으면
				player.queue_free()
				_play(str(p["file"]), true))
	else:
		_play(str(p["file"]), true)


func _play(file: String, loop: bool) -> void:
	var s := (load("res://assets/audio/music/bgm/" + file) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	s.loop = loop
	_now = AudioStreamPlayer.new()
	_now.stream = s
	_now.volume_db = _db
	add_child(_now)
	_now.play()


func _fade_out(seconds: float) -> void:
	if _now == null:
		return
	var old := _now
	_now = null
	var t := create_tween()
	t.tween_property(old, "volume_db", -60.0, seconds)
	t.tween_callback(old.queue_free)
