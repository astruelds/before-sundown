extends Node
## TimeManager — 게임 속 시간 (1-12). 낮 40분 ↔ 밤 30분, 두 가지뿐 (data/player.json time).
## - 시간은 _process의 delta(지난 프레임부터 흐른 초)를 더해서 잰다.
## - 대화·메뉴 창이 열리면 게임이 멈추고(get_tree().paused), 이 노드도 같이 멈춰 시간이 흐르지 않는다.
## - 하늘색: CanvasModulate(세상 전체 색에 곱하는 노드)로 바꾼다. HUD(CanvasLayer)는 그대로.
##   한 때가 끝나기 전 sky_transition_minutes(1분) 동안 다음 때의 색으로 넘어간다
##   (낮 → 붉은 노을 → 보라 밤 / 밤 → 푸른 새벽 → 낮).
## - 낮이 끝나기 dusk_warning_before_night_minutes(2분) 전에 dusk_warning 시그널 (종소리·테오 말풍선).
## - 시험용: F2를 누르고 있으면 시간이 fast_forward_mult배로 흐른다 (맥북은 fn+F2).
##          N을 누르면 낮 ↔ 밤이 바로 바뀐다. 둘 다 개발 중(디버그 빌드)에만 된다.

## 때가 바뀌었다 (밤이 되면 true)
signal phase_changed(is_night: bool)
## 낮이 끝나기 2분 전 (한 번)
signal dusk_warning
## 지금 틀 음악이 바뀌었다 (key = player.json time.music의 이름: day / day_last_2min / night / shelter)
## 아직 소리 파일을 틀지 않고 이름만 바꾼다. 나중에 음악 플레이어가 이 시그널을 듣는다
signal music_changed(key: String, track: String)

## 하늘색 (세상에 곱하는 색). 밤 시야 셰이더(1-12c)가 오면 다시 맞춘다
@export var day_color: Color = Color(1, 1, 1)
@export var night_color: Color = Color(0.42, 0.36, 0.62)
## 낮 → 밤 사이 노을색 / 밤 → 낮 사이 새벽색
@export var dusk_color: Color = Color(1.0, 0.68, 0.55)
@export var dawn_color: Color = Color(0.62, 0.72, 0.95)
## F2를 누르고 있을 때 시간 배속 (60 = 1초에 게임 1분)
@export var fast_forward_mult: float = 60.0

var elapsed_s: float = 0.0   # 지금 때가 시작된 뒤 흐른 초
var _warned: bool = false
var _modulate: CanvasModulate
var music_key: String = ""   # 지금 음악 이름 (music_changed)
var _music_check: float = 0.0


func _ready() -> void:
	_modulate = CanvasModulate.new()
	add_child(_modulate)
	_apply_sky()
	dusk_warning.connect(_ring_bell)


## 지금 하늘색 (세상에 곱해진 색). 밤 시야가 달빛 밝기를 맞출 때 쓴다
func sky_color() -> Color:
	return _modulate.color if _modulate else Color.WHITE


func is_night() -> bool:
	return GameState.is_night


## 지금 때의 길이 (초)
func phase_length_s() -> float:
	var t: Dictionary = GameData.player.get("time", {})
	var minutes := float(t.get("night_minutes", 30)) if GameState.is_night else float(t.get("day_minutes", 40))
	return minutes * 60.0


func remaining_s() -> float:
	return maxf(0.0, phase_length_s() - elapsed_s)


## 지금 때가 얼마나 지났나 (0 = 막 시작, 1 = 끝). 시간 표시(1-12b)가 해·달 위치에 쓴다
func progress() -> float:
	return clampf(elapsed_s / phase_length_s(), 0.0, 1.0)


func _process(delta: float) -> void:
	var debug := OS.is_debug_build()
	if debug and Input.is_action_just_pressed("debug_time_toggle"):
		start_phase(not GameState.is_night)
	var mult := fast_forward_mult if debug and Input.is_action_pressed("debug_time_fast") else 1.0
	# 패링 슬로우(Engine.time_scale)와 상관없이 실제 시간으로 흐른다
	elapsed_s += TimeFx.real_delta(delta) * mult
	var t: Dictionary = GameData.player.get("time", {})
	if not GameState.is_night and not _warned and remaining_s() <= float(t.get("dusk_warning_before_night_minutes", 2)) * 60.0:
		_warned = true
		dusk_warning.emit()
	if elapsed_s >= phase_length_s():
		start_phase(not GameState.is_night)
	_apply_sky()
	_music_check -= delta
	if _music_check <= 0.0:
		_music_check = 0.5  # 쉼터 안인지는 0.5초마다 본다
		_update_music()


## 음악 고르기: 쉼터 십자가 반경 안 → shelter, 밤 → night, 낮 끝 2분 → day_last_2min, 그 밖 → day
func _update_music() -> void:
	var t: Dictionary = GameData.player.get("time", {})
	var key := "day"
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and ShelterCross.find_at(get_tree(), player.global_position) != null:
		key = "shelter"
	elif GameState.is_night:
		key = "night"
	elif remaining_s() <= float(t.get("dusk_warning_before_night_minutes", 2)) * 60.0:
		key = "day_last_2min"
	if key == music_key:
		return
	music_key = key
	var track := str(t.get("music", {}).get(key, key))
	print("음악: %s (%s)" % [key, track])
	music_changed.emit(key, track)


## 새 때를 처음부터 시작한다. 밤 → 낮이면 날짜가 하루 넘어간다
func start_phase(night: bool) -> void:
	if GameState.is_night and not night:
		GameState.day += 1
	GameState.is_night = night
	elapsed_s = 0.0
	_warned = false
	_apply_sky()
	print("시간: %d일째 %s" % [GameState.day, "밤" if night else "낮"])
	phase_changed.emit(night)


## 지금 때의 남은 시간을 정한다 (이야기 장면용: 노을에서 시작하거나 해를 빨리 지게 할 때). 종소리·말풍선은 울리지 않는다
func set_remaining(s: float) -> void:
	elapsed_s = phase_length_s() - s
	_warned = true
	_apply_sky()


## 쉼터에서 자기 (player.json time.shelter_rest_options): 밤이면 다음 날 아침, 낮이면 밤까지
func rest_at_shelter() -> void:
	start_phase(not GameState.is_night)


func _apply_sky() -> void:
	if _modulate == null:
		return
	var here := night_color if GameState.is_night else day_color
	var next := day_color if GameState.is_night else night_color
	var middle := dawn_color if GameState.is_night else dusk_color
	var blend_s := float(GameData.player.get("time", {}).get("sky_transition_minutes", 1)) * 60.0
	var left := remaining_s()
	if left >= blend_s:
		_modulate.color = here
		return
	# 마지막 1분: 앞 절반은 지금 색 → 사이 색, 뒤 절반은 사이 색 → 다음 색
	var k := 1.0 - left / blend_s
	if k < 0.5:
		_modulate.color = here.lerp(middle, k * 2.0)
	else:
		_modulate.color = middle.lerp(next, (k - 0.5) * 2.0)


static var _bell: AudioStreamWAV


## 해 질 녘 교회 종 (임시): 종소리 파일이 아직 없어 코드로 만든다.
## 낮은 음(330Hz)에 맞지 않는 배음(2.76배, 5.4배)을 섞고 천천히 줄어들게 → '댕—'. 두 번 친다
func _ring_bell() -> void:
	if _bell == null:
		var rate := 22050
		var strike := 1.1  # 한 번 치는 사이 (초)
		var n := int(rate * (strike + 2.2))
		var bytes := PackedByteArray()
		bytes.resize(n * 2)
		for i in n:
			var v := 0.0
			for hit in 2:
				var t := float(i) / rate - hit * strike
				if t >= 0.0:
					v += (0.55 * sin(TAU * 330.0 * t) + 0.25 * sin(TAU * 330.0 * 2.76 * t) * exp(-t * 3.0) \
						+ 0.12 * sin(TAU * 330.0 * 5.4 * t) * exp(-t * 6.0)) * exp(-t * 1.6) * 0.45
			bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
		_bell = AudioStreamWAV.new()
		_bell.format = AudioStreamWAV.FORMAT_16_BITS
		_bell.mix_rate = rate
		_bell.data = bytes
	var p := AudioStreamPlayer.new()
	p.stream = _bell
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	print("시간: 해 질 녘 종소리 (낮이 끝나기 2분 전)")
