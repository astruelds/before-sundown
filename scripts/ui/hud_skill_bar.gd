class_name HudSkillBar
extends Control
## 기술 칸 3개 (화면 왼쪽 아래, player.json skill_bar). 칸 위에 키 글자(Q E R), 누르거나 칸을 클릭하면 쓴다.
## - 쓰면 칸 전체가 흑백 + 어둡게, 12시부터 시계 방향으로 원래 색이 돌아온다 (숫자는 없다)
##   끝나면 칸이 반짝 + '팅', 대기 중에 누르면 칸이 흔들린다 (player.json skill_bar.cooldown_look)
## - 지금 든 무기로 못 쓰는 기술은 회색
## 배운 기술은 저절로 빈칸에 들어간다. 칸을 바꾸는 기술 탭(K)은 기술이 여럿이 되면 만든다.
## 칸 안 그림은 임시다. 진짜 그림이 생기면 _draw_icon만 바꾼다.

const CREAM := Color(1, 0.95, 0.8)
const DARK := Color(0.08, 0.06, 0.06)

@export var gap: float = 8.0
@export var left_margin: float = 24.0
## 화면 아래에서 띄우는 거리 (장비 퀵슬롯과 같은 줄)
@export var bottom_margin: float = 56.0
## 칸 위 키 글자 자리
@export var key_h: float = 22.0

## 칸 하나(_pads의 자식)에 입히는 셰이더(그림을 칠할 때 색을 바꾸는 작은 프로그램):
## 아직 안 지난 부채꼴은 흑백 + 어둡게(비치는 바탕도 back만큼 가린다), 지난 부채꼴은 원래 색. 도트에 맞춰 dot 픽셀씩 끊는다
const COOL_SHADER := "shader_type canvas_item;
uniform float ready = 1.0;
uniform float brightness = 0.5;
uniform float back = 0.6;
uniform float px = 64.0;
uniform float dot_px = 3.0;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 v = (floor(at / dot_px) + 0.5) * dot_px - vec2(px * 0.5);
	float turn = atan(v.x, -v.y) / 6.2831853;
	if (turn < 0.0) turn += 1.0;
	if (turn >= ready) {
		COLOR.rgb = vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))) * brightness;
		COLOR.a = max(COLOR.a, back);
	}
}"

var _look: Dictionary = GameData.player.get("skill_bar", {}).get("cooldown_look", {})
var _pads: Array[Control] = []      # 칸 그림 3개 (저마다 셰이더를 입는다)
var _top: Control                   # 칸 위에 그리는 것: 키 글자, 반짝임
var _flash: Dictionary = {}         # 칸 → 남은 반짝임 초
var _shake: Dictionary = {}         # 칸 → 남은 흔들림 초
var _hooked: Player
var _c: Control                     # 지금 그림을 그리고 있는 칸 (_draw_icon이 쓴다)
var _px: float = 64.0
var _frame: Texture2D = load(HudQuickBar.FRAME)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_px = float(GameData.player.get("skill_bar", {}).get("slot_px", 64))
	size = Vector2(_px * 3 + gap * 2, _px + key_h)
	position = Vector2(left_margin, get_viewport_rect().size.y - size.y - bottom_margin)
	var shader := Shader.new()
	shader.code = COOL_SHADER
	for i in PlayerSkills.SLOTS.size():
		var pad := _layer()
		pad.position = _slot_rect(i).position
		pad.size = Vector2(_px, _px)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("px", _px)
		mat.set_shader_parameter("dot_px", float(RadialWipe.style().get("pixel_scale", 3)))
		mat.set_shader_parameter("back", float(_look.get("back_alpha", 0.6)))
		mat.set_shader_parameter("brightness", float(_look.get("brightness", 0.5)))
		pad.material = mat
		pad.draw.connect(_draw_pad.bind(i))
		_pads.append(pad)
	_top = _layer()
	_top.size = size
	_top.draw.connect(_draw_top)


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 클릭과 설명은 이 HUD가 받는다
	add_child(c)
	return c


func _process(delta: float) -> void:
	var p := _player()
	if p and p != _hooked and p.skills:
		_hooked = p
		p.skills.cooled.connect(_on_cooled)
		p.skills.pressed_cooling.connect(func(slot: String) -> void: _shake[slot] = float(_look.get("shake_s", 0.22)))
	for i in _pads.size():
		var slot: String = PlayerSkills.SLOTS[i]
		_flash[slot] = maxf(0.0, float(_flash.get(slot, 0.0)) - delta)
		_shake[slot] = maxf(0.0, float(_shake.get(slot, 0.0)) - delta)
		_pads[i].position = _slot_rect(i).position + Vector2(_shake_x(slot), 0)
		(_pads[i].material as ShaderMaterial).set_shader_parameter("ready", p.skills.ready_ratio(slot) if p and p.skills else 1.0)
		_pads[i].queue_redraw()
	_top.queue_redraw()


func _on_cooled(id: String) -> void:
	for slot: String in PlayerSkills.SLOTS:
		if str(GameState.skill_slots.get(slot, "")) == id:
			_flash[slot] = float(_look.get("flash_s", 0.35))
			UiSfx.play("skill_ready")


## 좌우로 두 번 오가며 잦아든다
func _shake_x(slot: String) -> float:
	var left := float(_shake.get(slot, 0.0)) / float(_look.get("shake_s", 0.22))
	return roundf(sin((1.0 - left) * TAU * 2.0) * left * float(_look.get("shake_px", 4)))


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _slot_rect(i: int) -> Rect2:
	return Rect2(i * (_px + gap), key_h, _px, _px)


func _slot_at(at: Vector2) -> String:
	for i in PlayerSkills.SLOTS.size():
		if _slot_rect(i).has_point(at):
			return PlayerSkills.SLOTS[i]
	return ""


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var slot := _slot_at(mb.position)
		if slot != "" and _player():
			_player().skills.use_by_click(slot)
		accept_event()


func _get_tooltip(at: Vector2) -> String:
	var slot := _slot_at(at)
	var id := str(GameState.skill_slots.get(slot, ""))
	if id == "":
		return ""
	var text := "%s [%s]\n%s" % [SkillRules.title(id), PlayerInteract.key_text("skill_" + slot), GameData.localized(SkillRules.info(id), "tip")]
	return text if SkillRules.fits_hand(id) else text + "\n" + SkillRules.wrong_gear_text(id)


## 칸 하나: 테두리 + 그림 (칸의 왼쪽 위가 0,0)
func _draw_pad(i: int) -> void:
	_c = _pads[i]
	var r := Rect2(0, 0, _px, _px)
	_c.draw_texture_rect(_frame, r, false, Color(1, 1, 1, 0.92))
	var id := str(GameState.skill_slots.get(PlayerSkills.SLOTS[i], ""))
	if id == "":
		return
	_c.draw_rect(r.grow(-4), Color(0, 0, 0, 0.01))  # 거의 안 보이는 바탕: 대기 중인 부채꼴에서만 셰이더가 짙게 만든다
	var p := _player()
	var ok := SkillRules.fits_hand(id)
	_draw_icon(id, r.get_center(), ok)
	var cooling := p != null and p.skills != null and p.skills.is_cooling(PlayerSkills.SLOTS[i])  # 대기 중이면 이미 어둡다
	if not cooling and (not ok or (p and p.is_hidden())):
		_c.draw_rect(r.grow(-4), Color(0, 0, 0, 0.4))


func _draw_top() -> void:
	for i in PlayerSkills.SLOTS.size():
		var slot: String = PlayerSkills.SLOTS[i]
		var r := _slot_rect(i)
		_text(PlayerInteract.key_text("skill_" + slot), Vector2(r.get_center().x, key_h - 5), 17, 4)
		var glow := float(_flash.get(slot, 0.0)) / float(_look.get("flash_s", 0.35)) * Settings.flash_strength
		if glow > 0.0:
			_top.draw_rect(r.grow(-3), Color(1.0, 0.97, 0.8, 0.75 * glow))
			_top.draw_rect(r.grow(2.0 + 6.0 * (1.0 - glow)), Color(1.0, 0.88, 0.45, glow), false, 3.0)


## 가운데 맞춤 글자. at = 글자 아랫줄의 가운데
func _text(text: String, at: Vector2, px: int, outline: int) -> void:
	var font := ThemeDB.fallback_font
	at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2.0
	_top.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0, 0, 0, 0.9))
	_top.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, CREAM)


## 임시 그림: 롤링 썬더 = 구르는 둥근 화살표 + 노란 번개, 대쉬 차징 = 방패 + 달리는 줄
func _draw_icon(id: String, c: Vector2, ok: bool) -> void:
	if id == "sk_shield_rush":
		var plate := Color(0.75, 0.52, 0.3) if ok else Color(0.5, 0.5, 0.5)
		for y: float in [-10.0, 0.0, 10.0]:
			_c.draw_line(c + Vector2(-22, y), c + Vector2(-8 - absf(y) * 0.3, y), Color(1.0, 0.95, 0.8) if ok else Color(0.45, 0.45, 0.45), 3.0)
		var sh := PackedVector2Array([Vector2(-5, -17), Vector2(19, -17), Vector2(19, 3), Vector2(7, 18), Vector2(-5, 3)])
		for k in sh.size():
			sh[k] += c
		_c.draw_colored_polygon(sh, plate)
		sh.append(sh[0])
		_c.draw_polyline(sh, DARK, 2.5)
		_c.draw_circle(c + Vector2(7, -4), 4.0, DARK)
		return
	if id == "sk_leap_strike":
		var fire := Color(1.0, 0.6, 0.25) if ok else Color(0.5, 0.5, 0.5)
		for k: float in [-9.0, 0.0, 9.0]:
			_c.draw_line(c + Vector2(-17 + k * 0.6, -19 - k * 0.6), c + Vector2(2 + k * 0.5, 0 - k * 0.5), fire, 4.0)
		_c.draw_circle(c + Vector2(7, 7), 11, DARK)
		_c.draw_circle(c + Vector2(7, 7), 9, Color(1.0, 0.85, 0.4) if ok else Color(0.6, 0.6, 0.6))
		return
	if id == "sk_snare":
		var rope := Color(0.85, 0.7, 0.42) if ok else Color(0.5, 0.5, 0.5)
		_c.draw_arc(c + Vector2(-3, 4), 13, 0, TAU, 24, DARK, 8.0)
		_c.draw_arc(c + Vector2(-3, 4), 13, 0, TAU, 24, rope, 4.0)
		_c.draw_line(c + Vector2(6, -6), c + Vector2(19, -18), DARK, 8.0)
		_c.draw_line(c + Vector2(6, -6), c + Vector2(19, -18), rope, 4.0)
		return
	if id != "sk_rolling_thunder":
		_c.draw_circle(c, 14, Color.GRAY)
		return
	var bolt := Color(1.0, 0.86, 0.25) if ok else Color(0.55, 0.55, 0.55)
	var ring := Color(0.75, 0.85, 1.0) if ok else Color(0.45, 0.45, 0.45)
	_c.draw_arc(c, 20, -0.4, PI * 1.35, 24, DARK, 7.0)
	_c.draw_arc(c, 20, -0.4, PI * 1.35, 24, ring, 3.0)
	var shape := PackedVector2Array([Vector2(3, -17), Vector2(-9, 3), Vector2(-1, 3), Vector2(-4, 17), Vector2(9, -4), Vector2(1, -4), Vector2(7, -17)])
	for k in shape.size():
		shape[k] += c
	_c.draw_colored_polygon(shape, bolt)
	shape.append(shape[0])
	_c.draw_polyline(shape, DARK, 2.0)
