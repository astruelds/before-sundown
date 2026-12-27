class_name BridgeFlood
extends CanvasLayer
## 1부 끝 장면: 오크링의 나무다리가 불어난 개울에 떠내려간다 (progression.json part_close "5").
## 화면 전체에 그리는 짧은 그림 장면 (임시 그림. 진짜 그림이 생기면 _paint만 바꾼다). 끝나면 finished를 보내고 사라진다.
## 다 지나가기 전에 G·Enter를 누르면 끝으로 넘어간다.

signal finished

const PLANKS := 9

## 다리가 버티는 시간, 부서져 떠내려가는 시간, 빈 개울을 보여 주는 시간 (초)
@export var hold_s: float = 1.6
@export var drift_s: float = 2.6
@export var after_s: float = 1.8

var _t: float = 0.0
var _broke: bool = false
var _ending: bool = false
var _canvas: Control
var _caption: Label
var _fade: ScreenFade


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	get_tree().set_meta("pause_hold", true)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	_caption = Label.new()
	_caption.text = tr("PART1_BRIDGE")
	_caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.position = Vector2(0, 950)
	_caption.size = Vector2(1920, 60)
	_caption.modulate.a = 0.0
	_caption.add_theme_font_size_override("font_size", 34)
	_caption.add_theme_color_override("font_color", Color(1, 0.96, 0.9))
	_caption.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	_caption.add_theme_constant_override("outline_size", 8)
	add_child(_caption)
	_fade = ScreenFade.new()
	_fade.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fade)
	_fade.cover()
	_fade.to(0.0)


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()
	if _t >= hold_s and not _broke:
		_broke = true
		SfxCue.play_flat(self, "bridge_break")
	_caption.modulate.a = clampf((_t - hold_s - 0.6) / 0.5, 0.0, 1.0)
	if not _ending and (_t >= hold_s + drift_s + after_s or (_t > 0.8 and Input.is_action_just_pressed("interact"))):
		_end()


func _end() -> void:
	_ending = true
	await _fade.to(1.0)
	get_tree().set_meta("pause_hold", false)
	get_tree().paused = false
	finished.emit()
	queue_free()


## 위에서 비스듬히 본 개울(위 → 아래로 흐름)과 가로 다리
func _paint() -> void:
	var c := _canvas
	c.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.36, 0.44, 0.24))
	c.draw_rect(Rect2(0, 480, 1920, 120), Color(0.6, 0.46, 0.31))  # 마을 큰길
	var x0 := 700.0
	var x1 := 1220.0  # 불어난 개울
	c.draw_rect(Rect2(x0 - 24, 0, x1 - x0 + 48, 1080), Color(0.3, 0.27, 0.2))
	c.draw_rect(Rect2(x0, 0, x1 - x0, 1080), Color(0.27, 0.36, 0.42))
	for i in 34:  # 빠른 물살
		var y := fmod(i * 97.0 + _t * (520.0 + i % 5 * 60.0), 1180.0) - 60.0
		var x := x0 + 26.0 + fmod(i * 151.0, x1 - x0 - 110.0)
		c.draw_line(Vector2(x, y), Vector2(x + 10, y + 46.0), Color(0.75, 0.84, 0.88, 0.5), 5.0)
		c.draw_line(Vector2(x + 34, y + 14), Vector2(x + 38, y + 40.0), Color(0.6, 0.72, 0.78, 0.5), 4.0)
	# 다리: 버티는 동안 부르르 떨다가 가운데부터 뜯겨 떠내려간다
	var w := (x1 - x0 + 60.0) / PLANKS
	for i in PLANKS:
		var base := Vector2(x0 - 30.0 + w * (i + 0.5), 540.0)
		var late := absf(i - PLANKS / 2.0 + 0.5) * 0.14
		var k := maxf(0.0, _t - hold_s - late)
		var shake := sin(_t * 46.0 + i) * 3.0 * clampf(_t / hold_s, 0.0, 1.0) if k <= 0.0 else 0.0
		var at := base + Vector2(sin(i * 2.4) * 60.0 * k, 360.0 * k * k + 60.0 * k + shake)
		if at.y > 1200.0:
			continue
		c.draw_set_transform(at, sin(i * 5.1) * k * 1.1)
		c.draw_rect(Rect2(-w / 2 + 2, -66, w - 4, 132), Color(0.2, 0.13, 0.08))
		c.draw_rect(Rect2(-w / 2 + 6, -62, w - 12, 124), Color(0.52, 0.37, 0.23))
		for ry: float in [-58.0, 46.0]:
			c.draw_rect(Rect2(-w / 2, ry, w, 12), Color(0.4, 0.27, 0.16))
	c.draw_set_transform(Vector2.ZERO)
	for x: float in [x0 - 40.0, x1 + 40.0]:  # 양쪽에 남은 말뚝
		for y: float in [474.0, 594.0]:
			c.draw_rect(Rect2(x - 12, y - 40, 24, 56), Color(0.33, 0.22, 0.13))
