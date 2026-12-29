class_name SfxCue
extends RefCounted
## 효과음 묶음 틀기: data/sfx_cues.json의 cues에 적힌 순서와 간격(at, 초)대로 그 자리에서 소리를 낸다.
## 한 번 나는 소리는 play·play_flat, 되풀이하는 소리(steps에 "loop": true)는 loop_on → 끝낼 때 stop_loop.
## - 묶음에 pitch_range [0.9, 1.1]이 있으면 틀 때마다 음 높이를 그 사이에서 골라 곱한다 (발소리·타격음이 똑같이 들리지 않게)
## - 묶음에 "pick_one": true가 있으면 steps 가운데 하나만 골라 튼다 (부엉이 1·2)
## - 같은 묶음이 SAME_CUE_MS 안에 또 불리면 한 번만 튼다 (여럿을 한꺼번에 맞혀도 소리가 겹쳐 커지지 않게)
## 시험 맵 만들기(script 모드)에서 쓰는 물건들도 부르므로 Autoload는 이름 대신 /root/에서 찾는다.

const SAME_CUE_MS := 40

## 새로 트는 효과음이 거쳐 갈 오디오 버스. 수로 같은 땅속에서는 "Underground"(울림)로 바꾼다 → underground()
static var bus: StringName = &"Master"
static var _last_ms: Dictionary = {}   # 묶음 이름 → 마지막으로 튼 때


## 땅속에 들어가고 나올 때 맵이 부른다: 그 뒤에 트는 효과음이 모두 울린다 / 원래대로
static func underground(on: bool) -> void:
	bus = &"Underground" if on and AudioServer.get_bus_index(&"Underground") >= 0 else &"Master"


## at 자리에서 튼다 (멀면 작게 들린다). 소리를 냈으면 true. volume_db = 이번만 더할 크기, on_bus = 다른 버스로 (주변 소리)
static func play(parent: Node, at: Vector2, cue: String, volume_db: float = 0.0, on_bus: StringName = &"") -> bool:
	if parent == null or not parent.is_inside_tree():
		return false
	var steps := _steps(cue)
	var pitch := _random_pitch(cue)
	for s in steps:
		var p := AudioStreamPlayer2D.new()
		parent.add_child(p)
		p.global_position = at
		_start(p, s, volume_db, pitch, on_bus)
	return not steps.is_empty()


## 자리가 없는 소리 (화면을 덮는 그림 장면·창). 게임이 멈춰 있어도 parent가 움직이면 소리가 난다
static func play_flat(parent: Node, cue: String) -> bool:
	if parent == null or not parent.is_inside_tree():
		return false
	var steps := _steps(cue)
	var pitch := _random_pitch(cue)
	for s in steps:
		var p := AudioStreamPlayer.new()
		parent.add_child(p)
		_start(p, s, 0.0, pitch)
	return not steps.is_empty()


## 되풀이하는 소리를 host에 붙인다 (모닥불·횃불·폭포). 돌려받은 노드를 stop_loop에 준다. hear_px보다 멀면 안 들린다
static func loop_on(host: Node2D, cue: String, hear_px: float = 480.0, on_bus: StringName = &"") -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.max_distance = hear_px
	return p if _start_loop(p, host, cue, on_bus) else null


## 자리 없이 화면 전체에 깔리는 되풀이 소리 (바람·풀벌레 같은 주변 소리)
static func loop_flat(host: Node, cue: String, on_bus: StringName = &"") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	return p if _start_loop(p, host, cue, on_bus) else null


## p = AudioStreamPlayer 또는 AudioStreamPlayer2D. 소리 파일이 없으면 p를 지우고 false
static func _start_loop(p: Node, host: Node, cue: String, on_bus: StringName) -> bool:
	for s: Dictionary in data().get("cues", {}).get(cue, {}).get("steps", []):
		if not s.get("loop", false) or not ResourceLoader.exists(_path(s)):
			continue
		var wav := (load(_path(s)) as AudioStreamWAV).duplicate() as AudioStreamWAV  # 원본은 그대로 두고 복사본만 되풀이로
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		p.set("stream", wav)
		p.set("bus", on_bus if on_bus != &"" else bus)
		p.set("volume_db", float(s.get("volume_db", 0.0)))
		p.set("pitch_scale", float(s.get("pitch", 1.0)) * randf_range(0.95, 1.05))
		host.add_child(p)
		p.call("play", randf() * wav.get_length())  # 불이 여럿이어도 똑같이 겹치지 않게 아무 데서나 시작
		return true
	p.free()
	return false


static func stop_loop(p: AudioStreamPlayer2D) -> void:
	if is_instance_valid(p):
		p.queue_free()


## data/sfx_cues.json 전체
static func data() -> Dictionary:
	var gd := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameData")
	return gd.get("sfx_cues") if gd else {}


static func _steps(cue: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(cue, -SAME_CUE_MS)) < SAME_CUE_MS:
		return out
	for s: Dictionary in data().get("cues", {}).get(cue, {}).get("steps", []):
		if not s.get("loop", false) and ResourceLoader.exists(_path(s)):
			out.append(s)
	if out.size() > 1 and data()["cues"][cue].get("pick_one", false):
		out = [out.pick_random()]
	if out.is_empty():
		push_warning("효과음 묶음이 없다: " + cue)
	else:
		_last_ms[cue] = now
	return out


static func _random_pitch(cue: String) -> float:
	var span: Array = data().get("cues", {}).get(cue, {}).get("pitch_range", [1.0, 1.0])
	return randf_range(float(span[0]), float(span[1]))


static func _path(s: Dictionary) -> String:
	return "res://%s/%s" % [data().get("base_dir", ""), s.get("sfx", "")]


## p = AudioStreamPlayer 또는 AudioStreamPlayer2D
static func _start(p: Node, s: Dictionary, volume_db: float, pitch: float, on_bus: StringName = &"") -> void:
	p.set("stream", load(_path(s)))
	p.set("bus", on_bus if on_bus != &"" else bus)
	p.set("volume_db", float(s.get("volume_db", 0.0)) + volume_db)
	p.set("pitch_scale", float(s.get("pitch", 1.0)) * pitch)
	p.connect("finished", p.queue_free)
	var wait := float(s.get("at", 0.0))
	if wait > 0.0:
		p.create_tween().tween_callback(p.call.bind("play")).set_delay(wait)
	else:
		p.call("play")
