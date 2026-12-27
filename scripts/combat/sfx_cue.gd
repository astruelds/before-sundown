class_name SfxCue
extends RefCounted
## 효과음 묶음 틀기: data/sfx_cues.json의 cues에 적힌 순서와 간격(at, 초)대로 그 자리에서 소리를 낸다.
## 지금은 한 번 나는 소리(steps)만 튼다. 되풀이하는 소리(loop)는 아직 없다.


static func play(parent: Node2D, at: Vector2, cue: String) -> void:
	for s in _steps(cue):
		var p := AudioStreamPlayer2D.new()
		parent.add_child(p)
		p.global_position = at
		_start(p, s)


## 자리가 없는 소리 (화면을 덮는 그림 장면·창). 게임이 멈춰 있어도 parent가 움직이면 소리가 난다
static func play_flat(parent: Node, cue: String) -> void:
	for s in _steps(cue):
		var p := AudioStreamPlayer.new()
		parent.add_child(p)
		_start(p, s)


static func _steps(cue: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in GameData.sfx_cues.get("cues", {}).get(cue, {}).get("steps", []):
		if not s.get("loop", false) and ResourceLoader.exists(_path(s)):
			out.append(s)
	return out


static func _path(s: Dictionary) -> String:
	return "res://%s/%s" % [GameData.sfx_cues.get("base_dir", ""), s.get("sfx", "")]


## p = AudioStreamPlayer 또는 AudioStreamPlayer2D
static func _start(p: Node, s: Dictionary) -> void:
	p.set("stream", load(_path(s)))
	p.set("volume_db", float(s.get("volume_db", 0.0)))
	p.set("pitch_scale", float(s.get("pitch", 1.0)))
	p.connect("finished", p.queue_free)
	var wait := float(s.get("at", 0.0))
	if wait > 0.0:
		p.create_tween().tween_callback(p.call.bind("play")).set_delay(wait)
	else:
		p.call("play")
