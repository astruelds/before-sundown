class_name PlayerHide
extends Node2D
## 숨기 (1-12-1 2단계). 테오(Player)의 자식 노드 "Hide" (Player._ready에서 만든다).
## 규칙 (docs/game_data.md "숨기", data/player.json hiding):
##   - (2026-12-17) Ctrl 앉기·일어서기는 PlayerSteps가 맡는다. 여기는 숨은 상태만:
##     뒤에 숨기(behind): 숨을 곳 뒤에서 앉아 멈추면 저절로. 망자와 테오 사이에 물건이 있어야 가려진다 (Undead._can_see_player)
##     속에 숨기(inside): 0.5초 동안 들어가며 작은 소리(2m) → 어느 쪽에서도 안 보인다. 나오면 들어간 자리로.
##       들어가는 0.5초를 본 망자는 그 숨을 곳으로 와서 둘레를 뒤진다 (Undead.search_spot)
##   - 숨어 있는 동안: 움직이지 못하고, 공격·막기·패링·구르기·G를 못 한다. 몸이 어두워진다 (modulate 0.8, CLAUDE.md)
##   - 앉으면 키가 낮아져 낮은 물건(6번 층 props)에도 가려진다. 서 있으면 큰 물건(1번 층 world)만 가린다
##   - 다시 Ctrl = 일어서기. 이동 키 = 숨기만 풀고 앉은 채 살금 걷기 (소리 없음)
##   - 숨으면 저절로 숨을 참는다 (player.json breath): 숨 게이지 8초 × (1 + 숨 포인트%), 한도 16초.
##     게이지가 다 닳으면 **무조건 일어서며 헉헉**(gasp 소리) → 6m 안 망자가 바로 알아채고 쫓아온다.
##     닳기 전에 Ctrl·이동으로 일어서면 조용하다. 서 있으면 4초 만에 다시 가득 찬다.
##     마지막 2초는 몸이 1px 좌우로 떨린다 (CLAUDE.md "오래 참으면 1픽셀 좌우 떨림")
##   - 숨어 있는 동안 퀵슬롯(밤눈 포션 등)의 시간도 멈춘다 (CLAUDE.md "숨어 있으면 모두 멈춤")

## 숨어 있는 동안 몸 밝기 (CLAUDE.md "숨기 중: 테오 modulate 0.8로 어둡게")
@export var hidden_brightness: float = 0.8
## 앉은 몸 키 배율 (그림·형체 크기)
@export var crouch_height: float = 0.5
## 숨 참기가 이만큼(초) 남으면 몸이 떨린다
@export var shake_last_s: float = 2.0
## 숨 게이지 한도 (초). player.json "숨 16초" 총합 한도
@export var breath_cap_s: float = 16.0

var breath_left: float = 0.0  # 숨 게이지 남은 초 (_ready에서 가득)

var spot: HidingSpot = null   # 지금 숨어 있는 곳 (없으면 null)
var _player: Player
var _inside: bool = false     # 속에 들어가 있다 (다 들어간 뒤)
var _enter_left: float = 0.0  # 속에 들어가는 중 남은 시간 (0.5초)
var _entry_pos: Vector2       # 들어가기 전 자리 (나올 때 돌아옴)
var _crouch_x: float = 0.0    # 앉은 자리 x (떨림 기준)
var _watchers: Array[Undead] = []  # 속에 들어가는 동안 테오를 본 망자들 (다 들어가면 그 자리를 뒤진다)


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true  # 일어서기 안내를 세상 좌표로 그린다
	OverHead.attach_text(self, _draw_text)
	breath_left = breath_max()
	_add_vision_cones.call_deferred()


## 망자 시야 부채꼴(숨어 있을 때만 그림)과 소리 물결을 맵에 붙인다: 캐릭터 아래·바닥 위 (GroundFx)
func _add_vision_cones() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var rings := NoiseRings.new()  # 소리 물결 (hiding.noise_ring.style)
	rings.name = "NoiseRings"
	GroundFx.put_under_characters(root, rings)
	var cones := VisionCones.new()  # 망자 시야 (hiding.detection.cone_style)
	cones.name = "VisionCones"
	cones.player = _player
	GroundFx.put_under_characters(root, cones)

func _rules() -> Dictionary:
	return GameData.player.get("breath", {})


## 숨 게이지 최대 (초) = 8 × (1 + 숨 포인트 효과), 16초 한도
func breath_max() -> float:
	var bonus := GameData.stat_bonus("breath", int(GameState.own_stats.get("breath", 0)))
	return minf(float(_rules().get("hold_seconds", 8.0)) * (1.0 + bonus), breath_cap_s)


## 지금 숨을 참는 중인가 (숨어 있으면 저절로)
func is_holding_breath() -> bool:
	return is_hidden() and bool(_rules().get("auto_when_hidden", true))


## 숨어 있는가 (앉아 있거나, 속에 있거나, 들어가는 중)
func is_hidden() -> bool:
	return spot != null


## 속에 다 들어가 있다: 어느 쪽에서도 안 보인다
func is_inside() -> bool:
	return _inside


## 뒤에 숨기로 앉아 있다: 낮은 물건에도 가려진다
func is_crouching() -> bool:
	return spot != null and not _inside and _enter_left <= 0.0


func _kind_rules(k: String) -> Dictionary:
	return GameData.player.get("hiding", {}).get("spot_kinds", {}).get(k, {})


## 숨기를 풀 수 있나 (속에 들어가는 0.5초 동안은 못 나온다)
func can_leave() -> bool:
	return _enter_left <= 0.0


## 숨는다: behind = 그 자리에 앉기, inside = 0.5초 동안 들어가기
func hide_in(s: HidingSpot) -> void:
	if is_hidden() or not _can_hide():
		return
	spot = s
	_player.velocity = Vector2.ZERO
	_crouch_x = _player.global_position.x
	_player.modulate = Color(hidden_brightness, hidden_brightness, hidden_brightness, _player.modulate.a)
	if _player.attack:
		_player.attack.reset_combo()
	if s.hide_kind == "inside":
		var k := _kind_rules("inside")
		_enter_left = float(k.get("enter_s", 0.5))
		_watchers.clear()
		_entry_pos = _player.global_position
		NoiseBus.make_noise(_player.global_position, float(k.get("noise_m", 2)))  # 부스럭 (2m)
		print("숨는 중: %s 속으로 들어감" % s.name)
	else:
		print("숨음: %s 옆에 앉음" % s.name)
	_player.queue_redraw()


## 다 들어갔다: 속 자리로 옮기고, 그 물건과는 부딪히지 않게 한다
func _finish_enter() -> void:
	_inside = true
	_player.add_collision_exception_with(spot.cover_body())
	_player.global_position = spot.inside_point()
	_crouch_x = _player.global_position.x
	for u in _watchers:
		if is_instance_valid(u):
			u.search_spot(spot.global_position)
	_watchers.clear()
	_player.queue_redraw()
	print("숨음: %s 속" % spot.name)


## 숨기를 푼다 (속에서 나오면 들어간 자리로). 앉아 있을지는 PlayerSteps.is_crouched가 정한다
func stand_up() -> void:
	if not is_hidden():
		return
	if _inside or _enter_left > 0.0:
		if _inside and is_instance_valid(spot):
			_player.remove_collision_exception_with(spot.cover_body())
		_player.global_position = _entry_pos
	_inside = false
	_enter_left = 0.0
	spot = null
	_player.modulate = Color(1, 1, 1, _player.modulate.a)
	_player.queue_redraw()
	queue_redraw()  # 숨 게이지 지우기
	print("숨기 풂")


## 숨을 수 있는 때: 쓰러지거나 구르거나 공격 중이 아닐 때 (달리던 중이면 멈추고 숨는다)
func _can_hide() -> bool:
	var p := _player
	if p.health and p.health.is_down():
		return false
	if p.dodge and p.dodge.is_rolling():
		return false
	if p.attack and p.attack.is_attacking():
		return false
	return p.pose == ""


func _physics_process(delta: float) -> void:
	if not is_hidden():
		queue_redraw()  # 앉아 있으면 머리 위 [Ctrl] 일어서기
		# 서 있으면 recover_seconds(4초) 만에 다시 가득
		breath_left = minf(breath_max(), breath_left + breath_max() / float(_rules().get("recover_seconds", 4.0)) * delta)
		return
	if _enter_left > 0.0:
		for body in get_tree().get_nodes_in_group("targetable"):  # 들어가는 걸 보는 망자가 있나
			var u := body as Undead
			if u and not _watchers.has(u) and u._can_see_player():
				_watchers.append(u)
		_enter_left -= delta
		if _enter_left <= 0.0:
			_finish_enter()
	if is_holding_breath():
		breath_left = maxf(0.0, breath_left - delta)
		_player.global_position.x = _crouch_x + (1.0 if int(breath_left * 30.0) % 2 == 0 else -1.0) \
			* (1.0 if breath_left <= shake_last_s else 0.0)  # 마지막 2초 1px 떨림
		if breath_left <= 0.0:
			_gasp()
			return
	if not is_instance_valid(spot) or (_player.health and _player.health.is_down()):
		stand_up()  # 숨을 곳이 없어졌거나 쓰러졌다
		return
	queue_redraw()


## 숨이 다했다: 무조건 일어서며 헉헉 → 6m 안 망자가 알아채고 쫓아온다 (breath.on_empty)
func _gasp() -> void:
	if _player.steps:
		_player.steps.set_crouched(false)  # 무조건 일어선다
	stand_up()
	_player.make_noise("gasp")
	var on_empty: Dictionary = _rules().get("on_empty", {})
	var r := float(on_empty.get("nearby_undead_alerted_m", 6)) * NoiseBus.METER
	var n := 0
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u and u.global_position.distance_to(_player.global_position) <= r:
			u.alert_to(_player.global_position)
			n += 1
	print("숨이 다했다! 헉헉 — 망자 %d마리가 알아챔" % n)


## 숨어 있는 동안 머리 위에 "[Ctrl] 일어서기"와 숨 게이지
## (나중에 아이템 바가 생기면 게이지는 바 위로 옮긴다: player.json item_bar.breath_gauge)
func _draw_text(c: CanvasItem) -> void:
	if not is_hidden():
		_draw_crouch_prompt(c)
		return
	var head := _player.global_position + Vector2(0, -_player.body_size.y * crouch_height - 30)
	if is_instance_valid(spot) and (_inside or _enter_left > 0.0):
		head = spot.global_position + spot.prompt_offset
	PlayerInteract.draw_prompt(c, "crouch", tr("PROMPT_STAND_UP"), head, 18)
	# 숨 게이지: 하늘색 막대, 2초 남으면 빨강
	var w := 48.0
	var r := Rect2(head.x - w / 2, head.y + 18, w, 5)
	var ratio := clampf(breath_left / maxf(0.01, breath_max()), 0.0, 1.0)
	c.draw_rect(r.grow(1), Color(0.05, 0.06, 0.12, 0.85))
	c.draw_rect(Rect2(r.position, Vector2(w * ratio, r.size.y)),
		Color(0.9, 0.25, 0.2) if breath_left <= shake_last_s else Color(0.55, 0.8, 1.0))


## 앉아 있을 때(숨지 않음·살금 걷기) 머리 위 "[Ctrl] 일어서기". 속에 숨는 곳 옆이면 그 안내([Ctrl] 속에 숨기)가 대신 뜬다
func _draw_crouch_prompt(c: CanvasItem) -> void:
	if _player.steps == null or not _player.steps.is_crouched:
		return
	if _player.interact and _player.interact.current is HidingSpot:
		return
	var head := _player.global_position + Vector2(0, -_player.body_size.y * crouch_height - 30)
	PlayerInteract.draw_prompt(c, "crouch", tr("PROMPT_STAND_UP"), head, 18)
