class_name MapTravel
extends CanvasLayer
## 탈것 이동 장면 (docs/script_review.md "공통 규칙 — 탈것 이동 장면"). 대륙 지도 위로 배 또는 마차가 점선 길을 따라 4~6초 움직인다.
## 부르는 법: await MapTravel.play(get_tree(), "ferry_to_riven")  → 끝나면 화면이 까맣게 덮인 채 돌아온다. 그다음 SceneRouter.go_to.
## 아무 키나 누르면 건너뛴다. 들른 적 있는 곳은 이름이 보이고, 처음 가는 곳은 도착할 때 이름이 새겨진다.
## 길과 자리는 data/world_map.json. 지도 그림은 임시로 코드로 그린다 (그림이 생기면 _draw_map만 바꾼다).

const INK := Color(0.32, 0.23, 0.14)

var route: Dictionary = {}
var progress: float = 0.0      # 0~1
var arrived: float = -1.0      # 도착한 뒤 지난 시간 (이름 새기기)
var _skip: bool = false
var _t: float = 0.0
var _map: Control
var _hint: Label
var _path: PackedVector2Array = []
var _length: float = 0.0
var _new_place: bool = false


static func play(tree: SceneTree, id: String) -> void:
	var m := MapTravel.new()
	m.route = GameData.world_map.get("routes", {}).get(id, {})
	tree.current_scene.add_child(m)
	await m._run()


func _ready() -> void:
	layer = 48  # HUD 위, 까만 막(50) 아래
	process_mode = Node.PROCESS_MODE_ALWAYS
	_map = Control.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.draw.connect(_draw_map)
	add_child(_map)
	_hint = Label.new()
	_hint.text = "TRAVEL_SKIP"
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", INK)
	_hint.position = Vector2(1560, 1020)
	add_child(_hint)
	for p: Array in route.get("path", []):
		_path.append(Vector2(p[0], p[1]))
	for i in range(1, _path.size()):
		_length += _path[i].distance_to(_path[i - 1])
	var to: Dictionary = _place(str(route.get("to", "")))
	_new_place = not GameState.flags.has("seen_" + str(route.get("to", ""))) and GameState.chapter <= int(to.get("chapter", 0))


func _run() -> void:
	var tree := get_tree()
	tree.paused = true
	var fade := ScreenFade.new()
	fade.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fade)
	fade.cover()
	await fade.to(0.0)
	var boat := str(route.get("kind", "")) == "boat"
	var secs := clampf(float(route.get("seconds", 5.0)), 4.0, 6.0)
	var beat := 0.0
	while progress < 1.0 and not _skip:
		var d := _map.get_process_delta_time()
		progress = minf(1.0, progress + d / secs)
		beat -= d
		if beat <= 0.0:
			beat = 1.1 if boat else 0.55
			UiSfx.play("travel_boat" if boat else "travel_carriage")
		await tree.process_frame
	progress = 1.0
	arrived = 0.0
	if _new_place and not _skip:
		UiSfx.play("travel_engrave")
	while arrived < float(GameData.world_map.get("arrive_hold_s", 1.3)) and not _skip:
		await tree.process_frame
	arrived = 9.0
	GameState.flags["seen_" + str(route.get("to", ""))] = true
	await fade.to(1.0)
	tree.paused = false


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventAction) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _t > 0.4:
			_skip = true


func _process(delta: float) -> void:
	_t += delta
	if arrived >= 0.0:
		arrived += delta
	_map.queue_redraw()


func _place(id: String) -> Dictionary:
	return GameData.world_map.get("places", {}).get(id, {})


## 지도 좌표 → 화면: 가는 길이 화면 가운데에 오게 1.15배로 본다
func _at(p: Vector2) -> Vector2:
	var mid := (_path[0] + _path[-1]) / 2.0 if not _path.is_empty() else Vector2(1088, 816)
	mid = mid.clamp(Vector2(835, 470), Vector2(1341, 1162))
	return (p - mid) * 1.15 + Vector2(960, 540)


func _line(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(_at(Vector2(p[0], p[1])))
	# 꺾인 곳을 둥글게 두 번 깎는다
	for k in 2:
		var soft := PackedVector2Array([out[0]])
		for i in range(1, out.size()):
			soft.append(out[i - 1].lerp(out[i], 0.25))
			soft.append(out[i - 1].lerp(out[i], 0.75))
		soft.append(out[-1])
		out = soft
	return out


## 길에서 이만큼(0~1) 간 자리 (지도 좌표)
func _along(f: float) -> Vector2:
	var left := f * _length
	for i in range(1, _path.size()):
		var d := _path[i].distance_to(_path[i - 1])
		if left <= d:
			return _path[i - 1].lerp(_path[i], left / maxf(d, 0.01))
		left -= d
	return _path[-1]


func _draw_map() -> void:
	var c := _map
	var w: Dictionary = GameData.world_map
	c.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.85, 0.77, 0.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:  # 낡은 종이 얼룩
		c.draw_circle(Vector2(rng.randf_range(0, 1920), rng.randf_range(0, 1080)), rng.randf_range(20, 90), Color(0.6, 0.47, 0.28, 0.035))
	for r: Array in w.get("rivers", []):
		c.draw_polyline(_line(r), Color(0.36, 0.5, 0.58), 30.0, true)
		c.draw_polyline(_line(r), Color(0.5, 0.67, 0.74), 24.0, true)
	for r: Array in w.get("roads", []):
		c.draw_polyline(_line(r), Color(0.68, 0.55, 0.36), 7.0, true)
	for f: Array in w.get("forests", []):
		for k: Vector2 in [Vector2(-18, 4), Vector2(16, 6), Vector2(0, -10)]:
			var p := _at(Vector2(f[0], f[1])) + k
			c.draw_line(p, p + Vector2(0, 12), INK, 3.0)
			c.draw_circle(p, 12, INK)
			c.draw_circle(p, 10.5, Color(0.42, 0.52, 0.32))
	for f: Array in w.get("mountains", []):
		var p := _at(Vector2(f[0], f[1]))
		var tri := PackedVector2Array([p + Vector2(-46, 30), p + Vector2(-4, -44), p + Vector2(44, 30)])
		c.draw_colored_polygon(tri, Color(0.68, 0.62, 0.54))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -44), p + Vector2(44, 30), p + Vector2(6, 30)]), Color(0.55, 0.49, 0.43))
		c.draw_polyline(tri, INK, 2.5)
	_draw_route(c)
	var places: Dictionary = w.get("places", {})
	for id: String in places:
		_draw_place(c, id, places[id])
	_draw_vehicle(c)
	c.draw_rect(Rect2(18, 18, 1884, 1044), INK, false, 3.0)
	c.draw_rect(Rect2(28, 28, 1864, 1024), INK, false, 1.5)


func _draw_route(c: Control) -> void:
	var n := int(_length / 16.0)
	for i in n:
		if i % 2 == 0:
			continue
		var f0 := float(i) / n
		var gone := f0 <= progress
		c.draw_line(_at(_along(f0)), _at(_along(minf(1.0, f0 + 1.0 / n))), Color(0.72, 0.24, 0.16) if gone else Color(INK, 0.45), 6.0 if gone else 4.0)


func _draw_place(c: Control, id: String, p: Dictionary) -> void:
	var at := _at(Vector2(p["at"][0], p["at"][1]))
	var target := id == str(route.get("to", ""))
	var known := GameState.chapter > int(p["chapter"]) or GameState.flags.has("seen_" + id) or id == str(route.get("from", ""))
	if target and _new_place:
		known = false
	var look := str(p.get("look", "town"))
	if look == "cave":
		c.draw_circle(at, 22, Color(0.6, 0.54, 0.46))
		c.draw_circle(at + Vector2(0, 6), 11, Color(0.16, 0.12, 0.1))
	elif look != "forest":
		var big := 1.5 if look == "city" else 1.0
		for h: Vector2 in ([Vector2(-26, 4), Vector2(2, -4), Vector2(28, 6)] if look == "town" else [Vector2(-30, 4), Vector2(0, -12), Vector2(30, 2), Vector2(-12, 16), Vector2(18, 18)]):
			var q := at + h * big
			c.draw_rect(Rect2(q + Vector2(-11, -6), Vector2(22, 14)), Color(0.9, 0.84, 0.7))
			c.draw_rect(Rect2(q + Vector2(-11, -6), Vector2(22, 14)), INK, false, 1.5)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-14, -6), q + Vector2(0, -20), q + Vector2(14, -6)]), Color(0.68, 0.32, 0.22))
	var show := 1.0 if known else (clampf(arrived / 0.7, 0.0, 1.0) if target and arrived >= 0.0 else 0.0)
	if show <= 0.0:
		return
	var font := ThemeDB.fallback_font
	var text := GameData.map_name(p)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var o := at + Vector2(-wide / 2.0, 74)
	# 새겨지는 동안: 크게 눌렀다가 제자리로, 글자가 진해진다
	var press := 1.0 + (1.0 - show) * 0.6
	c.draw_set_transform(o + Vector2(wide / 2.0, 0), 0.0, Vector2(press, press))
	c.draw_rect(Rect2(-wide / 2.0 - 14, -34, wide + 28, 46), Color(0.93, 0.87, 0.72, 0.9 * show))
	c.draw_rect(Rect2(-wide / 2.0 - 14, -34, wide + 28, 46), Color(INK, show), false, 2.0)
	c.draw_string(font, Vector2(-wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(INK.darkened(0.3), show))
	c.draw_set_transform(Vector2.ZERO)


func _draw_vehicle(c: Control) -> void:
	if _path.is_empty():
		return
	var at := _at(_along(progress))
	var side := signf(_along(minf(1.0, progress + 0.02)).x - _along(maxf(0.0, progress - 0.02)).x)
	if side == 0.0:
		side = 1.0
	var boat := str(route.get("kind", "")) == "boat"
	for i in 7:  # 지나온 자리: 물결 자국 또는 흙먼지
		var f := progress - 0.018 * (i + 1)
		if f <= 0.0:
			break
		var p := _at(_along(f))
		var a := 0.75 * (1.0 - i / 7.0)
		if boat:
			c.draw_arc(p, 9.0 + i * 3.5, 0.3, PI - 0.3, 10, Color(0.94, 0.98, 1.0, a), 2.5, true)
		else:
			c.draw_circle(p + Vector2(0, 6 - sin(_t * 7.0 + i) * 3.0 - i), 5.0 + i * 2.0, Color(0.72, 0.6, 0.42, a * 0.8))
	if boat:
		c.draw_set_transform(at + Vector2(0, sin(_t * 3.0) * 3.0), sin(_t * 2.2) * 0.07, Vector2(side, 1))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-34, -6), Vector2(38, -10), Vector2(24, 14), Vector2(-22, 14)]), Color(0.45, 0.29, 0.17))
		c.draw_line(Vector2(0, -6), Vector2(0, -66), INK, 4.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(3, -64), Vector2(36, -20), Vector2(3, -14)]), Color(0.95, 0.91, 0.8))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-3, -58), Vector2(-24, -18), Vector2(-3, -14)]), Color(0.87, 0.82, 0.7))
	else:
		c.draw_set_transform(at + Vector2(0, -absf(sin(_t * 9.0)) * 3.0), sin(_t * 9.0) * 0.05, Vector2(side, 1))
		c.draw_rect(Rect2(-34, -38, 44, 28), Color(0.45, 0.24, 0.2))
		c.draw_rect(Rect2(-24, -32, 14, 12), Color(0.93, 0.85, 0.6))
		for x: float in [-26.0, 2.0]:
			c.draw_circle(Vector2(x, -6), 10, INK)
			c.draw_circle(Vector2(x, -6), 6, Color(0.7, 0.55, 0.36))
		c.draw_rect(Rect2(18, -26, 24, 12), Color(0.36, 0.25, 0.18))  # 말
		c.draw_line(Vector2(40, -22), Vector2(48, -34), Color(0.36, 0.25, 0.18), 8.0)
		for x: float in [21.0, 38.0]:
			c.draw_line(Vector2(x, -14), Vector2(x + sin(_t * 12.0 + x) * 5.0, 2), Color(0.3, 0.2, 0.14), 4.0)
	c.draw_set_transform(Vector2.ZERO)
