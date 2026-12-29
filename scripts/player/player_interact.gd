class_name PlayerInteract
extends Node2D
## 테오 둘레에서 G로 할 수 있는 것을 찾고, 가장 가까운 하나에 행동 안내 "[G] 기도"를 띄운다.
## 테오(Player)의 자식 노드 "Interact". 안내는 세상 위에 그리지만 캐릭터들보다 앞에 보이게 top_level + z_index.
## 규칙 (data/player.json prompts): 가장 가까운 하나만, 살짝 위아래로 흔들림. 키 글자는 InputMap에서 읽는다
## (설정에서 키를 바꾸면 안내도 바뀐다). 쓰러진 동안·구르는 동안·공격 중에는 안내도 G도 쉰다.

## 안내가 위아래로 흔들리는 폭(픽셀)과 빠르기(초당 번)
@export var bob_px: float = 2.0
@export var bob_hz: float = 1.5
@export var font_size: int = 18

var current: Interactable = null
var _player: Player
var _time: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true   # 테오를 따라 움직이지 않고 세상 좌표 그대로 그린다
	OverHead.attach_text(self, _draw_text)


func _physics_process(delta: float) -> void:
	_time += delta
	current = _find() if _can_use() else null
	# Ctrl(crouch)은 PlayerSteps가 맡는다 (앉기·일어서기·속에 들어가기, 2026-12-17)
	if current and current.action != "crouch" and Input.is_action_just_pressed(current.action):
		current.interact(_player)
	queue_redraw()


func _can_use() -> bool:
	if get_tree().paused:
		return false
	if _player.health and _player.health.is_down():
		return false
	if _player.dodge and _player.dodge.is_rolling():
		return false
	if _player.attack and _player.attack.is_attacking():
		return false
	if _player.is_locked_pose():
		return false  # 사다리를 오르거나 타이밍 바를 보는 중
	if _player.is_hidden():
		return false  # 숨어 있는 동안은 안내를 띄우지 않는다 (일어서기 안내는 PlayerHide가 그린다)
	return true


## 닿는 거리 안의 것 중 가장 가까운 하나
func _find() -> Interactable:
	var best: Interactable = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var it := node as Interactable
		if it == null or not it.can_use() or not it.is_visible_in_tree():
			continue
		# 앉아 있으면 '뒤에 숨기' 곳은 안내하지 않는다 (멈추면 저절로 숨고, 머리 위엔 [Ctrl] 일어서기)
		if it is HidingSpot and (it as HidingSpot).hide_kind == "behind" and _player.steps and _player.steps.is_crouched:
			continue
		var d := it.global_position.distance_to(_player.global_position)
		if d <= it.get_range_px() and d < best_d:
			best = it
			best_d = d
	return best


## 키 글자: InputMap의 interact에 붙은 첫 키 (G)
static func key_text(action: String) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := e as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
			return "Esc" if code == KEY_ESCAPE else OS.get_keycode_string(code)
	return "?"


func _draw_text(c: CanvasItem) -> void:
	if current == null:
		return
	draw_prompt(c, current.action, current.get_label(),
		current.global_position + current.prompt_offset + Vector2(0, sin(_time * TAU * bob_hz) * bob_px), font_size)


## 행동 안내 하나 그리기: 키 모양 상자 [Ctrl] + 글자. 숨기의 "일어서기" 안내도 이 함수를 쓴다
static func draw_prompt(canvas: CanvasItem, action: String, label: String, pos: Vector2, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	var key := key_text(action)
	var key_w := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var label_w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pad := 6.0
	var key_box := Vector2(maxf(key_w + pad * 2, 24.0), font_size + 8.0)
	var total := key_box.x + 6.0 + label_w
	var left := pos.x - total / 2.0
	var top := pos.y - key_box.y / 2.0
	# 키 모양 상자 [G]: 짙은 남색 + 얇은 금빛 테두리 (UI 공통 모양)
	var r := Rect2(left, top, key_box.x, key_box.y)
	canvas.draw_rect(r, Color8(20, 24, 44, 228))
	canvas.draw_rect(r, Color(0.88, 0.75, 0.44), false, 2.0)
	canvas.draw_string(font, Vector2(left + (key_box.x - key_w) / 2.0, top + key_box.y - 7.0), key,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 0.94, 0.75))
	# 글자 (검은 테두리로 어디서나 읽히게)
	var text_pos := Vector2(left + key_box.x + 6.0, top + key_box.y - 7.0)
	canvas.draw_string_outline(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.85))
	canvas.draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
