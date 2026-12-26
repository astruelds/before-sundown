class_name TimingBar
extends Control
## 타이밍 바 (4장, player.json timing_bar). 골프 게임처럼 바늘이 왼쪽에서 오른쪽으로 한 번 지나간다.
## 초록 칸(성공 구간)에 바늘이 있을 때 누르면 성공. 일찍·늦게 누르면 실패. 끝까지 안 누르면 늦음(실패),
## 단 skip_ok가 true인 바(지붕 재우기)는 안 누르면 아무 일도 없다 (다음 항아리를 기다림).
## 게임은 멈추지 않는다. 바가 떠 있는 동안 테오는 pose 자세로 묶인다(이동·공격·구르기 못 함, Player.LOCK_POSES).
## 부르는 법: TimingBar.find(get_tree()).start("ladder_lay", player, "lay", func(result, ratio): …)
##   result: "ok" / "miss" / "skip"

const GROUP := "timing_bar"

## 화면 가운데에서 아래로 얼마나 (픽셀)
@export var below_center: float = 150.0
## 결과 글자가 떠 있는 시간 (초)
@export var result_s: float = 0.8
## 멈춘 뒤 테오가 다시 움직일 수 있을 때까지 (초). 멈춘 그 클릭이 바로 공격이 되지 않게
@export var release_s: float = 0.25

var ratio: float = 0.0          # 바늘 자리 (0 → 1)
var _bar: Dictionary = {}
var _running: bool = false
var _keys: Array = []
var _hint: String = ""
var _player: Player
var _pose: String = ""
var _on_done: Callable
var _just_started: bool = false
var _result_left: float = 0.0
var _release_left: float = 0.0
var _result: String = ""


static func find(tree: SceneTree) -> TimingBar:
	return tree.get_first_node_in_group(GROUP) as TimingBar


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func is_running() -> bool:
	return _running


func start(bar_id: String, player: Player, pose: String, on_done: Callable) -> bool:
	var bar: Dictionary = GameData.player.get("timing_bar", {}).get("bars", {}).get(bar_id, {})
	if _running or bar.is_empty():
		return false
	_bar = bar
	_player = player
	_pose = pose
	_player.pose = pose
	_player.queue_redraw()
	_on_done = on_done
	_keys = bar.get("stop_keys", ["interact", "dodge", "attack"])
	_hint = tr(str(bar.get("hint", "")))
	ratio = 0.0
	_running = true
	_just_started = true
	_result = ""
	_result_left = 0.0
	_release_left = 0.0
	visible = true
	return true


## 성공 구간 [시작, 끝] (0~1)
func zone() -> Array:
	return _bar.get("zone", [0.4, 0.6])


## 맞거나 쓰러져 손을 놓쳤다: 실패로 끝낸다
func force_miss() -> void:
	if _running:
		_finish("miss")


func _physics_process(delta: float) -> void:
	if _running:
		if _just_started:
			_just_started = false  # 시작한 그 G가 바로 멈춤이 되지 않게
			return
		ratio = minf(1.0, ratio + delta / maxf(0.1, float(_bar.get("seconds", 1.5))))
		for a: String in _keys:
			if Input.is_action_just_pressed(a):
				var z := zone()
				_finish("ok" if ratio >= float(z[0]) and ratio <= float(z[1]) else "miss")
				break
		if _running and ratio >= 1.0:
			_finish("skip" if bool(_bar.get("skip_ok", false)) else "miss")
		queue_redraw()
		return
	if _release_left > 0.0:
		_release_left -= delta
		if _release_left <= 0.0:
			_release_player()
	if _result_left > 0.0:
		_result_left -= delta
		queue_redraw()
		if _result_left <= 0.0:
			visible = false


func _finish(result: String) -> void:
	_running = false
	_result = result
	_result_left = result_s if result != "skip" else 0.01
	_release_left = release_s
	print("타이밍 바: %s (바늘 %.2f, 구간 %s)" % [result, ratio, zone()])
	if _on_done.is_valid():
		_on_done.call(result, ratio)


func _release_player() -> void:
	if is_instance_valid(_player) and _player.pose == _pose:
		_player.pose = ""
		_player.queue_redraw()


func _draw() -> void:
	var size_arr: Array = GameData.player.get("timing_bar", {}).get("size_px", [360, 26])
	var bar_size := Vector2(float(size_arr[0]), float(size_arr[1]))
	var view := get_viewport_rect().size
	var at := Vector2((view.x - bar_size.x) / 2.0, view.y / 2.0 + below_center).round()
	var z := zone()
	var zone_rect := Rect2(at + Vector2(bar_size.x * float(z[0]), 0), Vector2(bar_size.x * (float(z[1]) - float(z[0])), bar_size.y))
	draw_rect(Rect2(at, bar_size).grow(4), Color8(20, 24, 44, 235))
	draw_rect(Rect2(at, bar_size), Color(0.32, 0.34, 0.42))
	draw_rect(zone_rect, Color(0.45, 0.8, 0.45))
	draw_rect(Rect2(at, bar_size).grow(4), Color(0.88, 0.75, 0.44), false, 2.0)
	var x := at.x + bar_size.x * ratio
	draw_rect(Rect2(x - 3, at.y - 8, 6, bar_size.y + 16), Color(0.1, 0.08, 0.06))
	draw_rect(Rect2(x - 2, at.y - 7, 4, bar_size.y + 14), Color(1, 0.95, 0.75))
	_text(tr(str(_bar.get("zone_label", ""))), Vector2(zone_rect.get_center().x, at.y - 16), 22, Color(0.7, 1.0, 0.7))
	if _running:
		_text("[%s] %s" % [PlayerInteract.key_text(_keys[0]) if _keys[0] != "attack" else tr("KEY_CLICK"), _hint],
			Vector2(view.x / 2.0, at.y + bar_size.y + 38), 24, Color.WHITE)
	elif _result == "ok":
		_text(tr(str(_bar.get("ok_text", "TIMING_OK"))), Vector2(view.x / 2.0, at.y + bar_size.y + 44), 34, Color(0.75, 1.0, 0.7))
	elif _result == "miss":
		_text(tr(str(_bar.get("miss_text", ""))), Vector2(view.x / 2.0, at.y + bar_size.y + 44), 40, Color(1.0, 0.5, 0.35))


## 가운데 맞춤 글자 (검은 테두리)
func _text(text: String, center: Vector2, size_px: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var p := center - Vector2(w / 2.0, 0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 6, Color(0, 0, 0, 0.9))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)
