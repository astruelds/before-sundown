class_name HudBoss
extends Control
## 화면 위 가운데 보스 이름과 체력 막대 (보스 싸움에서만). 남색 상자 + 얇은 금빛 테두리.
## 쓰는 법: HudBoss.find(tree).open("이름 번역 키") → set_hp(남은, 가득) → close()

@export var bar_size: Vector2 = Vector2(620, 18)
## 화면 위에서 떨어진 거리 (퀵슬롯 줄 아래)
@export var top: float = 116.0

var _name_key: String = ""
var _ratio: float = 1.0
var _trail: float = 1.0   # 깎인 자리가 천천히 따라 줄어드는 밝은 막대
var _half: float = 0.5    # 2단계 표시 금


static func find(tree: SceneTree) -> HudBoss:
	return tree.get_first_node_in_group("hud_boss") as HudBoss


func _ready() -> void:
	add_to_group("hud_boss")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hide()


func open(name_key: String, phase2_at: float) -> void:
	_name_key = name_key
	_half = phase2_at
	_ratio = 1.0
	_trail = 1.0
	show()
	queue_redraw()


func close() -> void:
	hide()


func set_hp(left: float, full: float) -> void:
	_ratio = clampf(left / maxf(1.0, full), 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if visible and _trail > _ratio:
		_trail = maxf(_ratio, _trail - delta * 0.25)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(-bar_size.x / 2, top + 34), bar_size)
	var gold := Color(0.78, 0.62, 0.34)
	draw_rect(Rect2(r.position - Vector2(12, 38), r.size + Vector2(24, 50)), Color(0.08, 0.09, 0.17, 0.75))
	draw_rect(Rect2(r.position - Vector2(12, 38), r.size + Vector2(24, 50)), gold, false, 2.0)
	draw_string(get_theme_default_font(), Vector2(r.position.x, r.position.y - 11), tr(_name_key), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color(0.98, 0.93, 0.8))
	draw_rect(r, Color(0.16, 0.06, 0.07))
	draw_rect(Rect2(r.position, Vector2(r.size.x * _trail, r.size.y)), Color(0.95, 0.75, 0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * _ratio, r.size.y)), Color(0.78, 0.14, 0.16))
	var x := r.position.x + r.size.x * _half
	draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0, 0, 0, 0.5), 2.0)
	draw_rect(r, gold, false, 1.0)
