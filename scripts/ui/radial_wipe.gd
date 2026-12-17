class_name RadialWipe
## 쿨타임식 원형 덮개 (2026-12-17, player.json hud_timer_style). 바늘 없는 시간 표시.
## 지나간 시간만큼 아이콘 위에 회색 반투명 덮개(55%)가 12시 방향부터 시계 방향으로 부채꼴처럼 차오른다.
## 남은 부분은 밝게 그대로. 3배 픽셀 도트(pixel_scale)로 칸을 작은 네모로 나눠 칠한다.
## 빛 칸의 횃불 남은 시간에 쓰고, 나중에 퀵슬롯(성수·성유·밤눈 포션)도 이 함수를 쓴다.


static func style() -> Dictionary:
	return GameData.player.get("hud_timer_style", {})


## canvas 위 rect에 덮개를 그린다. elapsed = 지나간 비율 0~1 (0 = 덮개 없음, 1 = 전부 회색)
static func draw(canvas: CanvasItem, rect: Rect2, elapsed: float) -> void:
	elapsed = clampf(elapsed, 0.0, 1.0)
	if elapsed <= 0.0:
		return
	var s := style()
	var ps := float(s.get("pixel_scale", 3))
	var alpha := 0.55
	var m := RegEx.create_from_string("(\\d+)pct").search(str(s.get("elapsed", "grey_overlay_55pct")))
	if m:
		alpha = float(m.get_string(1)) / 100.0
	var col := Color(0.42, 0.42, 0.46, alpha)  # 회색 (짙은 남색 칸 위에서도 보이게)
	var clockwise := str(s.get("direction", "clockwise")) == "clockwise"
	var c := rect.get_center()
	var nx := int(rect.size.x / ps)
	var ny := int(rect.size.y / ps)
	for j in ny:
		for i in nx:
			var p := rect.position + Vector2(i, j) * ps
			var v := p + Vector2(ps, ps) / 2.0 - c
			# 12시 = 0, 시계 방향으로 커짐 (화면 y는 아래가 +)
			var a := atan2(v.x, -v.y)
			if not clockwise:
				a = -a
			if a < 0.0:
				a += TAU
			if a / TAU < elapsed:
				canvas.draw_rect(Rect2(p, Vector2(ps, ps)), col)
