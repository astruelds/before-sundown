class_name PlayerBlock
extends Node2D
## 막기 (1-7a). Player 장면의 자식 "Block"으로 붙는다. F(block)를 누르고 있으면 커서 쪽을 막는다.
## 규칙 (data/shields.json block_rules, CLAUDE.md 9절 "전투"):
##   - 막는 쪽(커서 방향) 앞 90° 안에서 온 공격만 막는다. 뒤·옆에서 맞으면 그대로.
##   - 방패로 막으면 HP 손실 0. 대신 방패가 공격력 ÷ (막기 점수 × 100)만큼 닳는다 (0.2~5). 0이면 부서져 못 막는다.
##     밤에 성물이 아닌 방패는 두 배로 닳는다.
##   - 방패가 없으면 무기를 두 손으로 가로 들고 막는다: 피해의 50%를 받는다. 무기는 닳지 않는다.
##   - 패링 (세키로식, 2026-12-14): F를 누른 지 0.2초 안에 맞으면 패링 성공 (PlayerParry.succeed: 피해 0, 적 1초 휘청,
##     반격 기회, "PARRY!"). 그보다 오래 누르고 있으면 막기.
##   - 막는 동안 걷기 절반, 공격 못 함.

## 막는 동안 걷는 속도 배율 (game_data.md "막는 동안은 걷는 속도가 절반")
@export_range(0.0, 1.0, 0.05) var walk_mult: float = 0.5
## 막는 범위 (앞쪽 각도)
@export var guard_arc_deg: float = 90.0
## 막는 자세 그림: 몸통에서 앞으로 얼마나 나가 있나 (px)
@export var guard_distance: float = 14.0

var _player: Player
var _blocking: bool = false
var _dir: Vector2 = Vector2.DOWN
var _since_press: float = 99.0     # F를 누른 뒤 지난 시간 (튕겨내기 판정)
var _flash_left: float = 0.0       # 막았을 때 반짝 (그림)
var _flash_color: Color = Color.WHITE


func _ready() -> void:
	_player = get_parent() as Player
	position = _player.aim_origin


func is_blocking() -> bool:
	return _blocking


func get_block_dir() -> Vector2:
	return _dir


func _rules() -> Dictionary:
	return GameData.shields_all.get("block_rules", {})


## 지금 손에 든 방패 (data 정보 + 지금 내구도). 무기를 들었으면 빈 Dictionary.
## 테오는 하나만 든다: 손에 무기가 없고 방패 칸이 차 있으면 방패를 든 것.
func get_hand_shield() -> Dictionary:
	if not GameState.equipment.get("hand_weapon", {}).is_empty():
		return {}
	var slot: Dictionary = GameState.equipment.get("shield", {})
	if slot.is_empty():
		return {}
	var data := GameData.get_shield(slot.get("id", ""))
	if data.is_empty():
		return {}
	if not slot.has("durability"):
		slot["durability"] = float(data.get("durability", 30))  # 처음 들 때 새것
	return data


func _physics_process(delta: float) -> void:
	_since_press += delta
	if _flash_left > 0.0:
		_flash_left -= delta
	if Input.is_action_just_pressed("block"):
		_since_press = 0.0
	# 구르는 동안은 막지 못한다 (F를 누르고 있으면 구르기가 끝나자마자 다시 막음)
	_blocking = Input.is_action_pressed("block") and not (_player.dodge and _player.dodge.is_rolling()) \
		and not (_player.health and _player.health.is_down()) and not _player.is_hidden() \
		and not _player.combat_locked_by_sneak() \
		and not (_player.stamina and _player.stamina.is_out_of_breath()) \
		and not (_player.attack and not _player.attack.can_cancel())  # 숨 고르는 중·타격 프레임 전엔 막지 못함
	if _blocking:
		_dir = _player.get_aim_direction()
	queue_redraw()


## 테오가 맞기 직전에 부른다. info를 고쳐(피해 줄이기) 돌려주고, "block" 칸에 결과를 적는다:
##   "hit" 안 막음 / "shield" 방패로 막음 / "weapon" 무기로 막음 / "parry" 패링
func filter_hit(info: Dictionary) -> Dictionary:
	info["block"] = "hit"
	var rushing := _player.rush != null and _player.rush.is_rushing()  # 대쉬 차징: 앞은 방패로 막은 셈
	if not _blocking and not rushing:
		return info
	if rushing:
		if get_hand_shield().is_empty():
			return info
		_dir = _player.rush.dir()
	if info.get("unblockable", false):  # 잡기·물기
		return info
	var from: Vector2 = info.get("from", global_position)
	var to_attacker := from - global_position
	if to_attacker.length() > 0.5 and abs(_dir.angle_to(to_attacker)) > deg_to_rad(guard_arc_deg) / 2.0:
		return info  # 앞 90° 밖 (뒤·옆)

	var rules := _rules()
	var parry: Dictionary = rules.get("parry", {})
	var dmg := float(info.get("damage", 0.0))
	# 패링 (세키로식, 2026-12-14): F를 맞기 직전 0.2초 안에 누르기 시작했다 → 우클릭 패링과 똑같이 성공
	if not rushing and _since_press <= float(parry.get("window_s", 0.2)):
		if _player.parry:
			_player.parry.succeed(info, _since_press)
		else:
			info["damage"] = dmg * float(parry.get("damage_taken", 0.0))
			info["block"] = "parry"
		_flash(Color(0.75, 0.92, 1.0))
		_spend("parry")  # 패링 3
		return info
	if _player.parry and not rushing:
		_player.parry.note_too_early(_since_press)  # 막기는 됐지만 패링엔 너무 일찍 누름
	# 방패로 막기 (부서지지 않았을 때)
	var shield := get_hand_shield()
	var slot: Dictionary = GameState.equipment.get("shield", {})
	if not shield.is_empty() and float(slot.get("durability", 0.0)) > 0.0:
		info["damage"] = dmg * float(rules.get("shield_block_hp_loss", 0))
		var block_score := float(shield.get("block", 0.4)) * 100.0
		var wear: float = clampf(dmg / block_score, float(rules.get("wear_min", 0.2)), float(rules.get("wear_max", 5)))
		if GameState.is_night and not shield.get("holy", false):
			# 밤엔 성물이 아닌 방패의 막기 점수가 절반 → 두 배로 닳음 (undead.json rules.night)
			wear /= float(GameData.undead_all.get("rules", {}).get("night", {}).get("non_holy_shield_block_mult", 0.5))
		slot["durability"] = maxf(0.0, float(slot["durability"]) - wear)
		info["block"] = "shield"
		info["shield_left"] = slot["durability"]
		_flash(Color.WHITE)
		_spend("block_hit")  # 막아서 맞기 6
		return info
	# 무기로 막기
	info["damage"] = dmg * float(rules.get("weapon_block_damage_taken", 0.5))
	info["block"] = "weapon"
	_flash(Color(0.85, 0.85, 0.85))
	_spend("block_hit")
	return info


func _spend(action: String) -> void:
	if _player.stamina:
		_player.stamina.spend(_player.stamina.cost_of(action))


func _flash(color: Color) -> void:
	_flash_left = 0.1 if HitFeel.flash_mult() > 0.0 else 0.0  # 설정 "번쩍임"을 끄면 반짝이지 않는다
	_flash_color = Color(0.58, 0.42, 0.25).lerp(color, HitFeel.flash_mult())


## 막는 자세 (임시 그림): 커서 쪽 앞에 무기를 가로로 든 막대, 방패면 둥근 판
func _draw() -> void:
	if not _blocking:
		return
	var center := _dir * guard_distance
	var side := _dir.orthogonal()
	var flash := _flash_left > 0.0
	if not get_hand_shield().is_empty():
		var c := Color(0.55, 0.38, 0.22) if not flash else _flash_color
		draw_circle(center, 11.0, Color(0.15, 0.1, 0.06))
		draw_circle(center, 10.0, c)
		draw_circle(center, 3.0, Color(0.7, 0.7, 0.72))  # 가운데 쇠 장식
	else:
		var c2 := Color(0.6, 0.45, 0.28) if not flash else _flash_color
		draw_line(center - side * 16.0, center + side * 16.0, Color(0.15, 0.1, 0.06), 6.0)
		draw_line(center - side * 15.0, center + side * 15.0, c2, 4.0)
	# 막는 범위 (앞 90°) 옅은 호
	var half := deg_to_rad(guard_arc_deg) / 2.0
	draw_arc(Vector2.ZERO, guard_distance + 8.0, _dir.angle() - half, _dir.angle() + half, 12,
		Color(1, 1, 1, 0.25 if not flash else 0.8), 2.0)
