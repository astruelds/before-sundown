class_name PoisonNumber
extends Label
## 독으로 준 HP를 매초 머리 옆에 작게 '-'로 띄운다 (player.json poison.look_ko).


static func pop(who: Node2D, lost: float) -> void:
	if lost <= 0.0:
		return
	var l := PoisonNumber.new()
	l.text = "-%d" % maxi(1, roundi(lost))
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", PlayerPoison.color().lightened(0.3))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.14))
	l.add_theme_constant_override("outline_size", 5)
	l.position = Vector2(14, -64)
	l.z_index = 20
	who.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", -86.0, 0.7)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)
