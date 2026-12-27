class_name ScreenFade
extends CanvasLayer
## 화면을 까맣게 덮었다 걷는 막 (장면 전환용). await fade.to(1.0) = 어두워질 때까지, await fade.to(0.0) = 밝아질 때까지.

@export var fade_s: float = 0.6

var _rect: ColorRect


func _ready() -> void:
	layer = 50
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


## 바로 까맣게 덮는다
func cover() -> void:
	_rect.color.a = 1.0


func to(alpha: float) -> void:
	var t := create_tween()
	t.tween_property(_rect, "color:a", alpha, fade_s)
	await t.finished
