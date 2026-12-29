@tool
class_name Skylight
extends Node2D
## 동굴 천장 틈으로 들어오는 햇빛. 낮에는 둘레가 컬러로 보이고 밤에는 꺼진다.
## 밤 시야(NightVision)가 "light_lure" 그룹의 불빛 둘레를 밝히므로 같은 함수들을 갖는다.
## 늘 있던 빛이라 망자를 부르지 않는다 (player.json by_light.skylight: 거리 0).

@export var radius_m: float = 5.0:
	set(v): radius_m = v; queue_redraw()

@export var always: bool = false   # 켜면 밤에도 비친다 (해의 자물쇠의 빛줄기)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("light_lure")
	TimeManager.phase_changed.connect(func(_n: bool): queue_redraw())


func is_lit() -> bool:
	return radius_m > 0.0 and (always or not GameState.is_night)


func lure_kind() -> String:
	return "skylight"


func vision_radius_px() -> float:
	return radius_m * NoiseBus.METER


func beast_keep_px() -> float:
	return 0.0


func lure_point() -> Vector2:
	return global_position


func lure_pace_m() -> float:
	return radius_m


func _draw() -> void:
	if not Engine.is_editor_hint() and not is_lit():
		return
	var r := radius_m * 32.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.7))
	for i in 4:
		draw_circle(Vector2.ZERO, r * (0.75 - i * 0.15), Color(1.0, 0.95, 0.75, 0.06))
	draw_set_transform(Vector2.ZERO)
