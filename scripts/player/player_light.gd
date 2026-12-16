class_name PlayerLight
extends Node2D
## 빛 칸 (1-12c, docs/game_data.md "밤의 시야", player.json light_slot).
## 그림은 없다 (2026-12-15, player.json light_slot.visual "light_only"): 테오 둘레만 밝아진다 (디아블로식).
## 종류는 빛 모양으로 구별: light_color(색)와 flicker(일렁임 세기). 횃불 주황·크게 일렁, 등잔 노랑·조금, 등불 하양·거의 안.
## C(toggle_light)로 켜고 끈다.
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
var _time: float = 0.0
var _wobble: float = 0.0   # 지금 일렁임 (-1 ~ 1)


func _ready() -> void:
	add_to_group(LURE_GROUP)
	var grad := Gradient.new()
	# 흰 둥근 빛 그림 + PointLight2D.color로 종류마다 색을 입힌다
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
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
		_glow.color = Color.html(str(item().get("light_color", "#ffa040")))
		_apply_wobble()
	print("빛: ", "켬" if lit else "끔")


## 일렁임: 빠르기가 다른 sin 세 개를 더해 불규칙하게 (-1 ~ 1). 세기는 flicker (횃불 0.12 = ±12%)
func flicker() -> float:
	return float(item().get("flicker", 0.0))


## 밤 시야 반경에 곱할 값 (빛 세기보다 약하게, 1/4만 흔들린다)
func radius_wobble() -> float:
	return 1.0 + flicker() * 0.25 * _wobble if lit else 1.0


func _apply_wobble() -> void:
	var f := flicker()
	_glow.energy = glow_energy * (1.0 + f * _wobble)
	_glow.texture_scale = vision_radius_m() * NoiseBus.METER * 2.0 / 256.0 * (1.0 + f * 0.3 * _wobble)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_light"):
		toggle()
	if not lit:
		return
	_time += delta
	_wobble = (sin(_time * 11.0) * 0.5 + sin(_time * 17.3 + 1.3) * 0.3 + sin(_time * 5.1 + 2.1) * 0.2)
	_apply_wobble()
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


## 걸어서 모이는 거리 (light_seen_by_los.max_m: 횃불 40m·등불 28m·광부의 등잔 18m). 시야선이 이어질 때만
func lure_max_px() -> float:
	var id: String = GameState.equipment.get("light", {}).get("id", "")
	var m: Variant = GameData.player.get("light_slot", {}).get("light_seen_by_los", {}).get("max_m", {}).get(id, 0)
	return (float(m) if m is float or m is int else 0.0) * NoiseBus.METER


## 빛 둘레 (시야선 검사용)
func vision_radius_px() -> float:
	return vision_radius_m() * NoiseBus.METER


## 망자가 오는 곳 = 테오 (빛이 따라 움직인다)
func lure_point() -> Vector2:
	return global_position


## 불 둘레를 서성이지 않고 바로 온다
func lure_pace_m() -> float:
	return 0.5
