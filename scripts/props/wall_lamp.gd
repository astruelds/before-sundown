@tool
class_name WallLamp
extends Interactable
## 리벤 병사들이 지하 수로 벽에 걸어 둔 등잔과 횃불 (9장, 임시 그림). 꺼진 것은 G로 다시 켠다 → 켠 자리는 지나온 표식이 된다.
## 밤 시야(NightVision)가 "light_lure" 그룹의 빛 둘레를 밝힌다. 늘 걸려 있던 불이라 망자를 부르지 않는다.

@export var lamp_id: String = ""
@export var lit: bool = true:
	set(v): lit = v; queue_redraw()
## 켜면 횃불, 끄면 등잔
@export var torch: bool = false:
	set(v): torch = v; queue_redraw()
@export var radius_m: float = 4.5

var _redraw_left: float = 0.0


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_LIGHT_LAMP"
	prompt_offset = Vector2(0, -62)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	add_to_group("light_lure")
	if GameState.flags.get("lamp_" + lamp_id, false):
		lit = true
	enabled = not lit


func _on_interact(_player: Player) -> void:
	GameState.flags["lamp_" + lamp_id] = true
	lit = true
	enabled = false
	SfxCue.play(get_parent(), global_position, "oil_torch")


# ---------------------------------------------------------------- 밤 시야가 묻는 것 (Skylight와 같은 함수)

func is_lit() -> bool:
	return lit


func lure_kind() -> String:
	return "skylight"


## 물결에 비친 빛처럼 조금씩 일렁인다
func vision_radius_px() -> float:
	var t := Time.get_ticks_msec() / 1000.0
	return radius_m * NoiseBus.METER * (1.0 + 0.045 * sin(t * 2.3 + position.x) + 0.03 * sin(t * 5.1 + position.y))


func beast_keep_px() -> float:
	return 0.0


func lure_point() -> Vector2:
	return global_position


func lure_pace_m() -> float:
	return radius_m


func _process(delta: float) -> void:
	if not lit or Engine.is_editor_hint():
		return
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = 0.1
		queue_redraw()


func _draw() -> void:
	var sway := sin(Time.get_ticks_msec() / 130.0 + position.x) * 1.8
	if torch:
		draw_line(Vector2(0, -12), Vector2(0, -34), Color(0.36, 0.25, 0.16), 5.0)
		if lit:
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -34), Vector2(sway, -56), Vector2(6, -34)]), Color(1.0, 0.52, 0.16))
			draw_colored_polygon(PackedVector2Array([Vector2(-3, -34), Vector2(sway * 0.6, -46), Vector2(3, -34)]), Color(1.0, 0.9, 0.55))
		return
	draw_line(Vector2(0, -46), Vector2(0, -38), Color(0.3, 0.3, 0.32), 2.0)
	draw_rect(Rect2(-7, -38, 14, 18), Color(1.0, 0.82, 0.42) if lit else Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(-7, -38, 14, 18), Color(0.4, 0.36, 0.28), false, 2.0)
	draw_rect(Rect2(-9, -41, 18, 4), Color(0.4, 0.36, 0.28))
