class_name ThrownTorch
extends Interactable
## 던진 켠 횃불 (2026-12-16, throwables.json throw_torch). PlayerLight가 C를 0.5초 누르고 있으면 만든다.
## - 테오 손에서 떨어질 자리(커서 쪽, 최대 8m, 벽 앞)까지 포물선으로 날아간다
## - 떨어진 자리에서 최대 60초(횃불에 남은 시간이 더 짧으면 그만큼) 타며 둘레 5m를 밝힌다
## - 불빛을 본 망자(16m 안은 달려옴, 20m까지 걸어 모임)가 불 둘레를 서성인다 (모닥불과 같음, 그룹 "light_lure")
##   꾀인 망자는 30초 경계가 된다 (hiding.caution, Undead가 is_bait()를 보고)
## - 다 타기 전이면 G로 다시 줍는다: 빛 칸이 비었으면 남은 시간 그대로 켠 채 달고, 아니면 가방에 한 자루로
## 시험 맵 만들기(script 모드)에서도 쓸 수 있게 Autoload는 /root/에서 찾는다.

const LURE_GROUP := "light_lure"

var from: Vector2
var to: Vector2
var burn_left: float = 60.0
var flight_s: float = 0.4
var _t: float = 0.0
var _landed: bool = false
var _out: float = -1.0   # 다 타서 꺼진 뒤 지난 시간 (-1 = 아직 탐)
var _time: float = 0.0
var _light: PointLight2D


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_PICK_UP"
	prompt_offset = Vector2(0, -40)
	enabled = false   # 떨어진 뒤에 줍는다


func _auto(n: String) -> Node:
	return get_node("/root/" + n)


func _rule() -> Dictionary:
	return _auto("GameData").get_throwable("throw_torch")


func _ready() -> void:
	super._ready()
	z_index = 5
	global_position = from
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_light = PointLight2D.new()
	_light.texture = tex
	_light.color = Color.html("#ffa040")
	_light.energy = 0.8
	_light.position = Vector2(0, -8)
	_light.texture_scale = vision_radius_px() * 2.0 / 256.0
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if not _landed:
		_t = minf(1.0, _t + delta / flight_s)
		global_position = from.lerp(to, _t)
		if _t >= 1.0:
			_land()
	elif _out < 0.0:
		burn_left -= delta
		_light.energy = 0.8 * (1.0 + 0.12 * sin(_time * 11.0) + 0.06 * sin(_time * 17.3))
		if burn_left <= 0.0:
			_out = 0.0
			enabled = false
			_light.enabled = false
			remove_from_group(LURE_GROUP)
			print("던진 횃불이 다 탔다")
	else:
		_out += delta
		if _out > 1.5:
			queue_free()
	queue_redraw()


func _land() -> void:
	_landed = true
	enabled = true
	add_to_group(LURE_GROUP)
	print("던진 횃불 떨어짐: %s (%.0f초 탐)" % [to.round(), burn_left])


# ---------------------------------------------------------------- 망자를 부르는 불빛 (Undead._find_lure가 부른다)

func is_lit() -> bool:
	return _landed and _out < 0.0


## 꾀는 미끼인가 (Undead: 이 불빛에 꾀이면 경계가 된다)
func is_bait() -> bool:
	return true


func lure_radius_px() -> float:
	return float(_rule().get("attracts_undead_m", 16)) * 32.0


func lure_max_px() -> float:
	var m: Variant = _auto("GameData").player.get("light_slot", {}).get("light_seen_by_los", {}).get("max_m", {}).get("thrown_torch", 20)
	return float(m) * 32.0


func vision_radius_px() -> float:
	return float(_rule().get("ground_light_m", 5)) * 32.0


func lure_point() -> Vector2:
	return global_position


func lure_pace_m() -> float:
	return 1.5


# ---------------------------------------------------------------- 다시 줍기 (G)

func _on_interact(player: Player) -> void:
	if not is_lit():
		return
	var gs := _auto("GameState")
	if gs.equipment.get("light", {}).is_empty() and player.light:
		gs.equipment["light"] = {"id": "torch", "burn_left_s": burn_left}
		player.light.set_lit(true)
		print("던진 횃불을 주워 들었다 (%.0f초 남음)" % burn_left)
	else:
		gs.bag_add("torch")
		print("던진 횃불을 주워 가방에 넣었다")
	remove_from_group(LURE_GROUP)
	queue_free()


func _draw() -> void:
	var h := 0.0 if _landed else sin(_t * PI) * minf(48.0, from.distance_to(to) * 0.3)
	draw_circle(Vector2.ZERO, 4, Color(0, 0, 0, 0.3))  # 그림자
	# 막대 (땅에 떨어지면 눕힘)
	var stick := Color(0.45, 0.3, 0.16)
	if _landed:
		draw_line(Vector2(-9, -2), Vector2(7, -4), Color(0.1, 0.07, 0.05), 5.0)
		draw_line(Vector2(-9, -2), Vector2(7, -4), stick, 3.0)
	else:
		draw_line(Vector2(0, -h + 6), Vector2(0, -h - 6), stick, 3.0)
	if _out >= 0.0:
		var a := 0.5 * (1.0 - _out / 1.5)
		draw_circle(Vector2(7, -10 - _out * 12), 4 + _out * 6, Color(0.5, 0.5, 0.5, a))  # 꺼진 연기
		return
	# 불꽃: 일렁임
	var top := Vector2(8, -6) if _landed else Vector2(0, -h - 8)
	var f := 1.0 + 0.2 * sin(_time * 13.0)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-5, 2), top + Vector2(5, 2), top + Vector2(0, -12 * f)]), Color(1.0, 0.55, 0.15))
	draw_circle(top + Vector2(0, -2), 3, Color(1.0, 0.9, 0.5))
