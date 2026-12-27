class_name Toast
extends CanvasLayer
## 화면 오른쪽 아래 짧은 알림 (1-13 2단계): "은화 +2", "동화 +5". player.json pickup.toast_seconds (1.5초).
## 장비 퀵슬롯(오른쪽 아래, HudGearBar) 바로 위에 뜨고, 새 알림은 아래에 쌓인다. 같은 돈이 1.5초 안에 또 들어오면 숫자를 합친다.
## 쓰는 법: Toast.coins(get_tree(), true, 2) / Toast.say(get_tree(), "글자")

## 화면 오른쪽·아래에서 띄우는 거리 (픽셀, 장비 퀵슬롯 위)
@export var margin: Vector2 = Vector2(24, 130)
@export var font_size: int = 26
## 사라질 때 흐려지는 시간 (초)
@export var fade_s: float = 0.3

var _box: VBoxContainer
var _merge: Dictionary = {}   # "silver"/"copper" → {label, n, left}


## 맵에 하나만 둔다: 없으면 만든다
static func get_or_make(tree: SceneTree) -> Toast:
	var t := tree.get_first_node_in_group("toast") as Toast
	if t == null:
		t = Toast.new()
		tree.current_scene.add_child(t)
	return t


static func coins(tree: SceneTree, silver: bool, n: int) -> void:
	get_or_make(tree)._coins(silver, n)


static func say(tree: SceneTree, text: String) -> void:
	get_or_make(tree)._add(text, Color.WHITE)


func _ready() -> void:
	layer = 10
	add_to_group("toast")
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_END
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_right = -margin.x
	_box.offset_bottom = -margin.y
	add_child(_box)


func _seconds() -> float:
	return float(GameData.player.get("pickup", {}).get("toast_seconds", 1.5))


func _coins(silver: bool, n: int) -> void:
	var key := "silver" if silver else "copper"
	var col := Color(0.9, 0.92, 0.98) if silver else Color(0.95, 0.65, 0.35)
	if _merge.has(key) and is_instance_valid(_merge[key].label):
		var m: Dictionary = _merge[key]
		m.n += n
		m.label.text = tr("TOAST_SILVER" if silver else "TOAST_COPPER").replace("{n}", str(m.n))
		m.label.set_meta("left", _seconds())
		m.label.modulate.a = 1.0
		return
	var lbl := _add(tr("TOAST_SILVER" if silver else "TOAST_COPPER").replace("{n}", str(n)), col)
	_merge[key] = {"label": lbl, "n": n}


func _add(text: String, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 7)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	lbl.set_meta("left", _seconds())
	_box.add_child(lbl)
	return lbl


func _process(delta: float) -> void:
	for lbl: Label in _box.get_children():
		var left: float = lbl.get_meta("left") - delta
		lbl.set_meta("left", left)
		lbl.modulate.a = clampf(left / fade_s, 0.0, 1.0)
		if left <= 0.0:
			lbl.queue_free()
