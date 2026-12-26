class_name ClickMoveFx
extends CanvasLayer
## 클릭 이동 표시 (player.json click_move.fx): 갈 수 있는 곳 = 동심원이 바깥으로 퍼지며 사라짐, 못 가는 곳 = 작은 ✕,
## 누르고 있는 동안 = 커서 아래 작은 원(못 가는 곳이면 작은 ✕).
## 밤 시야 셰이더(화면 층 5)보다 위 층에 그려 밤에도 보이고, 맵 좌표를 따라간다(follow_viewport).

var cursor: String = ""          # "" / "ok" / "no"
var cursor_at: Vector2 = Vector2.ZERO
var _marks: Array = []           # {at, t, kind}
var _canvas: Node2D


func _ready() -> void:
	layer = 6
	follow_viewport_enabled = true
	_canvas = Node2D.new()
	_canvas.draw.connect(_draw_marks)
	add_child(_canvas)


func _fx() -> Dictionary:
	return GameData.player.get("click_move", {}).get("fx", {})


func ring(at: Vector2) -> void:
	_marks.append({"at": at, "t": 0.0, "kind": "ring"})


func cross(at: Vector2) -> void:
	_marks.append({"at": at, "t": 0.0, "kind": "cross"})


func _process(delta: float) -> void:
	for m: Dictionary in _marks:
		m["t"] += delta / maxf(float(_fx().get("show_s", 0.4)), 0.01)
	_marks = _marks.filter(func(m: Dictionary) -> bool: return m["t"] < 1.0)
	_canvas.queue_redraw()


func _draw_marks() -> void:
	var big := float(_fx().get("ring_px", 26.0))
	var n := int(_fx().get("rings", 3))
	for m: Dictionary in _marks:
		var t: float = m["t"]
		if m["kind"] == "cross":
			_cross(m["at"], 6.0, 1.0 - t * t)
			continue
		for i in n:
			# 안쪽 원이 조금씩 늦게 따라 나온다
			var k := clampf(t * (1.0 + 0.25 * (n - 1)) - 0.25 * i, 0.0, 1.0)
			if k > 0.0 and k < 1.0:
				_ring(m["at"], big * k, (1.0 - k) * 0.95)
	if cursor == "ok":
		_ring(cursor_at, 6.0, 0.8)
	elif cursor == "no":
		_cross(cursor_at, 5.0, 0.8)


## 바닥에 누운 동그라미 (위아래 0.6배): 어두운 테 위에 밝은 선
func _ring(at: Vector2, r: float, alpha: float) -> void:
	_canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
	_canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.1, 0.08, 0.05, alpha * 0.5), 5.0)
	_canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.93, 0.7, alpha), 2.5)
	_canvas.draw_set_transform(Vector2.ZERO)


func _cross(at: Vector2, r: float, alpha: float) -> void:
	for d: Vector2 in [Vector2(r, r), Vector2(r, -r)]:
		_canvas.draw_line(at - d, at + d, Color(0.1, 0.05, 0.05, alpha * 0.6), 6.0)
		_canvas.draw_line(at - d, at + d, Color(1.0, 0.45, 0.38, alpha), 3.0)
