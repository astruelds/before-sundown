@tool
class_name WaterFall
extends Node2D
## 벽에서 떨어지는 작은 폭포 (9장 수로, 임시 그림). 위치 = 물이 떨어져 닿는 자리 가운데.
## bars 켬 = 모래받이 북쪽의 쇠창살 물막이, 끔 = 모래받이 배수구로 빠진 물이 미로 물길로 나오는 어귀.

@export var size: Vector2 = Vector2(128, 72):
	set(v): size = v; queue_redraw()
@export var bars: bool = true:
	set(v): bars = v; queue_redraw()
## 폭포 소리가 들리는 거리 (미터)
@export var hear_m: float = 22.0

## 맵이 더하는 소리 크기 (보스전에는 음악 밑으로 줄고, 물이 차오르면 커진다)
var extra_db: float = 0.0

var _sound: AudioStreamPlayer2D
var _base_db: float = 0.0
var _t: float = 0.0
var _left: float = 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		_sound = SfxCue.loop_on(self, "water_fall", hear_m * NoiseBus.METER, Ambience.bus())
		_base_db = _sound.volume_db if _sound else 0.0


func _process(delta: float) -> void:
	_t += delta
	if _sound:
		_sound.volume_db = _base_db + extra_db
	_left -= delta
	if _left <= 0.0:
		_left = 0.08
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var mouth := Rect2(-w / 2.0, -h, w, h * 0.42)
	draw_rect(mouth.grow(5), Color(0.36, 0.35, 0.36))
	draw_rect(mouth, Color(0.03, 0.05, 0.08))
	# 떨어지는 물: 아래로 흘러내리는 줄무늬
	var top := -h * 0.72
	draw_rect(Rect2(-w / 2.0 + 3, top, w - 6, -top), Color(0.16, 0.34, 0.44, 0.92))
	for i in int(w / 6.0):
		var x := -w / 2.0 + 5.0 + i * 6.0
		var n := 10.0 + fmod(i * 7.3, 14.0)
		var y := top + fmod(_t * 110.0 + i * 23.7, -top)
		draw_line(Vector2(x, y), Vector2(x, minf(y + n, 0.0)), Color(0.62, 0.8, 0.85, 0.75) if i % 3 == 0 else Color(0.34, 0.56, 0.66, 0.7), 2.0)
	if bars:
		for i in int(w / 14.0) + 1:
			var x := -w / 2.0 + i * 14.0
			draw_line(Vector2(x, -h - 3), Vector2(x, -h * 0.58), Color(0.42, 0.43, 0.47), 3.0)
		draw_line(Vector2(-w / 2.0, -h * 0.8), Vector2(w / 2.0, -h * 0.8), Color(0.32, 0.33, 0.37), 3.0)
	# 물거품
	for i in int(w / 9.0):
		var x := -w / 2.0 + 6.0 + i * 9.0
		draw_circle(Vector2(x, 1.0 + 3.0 * sin(_t * 7.0 + i * 1.9)), 4.0 + 1.5 * sin(_t * 5.0 + i), Color(0.78, 0.88, 0.9, 0.55))
