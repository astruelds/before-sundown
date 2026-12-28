class_name FieldFire
extends Campfire
## 들판 모닥불 (쉼터 밖 야영 불). G로 켜고 끈다.
## 켜져 있으면 둘레 12m(player.json rest.camp_vision_radius_m)를 밝힌다. 횃불(8m)·등불(10m)보다 넓다.
## 가로막히지 않은 망자는 불빛을 보고 다가와 불 둘레를 서성이고,
## 보통 짐승은 불빛이 보여도 불에서 6m(rest.camp_light_radius_m) 안으로는 못 들어온다.
## 쉼터 모닥불(Campfire)과 그림은 같고, 메뉴 대신 켜기·끄기만 한다.

## 처음에 켜져 있나
@export var lit: bool = false
## 망자가 불 둘레 몇 미터 안에서 서성이나 (불 바로 옆까지는 안 온다)
@export var pace_m: float = 1.5
## 빛 세기 (PointLight2D energy). 밤 화면(1-12)에서 다시 맞춘다
@export var light_energy: float = 0.9
## 불 자리 둘레 돌 개수
@export var stone_count: int = 8
## 꺼졌을 때 연기가 피어오르는 높이(픽셀)와 빠르기(1초에 몇 번)
@export var smoke_height: float = 40.0
@export var smoke_speed: float = 0.5

const LURE_GROUP := "light_lure"

var _light: PointLight2D


func _init() -> void:
	super._init()
	label_key = "PROMPT_FIRE_LIGHT"


func _ready() -> void:
	super._ready()
	add_to_group(LURE_GROUP)
	# 빛: 가운데 밝고 바깥으로 흐려지는 둥근 그림을 코드로 만든다
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.75, 0.4, 1.0))
	grad.set_color(1, Color(1.0, 0.6, 0.3, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_light = PointLight2D.new()
	_light.texture = tex
	_light.position = Vector2(0, -16)
	_light.energy = light_energy
	# 빛 그림 지름(256px)을 반경 × 2에 맞춘다
	_light.texture_scale = vision_radius_px() * 2.0 / 256.0
	add_child(_light)
	_apply()


func is_lit() -> bool:
	return lit


func _rest_m(key: String, fallback: float) -> float:
	var gd := get_node_or_null("/root/GameData")
	return float(gd.get("player").get("rest", {}).get(key, fallback)) if gd else fallback


## 보통 짐승이 불에서 이만큼은 떨어진다 (픽셀)
func beast_keep_px() -> float:
	return _rest_m("camp_light_radius_m", 6.0) * 32.0


## 망자를 부르는 방식 (light_seen_by_los.by_light.campfire: 맵 전체, 가로막히지 않으면 모두)
func lure_kind() -> String:
	return "campfire"


## 밤 시야에서 이 불 둘레가 컬러로 보이는 반경 (픽셀) = 빛 반경
func vision_radius_px() -> float:
	return _rest_m("camp_vision_radius_m", 12.0) * 32.0


## 망자가 모여드는 곳 = 불 자리
func lure_point() -> Vector2:
	return global_position


func lure_pace_m() -> float:
	return pace_m


func _burning() -> bool:
	return lit


func set_lit(on: bool) -> void:
	lit = on
	_apply()


func _apply() -> void:
	if _light:
		_light.enabled = lit
	label_key = "PROMPT_FIRE_PUT_OUT" if lit else "PROMPT_FIRE_LIGHT"
	queue_redraw()


func _on_interact(_player: Player) -> void:
	set_lit(not lit)
	print("들판 모닥불: ", "켬" if lit else "끔")


func _draw() -> void:
	# 불 자리: 풀밭과 구별되게 맨흙 자리 + 돌 둘레 (켜져 있든 꺼져 있든 늘 보인다)
	_draw_ellipse(Vector2(0, -4), Vector2(34, 16), Color(0.33, 0.26, 0.18, 0.9))
	for i in stone_count:
		var a := TAU * float(i) / float(stone_count)
		var p := Vector2(cos(a) * 30.0, -4.0 + sin(a) * 13.0)
		draw_circle(p + Vector2(0, 2), 5.5, Color(0.22, 0.2, 0.2))  # 돌 그림자
		draw_circle(p, 5.0, Color(0.68, 0.66, 0.62))
		draw_circle(p + Vector2(-1.5, -1.5), 2.0, Color(0.82, 0.8, 0.76))  # 윗면 밝은 점
	if lit:
		super._draw()
		return
	# 꺼진 불: 장작과 재, 위로 피어오르는 가는 연기 (멀리서도 "여기 불 자리가 있다"가 보이게)
	draw_line(Vector2(-18, -2), Vector2(16, -10), Color(0.4, 0.27, 0.15), 7.0)
	draw_line(Vector2(-16, -10), Vector2(18, -2), Color(0.47, 0.31, 0.17), 7.0)
	draw_circle(Vector2(0, -6), 6.0, Color(0.55, 0.55, 0.55, 0.9))
	draw_circle(Vector2(1, -7), 2.0, Color(0.85, 0.35, 0.1, 0.6 + 0.3 * sin(_time * 2.0)))  # 남은 불씨
	for k in 3:
		var t := fmod(_time * smoke_speed + float(k) / 3.0, 1.0)
		var sp := Vector2(sin(t * 5.0 + k) * 5.0, -12.0 - t * smoke_height)
		draw_circle(sp, 3.0 + t * 6.0, Color(0.8, 0.8, 0.82, 0.55 * (1.0 - t)))


func _draw_ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)
