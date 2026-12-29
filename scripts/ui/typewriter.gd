class_name Typewriter
extends RefCounted
## 글자를 한 자씩 찍어 주는 도구 (docs/script_review.md "공통 규칙 — 대화 표시"). 대화창과 말풍선이 함께 쓴다.
## 쓰는 법: var t := Typewriter.new("안녕.", "bram")  →  매 프레임 t.advance(delta)  →  Label.visible_characters = t.shown
## 숫자와 목소리는 data/sfx_cues.json의 typing (빠르기·쉬는 시간), typing.voices (사람마다 높낮이·빠르기).
## 모양(style): ""(보통) / "shout"(크게, 한 번에, 소리도 한 번 크게) / "whisper"(흐리고 작은 소리)

const SILENT := " \n\t.,!?…~·—-'\"“”‘’()[]:;*"
## 설정 "글자 속도 = 바로"의 값
const INSTANT := 99.0

var text: String
var shown: int = 0
var style: String

var _voice: Dictionary
var _left: float = 0.0
var _letters: int = 0
var _quiet: bool   # 화면 밖 사람의 말풍선: 소리 없이 찍는다


func _init(full: String, who: String, how: String = "", quiet: bool = false) -> void:
	text = full.replace("…", "...")  # 말줄임표의 점이 하나씩 찍히게
	style = how
	_quiet = quiet
	var voices: Dictionary = rules().get("voices", {})
	_voice = voices.get(who, voices.get("default", {}))
	if style == "shout" or Settings.text_speed >= INSTANT:
		_blip(true)
		shown = text.length()
	elif _voice.get("once", false):
		_blip(true)


static func rules() -> Dictionary:
	return SfxCue.data().get("typing", {})


func is_done() -> bool:
	return shown >= text.length()


## 남은 글자를 한 번에 다 보여 준다
func finish() -> void:
	shown = text.length()


func advance(delta: float) -> void:
	if is_done():
		return
	_left -= delta
	while _left <= 0.0 and not is_done():
		var ch := text[shown]
		shown += 1
		_left += _delay(ch)
		if not SILENT.contains(ch):
			if not _voice.get("once", false) and _letters % int(rules().get("blip_every", 3)) == 0:
				_blip(false)
			_letters += 1


## 이 글자를 찍고 다음 글자까지 쉬는 시간 (초)
func _delay(ch: String) -> float:
	var r := rules()
	var one := 1.0 / (float(r.get("chars_per_s", 30)) * float(_voice.get("speed", 1.0)))
	if ch == ".":
		var dots := (shown < text.length() and text[shown] == ".") or (shown > 1 and text[shown - 2] == ".")
		one = float(r.get("dot_s", 0.18)) if dots else float(r.get("stop_s", 0.28))
	elif ch in ["!", "?"]:
		one = float(r.get("stop_s", 0.28))
	elif ch == ",":
		one = float(r.get("comma_s", 0.14))
	return one / Settings.text_speed


func _blip(loud: bool) -> void:
	if _quiet or Settings.type_volume <= 0.0:
		return
	var file := "res://%s/%s" % [SfxCue.data().get("base_dir", ""), _voice.get("sfx", "ui/sfx_ui_text_blip.wav")]
	if not ResourceLoader.exists(file):
		return
	var db := float(_voice.get("volume_db", -14.0)) + linear_to_db(Settings.type_volume)
	if style == "shout":
		db += float(rules().get("shout_db", 8.0))
	elif style == "whisper":
		db += float(rules().get("whisper_db", -8.0))
	var p := AudioStreamPlayer.new()
	p.stream = load(file)
	p.bus = SfxCue.bus
	p.volume_db = db
	var wobble := 0.0 if loud else float(_voice.get("wobble", 0.05))
	p.pitch_scale = maxf(0.1, float(_voice.get("pitch", 1.0)) * randf_range(1.0 - wobble, 1.0 + wobble))
	p.finished.connect(p.queue_free)
	UiSfx.host().add_child(p)
	p.play()
