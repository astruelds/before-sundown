@tool
class_name Brawler
extends Undead
## 무리 싸움을 하는 몸 (4장, 임시 색 네모). 편(side)이 다르면 누구와도 싸운다: 약탈자 raider / 마을 사람 villager / 망자 undead / 테오.
## 맞기·쓰러짐·동전은 Undead 것을 쓰고, "누구를 노리나"와 "어떻게 다가가나"만 여기서 정한다.
##   - 0.4초마다 노릴 상대를 다시 고른다: 가까울수록, 끄는 힘(_pull)이 클수록 먼저. 망자는 덩치 큰 두목에게 더 끌린다
##   - 다가가기 → 예고(windup_s) → 휘두름 → 숨 고르기. 두목(sweep)은 휘두른 범위의 모두를 때린다
##   - 약탈자·망자는 십자가 쉼터 안으로 못 들어오고, 그 안에 있는 상대는 노리지 않는다 (undead.json rules)
##   - roof를 주면 그 지붕 위에서만 싸운다 (지붕 2에서 들켰을 때)
## 쓰러진 사람은 사라지지 않고 누워 있다 (약탈자는 낮에 붙잡힌다).

signal downed(who: Brawler, by_teo: bool)

const BRAWLERS := "brawler"
## 마을 사람의 몸이 있는 충돌 층 (9번, 다른 곳에서 안 쓰는 층). 약탈자·망자는 막히지만 테오는 우리 편 사이를 지나간다
const FOLK_LAYER := 1 << 8

## 어느 편인가
@export_enum("raider", "villager", "undead") var side: String = "raider"
@export var is_chief: bool = false
## 밤의 두목: 아무리 때려도 HP가 안 깎이고 밀리지 않는다
@export var unbeatable: bool = false
## 테오만 쫓는다 (밤에 내려온 두목)
@export var only_teo: bool = false
## 이 선(맵 y)보다 북쪽으로는 가지 않는다 (밤의 두목은 망자에 막혀 교회 담까지 못 온다). -INF = 제한 없음
@export var north_limit: float = -INF
## 쓰러지면 떨어뜨리는 물건 (비면 동전만)
@export var loot_id: String = ""
## 밤에는 은화·장비를 못 챙긴다 (loot_rule_ko)
@export var no_loot: bool = false
## data/undead.json 값 대신 쓸 HP·공격력 (0이면 데이터 그대로. 마을 사람용)
@export var own_hp: float = 0.0
@export var own_damage: float = 0.0
## 테오가 아닌 이에게 맞을 때는 HP가 이 비율 밑으로 안 내려간다 (두목은 테오가 쓰러뜨린다)
@export var others_min_hp: float = 0.0
## 두목이 망자를 끄는 힘 (망자가 고를 때 거리를 이만큼 가깝게 친다)
@export var chief_pull: float = 2.5

var roof: RoofHouse = null
var foe: Node2D = null
## 싸움을 멈추고 서 있다 (시작 전)
var hold: bool = false
## 무기를 버렸다 (두목이 쓰러진 뒤)
var yielded: bool = false
var _pick_left: float = 0.0
var _side_left: float = 0.0     # 막혀서 옆으로 돌아가는 시간
var _side_dir: float = 1.0
var _last_by_teo: bool = false
var _told_down: bool = false


## 싸우는 몸 하나를 만든다 (add_child는 부른 쪽에서)
static func create(on_side: String, of_kind: String, at: Vector2, col: Color) -> Brawler:
	var n := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Node
	n.set_script(load("res://scripts/undead/brawler.gd"))
	var b := n as Brawler
	b.side = on_side
	b.kind = of_kind
	b.body_color = col
	b.position = at
	return b


func _init() -> void:
	attack_range_m = 1.1
	windup_s = 0.6
	recover_s = 0.9


func _ready() -> void:
	if side == "villager":
		can_target = false  # 테오가 노릴 수 없다
	super._ready()
	if Engine.is_editor_hint():
		return
	add_to_group(BRAWLERS)
	_pick_left = randf() * 0.4
	if is_chief:
		var k := float(_data.get("scale", 1.2))
		body_size *= k
		hp_bar_y *= k
		attack_range_m = 1.5
		attack_arc_deg = 130.0
		windup_s = 0.8
		recover_s = 1.1
	collision_mask |= FOLK_LAYER
	if side == "villager":
		collision_layer = FOLK_LAYER
		collision_mask &= ~2  # 2번 = 테오
	if roof:
		collision_layer = 0
		collision_mask = 0
		z_index = 1


func _load_data() -> void:
	super._load_data()
	if own_hp > 0.0:
		max_hp = own_hp
		hp = own_hp
	if own_damage > 0.0:
		_base_damage = own_damage
		_apply_time_rules()


func is_human() -> bool:
	return side != "undead"


# ---------------------------------------------------------------- 몰래 다가가기 규칙은 쓰지 않는다

func _on_noise(_at: Vector2, _radius_px: float) -> void: pass
func hear(_at: Vector2, _look_s: float) -> void: pass
func alert_to(_at: Vector2) -> void: pass
func settle_near(_at: Vector2) -> void: pass
func sees_player_now() -> bool: return false
func eye_offsets() -> Array[Vector2]: return [] if is_human() else super.eye_offsets()


func is_undead() -> bool:
	return side == "undead"


func awareness() -> String:
	return "alerted"  # 모두 싸우는 중: 감은 눈을 띄우지 않는다


## 시작 전에 서 있거나 무기를 버린 몸, 상대가 없는 몸은 싸우는 중이 아니다. 마을 사람은 우리 편
func is_in_fight() -> bool:
	return side != "villager" and not hold and not yielded and is_instance_valid(foe)


# ---------------------------------------------------------------- 상대 고르기

## n에 형식을 적지 않는다: 먼지가 되어 이미 사라진 몸이 들어올 수 있다
func _is_foe(n: Variant) -> bool:
	if not is_instance_valid(n) or n == self:
		return false
	if n is Player:
		var p := n as Player
		if side == "villager" or (p.health and p.health.is_down()):
			return false
		if roof:
			return p.is_elevated() and roof.roof_rect().grow(6).has_point(p.global_position)
	elif n is Brawler:
		var b := n as Brawler
		if only_teo or b.side == side or b.state == State.DEAD or b.hp <= 0.0 or b.yielded:
			return false
		if side == "villager" and b.is_chief:
			return false  # 두목은 테오가 맡는다
	else:
		return false
	return side == "villager" or ShelterCross.find_at(get_tree(), n.global_position) == null


## 끄는 힘: 클수록 멀어도 먼저 노린다
func _pull(n: Node2D) -> float:
	if n is Player:
		return 2.0 if is_chief else (0.8 if side == "undead" else 0.6)
	var b := n as Brawler
	match side:
		"undead":
			return chief_pull if b.is_chief else 1.0
		"villager":
			return 1.4 if b.side == "raider" else 1.0
	if is_chief:
		return 1.0 if b.side == "undead" else 0.4
	return 1.4 if b.side == "villager" else 1.0


func _pick_foe() -> void:
	var all: Array[Node2D] = [_player]
	for n in get_tree().get_nodes_in_group(BRAWLERS):
		all.append(n as Node2D)
	# 두목은 망자 둘 이상에게 둘러싸이면 그쪽을 먼저 벤다 (그동안 등이 빈다)
	var crowd: Array[Node2D] = []
	if is_chief:
		for n in all:
			if n is Brawler and (n as Brawler).side == "undead" and _is_foe(n) and global_position.distance_to(n.global_position) < 2.0 * NoiseBus.METER:
				crowd.append(n)
	var from := crowd if crowd.size() >= 2 else all
	var best: Node2D = null
	var best_score := INF
	for n in from:
		if not _is_foe(n):
			continue
		var score := global_position.distance_to(n.global_position) / _pull(n)
		if score < best_score:
			best_score = score
			best = n
	foe = best


# ---------------------------------------------------------------- 싸우기

func _act(delta: float) -> void:
	_find_player()
	_ai_time += delta
	velocity = Vector2.ZERO
	if hold or yielded:
		return
	match ai:
		AI.WINDUP:
			if _ai_time >= windup_s:
				_set_ai(AI.SWING)
				_strike()
		AI.SWING:
			if _ai_time >= swing_s:
				_set_ai(AI.RECOVER)
		AI.RECOVER:
			if _ai_time >= recover_s:
				_set_ai(AI.CHASE)
		_:
			_pick_left -= delta
			if _pick_left <= 0.0 or not _is_foe(foe):
				_pick_left = 0.4
				_pick_foe()
			if foe == null:
				return
			var hb := foe.get_node("Hurtbox") as Hurtbox
			if _reaches(hb):
				_facing = (hb.get_center() - _center()).normalized()
				_set_ai(AI.WINDUP)
			else:
				_go(foe.global_position, delta)
	if roof:
		var r := roof.roof_rect()
		global_position = global_position.clamp(r.position, r.end)


func _reaches(hb: Hurtbox) -> bool:
	if roof == null and hb.get_parent() is Player and _too_high():
		return false
	return _center().distance_to(hb.get_center()) <= _reach_px() + hb.radius


## 그쪽으로 걷는다. 막히면 잠깐 옆으로 돌아간다
func _go(goal: Vector2, delta: float) -> void:
	if north_limit > -INF:
		goal.y = maxf(goal.y, north_limit)
	var to := goal - global_position
	if to.length() < 4.0:
		return
	_facing = to.normalized()
	velocity = _facing * speed
	if _side_left > 0.0:
		_side_left -= delta
		velocity = _facing.rotated(_side_dir * PI / 2.2) * speed
	if side != "villager":
		velocity = ShelterCross.keep_out(get_tree(), global_position, velocity, delta, goal)
	if roof:
		global_position += velocity * delta
		return
	var want := velocity.length()
	move_and_slide()
	if _side_left <= 0.0 and want > 1.0 and get_slide_collision_count() > 0 and get_real_velocity().length() < want * 0.4:
		_side_left = randf_range(0.4, 0.9)
		_side_dir = 1.0 if randf() < 0.5 else -1.0


## 휘두르는 순간: 보통은 노린 상대 하나, 두목은 범위 안의 모두
func _strike() -> void:
	if not is_instance_valid(foe):
		foe = null
	var list: Array[Node2D] = [foe]
	if is_chief:
		list = [_player]
		for n in get_tree().get_nodes_in_group(BRAWLERS):
			list.append(n as Node2D)
	for n in list:
		if not _is_foe(n):
			continue
		var hb := n.get_node("Hurtbox") as Hurtbox
		var to := hb.get_center() - _center()
		if not _reaches(hb) or absf(_facing.angle_to(to)) > deg_to_rad(attack_arc_deg) / 2.0:
			continue
		var dir := to.normalized()
		hb.take_hit({"damage": damage, "dir": dir, "from": _center(), "step": 1, "crit": false, "grade": "normal",
			"push_m": 0.3 if is_chief else 0.0, "knockdown": false, "attacker": self,
			"hit_point": HitFeel.hit_point(hb.get_center(), hb.radius, dir)})


# ---------------------------------------------------------------- 맞기·쓰러짐

func _on_hit_taken(info: Dictionary) -> void:
	var by := info.get("attacker") as Node
	if yielded or (by is Player and side == "villager") or (by is Brawler and (by as Brawler).side == side):
		return  # 같은 편·항복한 사람은 때리지 않는다
	_last_by_teo = by is Player
	super._on_hit_taken(info)
	# 두목은 테오에게 맞을 때만 굳는다 (여럿에게 맞아 아무것도 못 하는 일이 없게)
	if unbeatable or (is_chief and not _last_by_teo):
		_hitstop_left = 0.0
		_stun_left = 0.0
		_push_left = 0.0
		_pending_fly = false


func _adjust_damage(info: Dictionary) -> float:
	if unbeatable:
		return 0.0
	var dmg := super._adjust_damage(info)
	if others_min_hp > 0.0 and not (info.get("attacker") is Player):
		dmg = minf(dmg, maxf(0.0, hp - max_hp * others_min_hp))
	return dmg


func _on_hit(info: Dictionary) -> void:
	if unbeatable or (is_chief and not _last_by_teo):
		return
	super._on_hit(info)
	if hp <= 0.0 and not _will_revive and not _told_down:
		_told_down = true
		set_deferred("collision_layer", 0)  # 쓰러진 몸은 길을 막지 않는다
		downed.emit(self, _last_by_teo)


func _fall_cue() -> String:
	return "fall_body" if is_human() else super._fall_cue()


func _on_dead_process(delta: float) -> void:
	if not is_human():
		super._on_dead_process(delta)
		return
	if _coins_dropped or side == "villager" or no_loot:
		return
	_coins_dropped = true
	_drop_coins()
	if loot_id != "":
		var it := ForagePickup.new()
		it.item_id = loot_id
		it.max_count = 1
		get_parent().add_child(it)
		it.global_position = global_position + Vector2(0, 26)


## 두목이 쓰러졌다: 무기를 버리고 두 손을 든다
func give_up() -> void:
	if state == State.DEAD or hp <= 0.0:
		return
	yielded = true
	velocity = Vector2.ZERO
	remove_from_group("targetable")
	_set_ai(AI.WANDER)


# ---------------------------------------------------------------- 임시 그림

func _draw_shape(white: float, dark: float) -> void:
	if not is_human():
		super._draw_shape(white, dark)
		return
	var line := Color(0.15, 0.1, 0.08)
	var col := body_color
	if state == State.STAND and ai == AI.WINDUP:
		col = col.lerp(Color(0.95, 0.85, 0.3), 0.6)
	elif state == State.STAND and ai == AI.SWING:
		col = col.lerp(Color(0.9, 0.2, 0.15), 0.6)
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var w := body_size.x
	var h := body_size.y
	var body_h := h * 0.68
	draw_rect(Rect2(-w / 2, -body_h, w, body_h), col)
	draw_rect(Rect2(-w / 2, -body_h, w, body_h), line, false, 1.0)
	draw_circle(Vector2(0, -body_h - h * 0.15), h * 0.19, Color(0.87, 0.72, 0.6).darkened(dark).lerp(Color.WHITE, white))
	if state != State.STAND:
		return
	if yielded:
		for x: float in [-1.0, 1.0]:  # 두 손 들기
			draw_line(Vector2(x * w / 2, -body_h + 6), Vector2(x * (w / 2 + 6), -h - 10), col.darkened(0.2), 4.0)
		return
	var hand := Vector2((1.0 if _facing.x >= 0.0 else -1.0) * w / 2, -body_h * 0.7)
	var tip := hand + _facing * 26.0
	if ai == AI.WINDUP:
		tip = hand + Vector2(0, -34)
	elif ai == AI.SWING:
		tip = hand + _facing * 40.0
	draw_line(hand, tip, Color(0.45, 0.32, 0.2), 4.0)
	draw_circle(tip, 6.0 if is_chief else 4.0, Color(0.65, 0.66, 0.7))
