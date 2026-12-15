class_name PlayerLight
extends Node2D
## 빛 칸 (1-12c, docs/game_data.md "밤의 시야", player.json light_slot).
## 손에 들지 않고 허리에 단다 → 방패·무기는 그대로. C(toggle_light)로 켜고 끈다.
## - 켜면 밤 시야가 컬러로 넓어진다 (횃불 5m, 광부의 등잔 6m, 등불 7m). 밤 시야 셰이더(NightVision)가 이 값을 읽는다.
## - 켠 빛은 망자를 부른다 (attracts_undead_m, 횃불 10m): 망자가 불빛 쪽(테오)으로 온다. 그룹 "light_lure".
## - 켜 둔 동안 탄다 (burn_minutes). 다 타면 꺼지고 빛 칸이 빈다. 가방의 같은 빛으로 저절로 바꾸기는 가방(2-4)에서.
## 빛 칸 내용: GameState.equipment["light"] = {"id": "torch", "burn_left_s": 남은 초 (없으면 새것)}

const LURE_GROUP := "light_lure"

## 주황 빛 웅덩이 세기 (PointLight2D energy)
@export var glow_energy: float = 0.8
## 빛이 달린 높이 (발밑에서 허리까지)
@export var glow_offset: Vector2 = Vector2(0, -24)

var lit: bool = false
var _glow: PointLight2D


func _ready() -> void:
	add_to_group(LURE_GROUP)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.78, 0.45, 1.0))
	grad.set_color(1, Color(1.0, 0.6, 0.3, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_glow = PointLight2D.new()
	_glow.texture = tex
	_glow.position = glow_offset
	_glow.energy = glow_energy
	_glow.enabled = false
	add_child(_glow)


## 빛 칸에 달린 물건의 정보 (player.json light_slot.items.{id}). 비었으면 {}
func item() -> Dictionary:
	var id: String = GameState.equipment.get("light", {}).get("id", "")
	return GameData.player.get("light_slot", {}).get("items", {}).get(id, {})


func has_light() -> bool:
	return not item().is_empty()


## 지금 시야 반경 (미터). 꺼져 있거나 빛이 없으면 0 → 밤 시야는 빛 없음(3m 흑백)
func vision_radius_m() -> float:
	return float(item().get("radius_m", 0.0)) if lit else 0.0


func shows_color() -> bool:
	return lit and bool(item().get("color", true))


func toggle() -> void:
	if not has_light():
		print("빛 칸이 비었다")
		return
	set_lit(not lit)


func set_lit(on: bool) -> void:
	lit = on and has_light()
	_glow.enabled = lit
	if lit:
		_glow.texture_scale = vision_radius_m() * NoiseBus.METER * 2.0 / 256.0
	print("빛: ", "켬" if lit else "끔")


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_light"):
		toggle()
	if not lit:
		return
	# 켜 둔 동안 탄다 (게임이 멈추면 이 노드도 멈춰서 안 탄다)
	var slot: Dictionary = GameState.equipment.get("light", {})
	var left := float(slot.get("burn_left_s", float(item().get("burn_minutes", 8)) * 60.0))
	left -= delta
	slot["burn_left_s"] = left
	if left <= 0.0:
		print("빛이 다 탔다: ", slot.get("id", ""))
		set_lit(false)
		GameState.equipment["light"] = {}


# ---------------------------------------------------------------- 망자를 부르는 불빛 (light_lure)

func is_lit() -> bool:
	return lit


func lure_radius_px() -> float:
	return float(item().get("attracts_undead_m", 0.0)) * NoiseBus.METER


## 망자가 오는 곳 = 테오 (빛이 따라 움직인다)
func lure_point() -> Vector2:
	return global_position


## 불 둘레를 서성이지 않고 바로 온다
func lure_pace_m() -> float:
	return 0.5
