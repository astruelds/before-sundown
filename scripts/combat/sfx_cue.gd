class_name SfxCue
extends RefCounted
## 효과음 묶음 틀기: data/sfx_cues.json의 cues에 적힌 순서와 간격(at, 초)대로 그 자리에서 소리를 낸다.
## 지금은 한 번 나는 소리(steps)만 튼다. 되풀이하는 소리(loop)는 아직 없다.


static func play(parent: Node2D, at: Vector2, cue: String) -> void:
	var all := GameData.sfx_cues
	for s: Dictionary in all.get("cues", {}).get(cue, {}).get("steps", []):
		var path := "res://%s/%s" % [all.get("base_dir", ""), s.get("sfx", "")]
		if s.get("loop", false) or not ResourceLoader.exists(path):
			continue
		var p := AudioStreamPlayer2D.new()
		p.stream = load(path)
		p.volume_db = float(s.get("volume_db", 0.0))
		p.pitch_scale = float(s.get("pitch", 1.0))
		parent.add_child(p)
		p.global_position = at
		p.finished.connect(p.queue_free)
		var wait := float(s.get("at", 0.0))
		if wait > 0.0:
			p.create_tween().tween_callback(p.play).set_delay(wait)
		else:
			p.play()
