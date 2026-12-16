class_name AwarenessIcons
extends CanvasLayer
## 망자 머리 위 알아챔 표시 (2026-12-16 바꿈, player.json hiding.awareness_icons). 보든 듣든 같은 순서:
##   감은 눈 (옅게, 투명도 50%) = 모름. 테오가 숨어 있거나 8m 안에 있을 때만 보인다 (화면이 어지럽지 않게)
##   흰 '?' 말풍선 = 소리를 들었거나 언뜻 봄 → 그쪽으로 다가와 두리번. 0.15초에 톡 튀어나오며 작은 소리
##   붉게 뜬 눈 = 알아차림, 추격 (1.5초 넘게 보임). 크게 튀어나오며 짧은 경고음 + 몸의 붉은 눈빛 (alerted_look)
##   놓치면 붉은 눈 → '?' → 감은 눈
## 화면 층(CanvasLayer) 6 = 밤 시야 셰이더(5) 위, HUD(10) 아래. 그래서 밤에 흑백·어둠 속에서도 색이 그대로 보인다.
## 세상 좌표 → 화면 좌표는 망자의 get_global_transform_with_canvas()로 바꾼다 (카메라가 움직여도 맞음).

## 눈 아이콘 크기 (화면 픽셀)
@export var icon_size: Vector2 = Vector2(26, 14)
## 붉은 눈 빛 반지름 (화면 픽셀)
@export var eye_glow_px: float = 3.0
## 감은 눈을 보여 주는 거리 (미터, 숨어 있지 않을 때)
@export var unaware_show_m: float = 8.0
## 감은 눈 투명도
@export var unaware_alpha: float = 0.5
## '?' 튀어나오는 시간 / 붉은 눈 튀어나오는 시간 (초)
@export var pop_q_s: float = 0.15
@export var pop_red_s: float = 0.22
## 표시 소리 크기 (dB). 여러 망자가 한꺼번에 바뀌어도 0.1초에 한 번만 낸다
@export var sound_db: float = -10.0

var _drawer: Node2D
var _prev: Dictionary = {}   # 망자 id → 지난 표시 ("closed" / "q" / "red")
var _pop: Dictionary = {}    # 망자 id → 튀어나온 뒤 지난 시간
var _sound_gap: float = 0.0
static var _blip: AudioStreamWAV
static var _alarm: AudioStreamWAV


func _ready() -> void:
	layer = 6
	_drawer = Node2D.new()
	_drawer.name = "Drawer"
	_drawer.draw.connect(_on_draw)
	add_child(_drawer)


func _process(delta: float) -> void:
	_sound_gap = maxf(0.0, _sound_gap - delta)
	for id in _pop:
		_pop[id] += delta
	# 표시가 바뀐 망자를 찾아 튀어나오기·소리
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u == null:
			continue
		var id := u.get_instance_id()
		var now := _mark(u)
		var before: String = _prev.get(id, "closed")
		if now != before:
			_prev[id] = now
			if (now == "q" and before == "closed") or now == "red":
				_pop[id] = 0.0
				_play(now == "red")
	_drawer.queue_redraw()


## 망자의 지금 표시: awareness() "" → 감은 눈, heard·suspicious → '?', alerted → 붉은 눈
func _mark(u: Undead) -> String:
	match u.awareness():
		"alerted":
			return "red"
		"heard", "suspicious":
			return "q"
	return "closed"


func _on_draw() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u == null or not u.is_visible_in_tree() or u.state != HitBody.State.STAND:
			continue
		var id := u.get_instance_id()
		var mark := _mark(u)
		var xf := u.get_global_transform_with_canvas()
		var c := xf * u.awareness_icon_offset()
		var k := _pop_scale(id, mark)
		match mark:
			"closed":
				if player == null:
					continue
				var near := u.global_position.distance_to(player.global_position) <= unaware_show_m * NoiseBus.METER
				if near or player.is_hidden():
					_draw_closed_eye(c)
			"q":
				_draw_question(c, k)
			"red":
				_draw_red_eye(c, k)
				for e: Vector2 in u.eye_offsets():
					var at := xf * e
					_drawer.draw_circle(at, eye_glow_px, Color(1.0, 0.15, 0.1, 0.35))  # 번진 빛
					_drawer.draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.2, 0.15))


## 튀어나오기 크기: 작게 → 조금 넘치게 → 1. '?'는 1.15배, 붉은 눈은 1.5배까지
func _pop_scale(id: int, mark: String) -> float:
	if not _pop.has(id) or mark == "closed":
		return 1.0
	var dur := pop_red_s if mark == "red" else pop_q_s
	var over := 1.5 if mark == "red" else 1.15
	var t: float = _pop[id] / dur
	if t >= 1.5:
		_pop.erase(id)
		return 1.0
	if t < 1.0:
		return lerpf(0.3, over, t)
	return lerpf(over, 1.0, (t - 1.0) / 0.5)


## 눈 모양의 위·아래 호 (가운데 c, 크기 배율 k)
func _eye_shape(c: Vector2, k: float) -> Array:
	var w := icon_size.x / 2.0 * k
	var h := icon_size.y / 2.0 * k
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		var x := lerpf(-w, w, t)
		var y := sin(t * PI) * h
		top.append(c + Vector2(x, -y))
		bottom.append(c + Vector2(x, y))
	return [top, bottom]


## 감은 눈: 아래로 굽은 선 하나 + 속눈썹 세 가닥, 옅게
func _draw_closed_eye(c: Vector2) -> void:
	var col := Color(0.92, 0.9, 0.85, unaware_alpha)
	var shade := Color(0.08, 0.04, 0.04, unaware_alpha)
	var bottom: PackedVector2Array = _eye_shape(c, 1.0)[1]
	_drawer.draw_polyline(bottom, shade, 4.0)
	_drawer.draw_polyline(bottom, col, 2.0)
	for x in [-6.0, 0.0, 6.0]:
		var base := c + Vector2(x, icon_size.y / 2.0 * sin((x / icon_size.x + 0.5) * PI))
		_drawer.draw_line(base, base + Vector2(x * 0.25, 4), col, 1.5)


## 흰 '?' 말풍선: 둥근 풍선 + 아래 꼬리 + 가운데 '?'
func _draw_question(c: Vector2, k: float) -> void:
	var r := 11.0 * k
	var outline := Color(0.08, 0.04, 0.04)
	var center := c + Vector2(0, -3 * k)
	_drawer.draw_colored_polygon(PackedVector2Array([center + Vector2(-4, r - 2), center + Vector2(4, r - 2), center + Vector2(-1, r + 6 * k)]), outline)
	_drawer.draw_circle(center, r + 1.5, outline)
	_drawer.draw_circle(center, r, Color.WHITE)
	_drawer.draw_colored_polygon(PackedVector2Array([center + Vector2(-3, r - 3), center + Vector2(3, r - 3), center + Vector2(-1, r + 4 * k)]), Color.WHITE)
	var font := ThemeDB.fallback_font
	var fs := int(round(16 * k))
	var size := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	_drawer.draw_string(font, center + Vector2(-size.x / 2.0, size.y * 0.32), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline)


## 붉게 뜬 눈: 아몬드 + 붉은 눈동자, 둘레 붉은 빛
func _draw_red_eye(c: Vector2, k: float) -> void:
	var shape := _eye_shape(c, k)
	var top: PackedVector2Array = shape[0]
	var bottom: PackedVector2Array = shape[1]
	var eye := top.duplicate()
	for i in range(bottom.size() - 2, 0, -1):
		eye.append(bottom[i])
	var outline := Color(0.08, 0.04, 0.04)
	_drawer.draw_circle(c, icon_size.x * 0.6 * k, Color(1.0, 0.1, 0.05, 0.18))
	_drawer.draw_colored_polygon(eye, Color(1.0, 0.92, 0.85))
	var h := icon_size.y / 2.0 * k
	_drawer.draw_circle(c, h * 0.85, Color(0.85, 0.1, 0.08))
	_drawer.draw_circle(c, h * 0.35, outline)
	_drawer.draw_polyline(top, outline, 2.0)
	_drawer.draw_polyline(bottom, outline, 2.0)


# ---------------------------------------------------------------- 소리 (임시: 코드로 만든 소리, 파일이 생기면 바꿔 끼운다)

func _play(alarm: bool) -> void:
	if _sound_gap > 0.0:
		return
	_sound_gap = 0.1
	if _blip == null:
		_blip = _tone([[880.0, 1320.0, 0.07]], 0.35)                         # '?': 짧게 올라가는 '뿅'
		_alarm = _tone([[520.0, 520.0, 0.07], [780.0, 780.0, 0.11]], 0.5)   # 붉은 눈: '띠-딩' 경고음
	var p := AudioStreamPlayer.new()
	p.stream = _alarm if alarm else _blip
	p.volume_db = sound_db + (2.0 if alarm else 0.0)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## [시작 Hz, 끝 Hz, 초] 조각들을 이어 붙인 짧은 소리
static func _tone(parts: Array, gain: float) -> AudioStreamWAV:
	var rate := 22050
	var bytes := PackedByteArray()
	var phase := 0.0
	for part in parts:
		var n := int(rate * float(part[2]))
		var start := bytes.size()
		bytes.resize(start + n * 2)
		for i in n:
			var t := float(i) / n
			var hz := lerpf(float(part[0]), float(part[1]), t)
			phase += TAU * hz / rate
			var env := minf(1.0, t * 20.0) * (1.0 - t)
			bytes.encode_s16(start + i * 2, int(clampf(sin(phase) * env * gain, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	return w
