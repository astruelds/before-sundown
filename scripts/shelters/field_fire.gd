class_name FieldFire
extends Campfire
## 들판 모닥불 (쉼터 밖 야영 불). G로 켜고 끈다.
## 켜져 있으면 빛(PointLight2D)이 나고, 반경(player.json rest.camp_light_radius_m, 6m) 안의 망자가
## 불빛을 보고 다가와 불 둘레를 서성인다 (game_data.md "모닥불 빛과 연기(6m)에 망자가 올 수 있다").
## 쉼터 모닥불(Campfire)과 그림은 같고, 메뉴 대신 켜기·끄기만 한다.

## 처음에 켜져 있나
@export var lit: bool = false
## 망자가 불 둘레 몇 미터 안에서 서성이나 (불 바로 옆까지는 안 온다)
@export var pace_m: float = 1.5
## 빛 세기 (PointLight2D energy). 밤 화면(1-12)에서 다시 맞춘다
@export var light_energy: float = 0.9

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
	_light.texture_scale = lure_radius_px() * 2.0 / 256.0
	add_child(_light)
	_apply()


func is_lit() -> bool:
	return lit


## 망자를 부르는 반경 (픽셀)
func lure_radius_px() -> float:
	var gd := get_node_or_null("/root/GameData")
	var m := 6.0
	if gd:
		m = float(gd.get("player").get("rest", {}).get("camp_light_radius_m", 6))
	return m * 32.0


## 망자가 모여드는 곳 = 불 자리
func lure_point() -> Vector2:
	return global_position


func lure_pace_m() -> float:
	return pace_m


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
	if lit:
		super._draw()
		return
	# 꺼진 불: 장작과 재만
	draw_line(Vector2(-18, -2), Vector2(16, -10), Color(0.3, 0.2, 0.12), 7.0)
	draw_line(Vector2(-16, -10), Vector2(18, -2), Color(0.36, 0.24, 0.13), 7.0)
	draw_circle(Vector2(0, -6), 6.0, Color(0.25, 0.25, 0.25, 0.8))
