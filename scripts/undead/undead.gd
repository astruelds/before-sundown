@tool
class_name Undead
extends HitBody
## 기본 망자 (1-5). 그림 대신 초록 네모. 수치는 data/undead.json의 망자 종류(kind, 기본 veil_farmer = 농부 망자).
## 맞는 동작(번쩍·멈춤·경직·밀림·넘어짐)은 HitBody가 하고, 여기서는 "생각"(상태 기계)과 공격, 그림을 맡는다.
##
## 상태 기계: 지금 하는 일(상태)을 하나만 갖고, 정해진 조건에서만 다른 상태로 넘어간다.
##   배회 WANDER ──테오가 보임──▶ 추격 CHASE ──가까움──▶ 예고 WINDUP(0.5초) ▶ 휘두름 SWING ▶ 숨 고르기 RECOVER ▶ 추격
##   추격 ──놓침──▶ 수색 SEARCH (놓친 곳 둘레 6~10초) ──못 찾음──▶ 배회
##   어느 상태든 맞으면 → 하던 공격이 끊기고 추격 (때린 쪽을 안다)
## 넘어짐·쓰러짐(DOWN)은 HitBody의 몸 상태(FLY·LIE·DEAD)가 맡는다. 낮 규칙: HP 0이면 쓰러져 2초 뒤 흐려지며 사라짐.
## 밤 규칙 (1-12, undead.json rules.night, weapons.json holy_rule, 2026-12-15):
##   공격력은 낮·밤 모두 그대로. 밤의 망자는 공격 ×1.3, 방어 +15%.
##   보통 무기 → HP 0이면 넘어질 뿐, 4초 뒤 HP 가득 다시 일어난다.
##   성물(신성 무기, 성수·성유 켠 무기) → 공격력 × (1 + 신성 옵션, 낮엔 30%), HP 0이면 완전히 쓰러진다.
##   넘어져 있는 동안 성물이나 십자가 목걸이로 치면 그 자리에서 끝난다.

enum AI { WANDER, CHASE, SEARCH, WINDUP, SWING, RECOVER }

## 망자 종류 (data/undead.json 맨 위 이름)
@export var kind: String = "veil_farmer"

@export_group("공격")
## 공격이 닿는 거리 (미터). undead.json에 아직 없어 여기서 정한다.
@export var attack_range_m: float = 1.0
## 휘두르는 각도 (테오가 이 부채꼴 안에 있어야 맞음)
@export var attack_arc_deg: float = 100.0
## 팔을 드는 예고 시간 (초). CLAUDE.md "망자 공격: 팔을 드는 예고 동작(0.5초)"
@export var windup_s: float = 0.5
## 휘두르는 시간 (이 동안 맞은 판정 1번)
@export var swing_s: float = 0.15
## 휘두른 뒤 숨 고르기 (이 틈에 반격)
@export var recover_s: float = 0.7

## 방패가 막는 앞쪽 각도 (도, 시험값)
@export var shield_arc_deg: float = 120.0

@export_group("움직임")
## 배회: 처음 자리에서 이 반지름 안을 천천히 걷는다 (미터)
@export var wander_radius_m: float = 3.0
## 배회 걸음 = 추격 속도 × 이 배율
@export var wander_speed_mult: float = 0.5
## 수색 시간 (초): 이 사이에서 무작위로
@export var search_time_min: float = 6.0
@export var search_time_max: float = 10.0
## 수색: 놓친 곳 둘레 이 반지름 안을 돌아다님 (미터)
@export var search_radius_m: float = 2.0
## 순찰 길 (세상 좌표 점들). 비어 있으면 집 둘레를 아무렇게나 배회, 있으면 점을 차례로 돌고 끝에서 처음으로
@export var patrol_points: PackedVector2Array = PackedVector2Array()
## 순찰 점마다 서서 둘러보는 시간 (초)
@export var patrol_wait_s: float = 1.5

@export_group("알아채기")
## 이만큼(초) 넘게 테오를 보면 붉은 눈(추격). 그 전에는 노란 눈으로 그쪽으로 다가온다 (hiding.detection.suspicious_ko)
## 0이면 데이터 값(player.json hiding.detection.alert_after_s, 1.5초)을 쓴다. 이 망자만 다르게 하려면 숫자를 넣는다
@export var alert_after_s: float = 0.0
## 안 보이는 동안 본 시간이 줄어드는 빠르기 (초당). 잠깐씩 여러 번 보이면 쌓인다
@export var see_decay_per_s: float = 0.5
## 소리를 듣고 그 자리에 닿은 뒤 두리번거리는 시간 (초, hiding.awareness_icons.heard_ko)
@export var heard_look_s: float = 3.0
## 속에 들어가는 걸 본 숨을 곳을 뒤지는 시간 (초)
@export var spot_search_s: float = 8.0

## 쓰러진 뒤 먼지가 되기 시작할 때까지 (초)
@export var dust_wait_s: float = 0.5
## 알아채기 전에 뒤에서 치면 한 번에 쓰러진다 (8장 기습, quests.json M08)
@export var ambush_kill: bool = false
var _ambush_left: float = 0.0
var _ambush_facing: Vector2 = Vector2.RIGHT

@export_group("그림 (임시 네모)")
@export var body_size: Vector2 = Vector2(26, 52):
	set(v): body_size = v; queue_redraw()
@export var body_color: Color = Color(0.36, 0.55, 0.32):
	set(v): body_color = v; queue_redraw()

var ai: AI = AI.WANDER
var damage: float = 10.0
var _base_damage: float = 10.0    # 낮 약함(day_weakness)을 곱하기 전 공격력
var speed: float = 32.0           # 지금 걷는 빠르기 (px/초)
var sight_px: float = 192.0

var _data: Dictionary = {}
var _player: Node2D
var _player_hurtbox: Hurtbox
var _home: Vector2
var _goal: Vector2                # 배회·수색 때 걸어갈 곳
var _wait_left: float = 0.0       # 배회 중 멈춰 서 있는 시간
var _ai_time: float = 0.0         # 지금 상태가 된 뒤 지난 시간
var _search_left: float = 0.0
var _last_seen: Vector2
var _facing: Vector2 = Vector2.DOWN
var _swing_done: bool = false
var _fade: float = 0.0            # 사라지기 (0 → 1)
var _lure: Node2D = null          # 지금 끌려가는 불빛 (켜진 모닥불)
var _lure_check: float = 0.0      # 불빛 찾기 간격
var _lure_fast: bool = false      # 불빛이 가까워(attracts_undead_m 안) 달려가는 중
var _caution_left: float = 0.0    # 경계 남은 시간 (돌·횃불에 꾀인 뒤 30초, hiding.caution)
var _caution_spot: Vector2 = Vector2.INF  # 꾀였던 미끼 자리
var _search_center_radius_m: float = 0.0  # 지금 수색 반경 (0이면 search_radius_m)
var _last_holy: bool = false      # 마지막으로 맞은 공격이 성물이었나 (밤 규칙)
var _last_finish: bool = false
var _see_time: float = 0.0        # 테오를 본 시간 (1초 넘으면 추격)
var _patrol_i: int = 0            # 지금 가는 순찰 점 번호
var _heard_only: bool = false     # 소리만 듣고 찾으러 가는 중 (노란 귀). 테오를 보면 false
var _go_first: bool = false       # 수색 자리까지 먼저 걸어간다 (닿은 뒤부터 두리번 시간이 준다)    # 마지막 공격이 넘어진 망자를 끝낼 수 있나 (성물·십자가 목걸이)
var _revive_s: float = 4.0     # 넘어진 뒤 다시 일어나기까지 (고대 십자가를 차고 때리면 6초)
var _will_revive: bool = false    # 밤에 보통 무기로 넘어졌다: 다시 일어난다
var _fire_scared_s: float = 0.0   # 보통 짐승: 불빛 가장자리에서 서성인 시간
var _fleeing_fire: bool = false   # 보통 짐승: 불을 무서워해 물러나는 중
var _dust: float = 0.0            # 먼지가 되는 중 (0 → 1)
var _shield_up: bool = false      # 앞을 막는 방패를 들고 있다 (undead.json shield_front)
var _shield_crack: float = 0.0    # 방패에 간 금 (1 = 부서짐)
var _shield_flash: float = 0.0    # 방패가 막은 순간 하얗게
var _finish_done: bool = false    # 끝나는 소리와 먼지·금빛 알갱이를 냈다 (한 번만)
var _veil_fx: CPUParticles2D      # 밤에 다시 일어날 몸 위의 보라 기운
var _coins_dropped: bool = false  # 진짜 쓰러져 동전을 떨어뜨렸다 (한 번만)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	_load_data()
	_home = global_position
	_goal = global_position
	_wait_left = randf_range(0.5, 2.0)
	NoiseBus.noise_made.connect(_on_noise)  # 소리를 듣는다 (1-11)
	TimeManager.phase_changed.connect(_apply_time_rules)  # 낮밤이 바뀌면 빠르기·시야·공격력 다시 (1-12)


## undead.json 수치 × 장 배율(progression.json chapters) × 난이도(적에게만). 낮에는 공격력 × day_weakness.
func _load_data() -> void:
	_data = GameData.get_undead(kind)
	var chapter := GameData.get_chapter(GameState.chapter)
	var diff := GameData.get_difficulty(GameState.difficulty)
	max_hp = float(_data.get("hp", 30)) * float(chapter.get("enemy_hp_mult", 1.0)) * float(diff.get("enemy_hp", 1.0))
	hp = max_hp
	rank = _data.get("rank", "normal")
	_shield_up = bool(_data.get("shield_front", false))
	_base_damage = float(_data.get("damage", 10)) * float(chapter.get("enemy_dmg_mult", 1.0)) * float(diff.get("enemy_damage", 1.0))
	_apply_time_rules()
	_apply_time_rules.call_deferred()  # 맵의 dark_dungeon 노드가 나중에 트리에 들어와도 시야를 다시 맞춘다


## 낮·밤에 따라 빠르기·시야·공격력을 맞춘다. 처음과, 때가 바뀔 때마다 (TimeManager.phase_changed, 1-12)
func _apply_time_rules(_night: bool = false) -> void:
	var rules: Dictionary = GameData.undead_all.get("rules", {}).get("perception", {})
	damage = _base_damage
	if GameState.is_night:
		if _night_rule_applies():
			damage *= float(_night_rules().get("undead_attack_mult", 1.3))  # 밤의 망자는 더 세게 친다
		speed = float(_data.get("speed_night_mps", 2.6)) * NoiseBus.METER
		sight_px = _vision_m("night", float(rules.get("sight_night_m", 4))) * NoiseBus.METER
	else:
		damage *= float(_data.get("day_weakness", 1.0))
		speed = float(_data.get("speed_day_mps", 1.0)) * NoiseBus.METER
		# 낮이라도 어두운 던전·동굴이면 밤처럼 5m (senses_key)
		var key := senses_key()
		sight_px = _vision_m(key, float(rules.get("sight_%s_m" % key, 6))) * NoiseBus.METER


## 보는 거리 (미터): player.json hiding.detection.vision_m (낮 6·밤 4), 없으면 undead.json perception
func _vision_m(time_key: String, fallback: float) -> float:
	return float(GameData.player.get("hiding", {}).get("detection", {}).get("vision_m", {}).get(time_key, fallback)) * sight_mult()


## 이 종류만 더 멀리(가까이) 본다: undead.json의 sight_mult (멧돼지 1.2). 없으면 1
func sight_mult() -> float:
	return float(_data.get("sight_mult", 1.0))


## 클릭 상자 = 몸 네모보다 사방 4px 넉넉하게 (머리 위 HP 막대까지는 아님)
func get_click_rect() -> Rect2:
	return Rect2(-body_size.x / 2 - 4, -body_size.y - 4, body_size.x + 8, body_size.y + 8)


func _find_player() -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		_player_hurtbox = _player.get_node_or_null("Hurtbox") as Hurtbox if _player else null


## 소리가 났다: 반경 안이면 그 자리로 가서 수색 (테오를 쫓는 중이면 무시).
## 망자는 눈이 흐려 소리와 불빛을 따라간다 (game_data.md 망자 감각)
func _on_noise(at: Vector2, radius_px: float) -> void:
	if state != State.STAND or ai not in [AI.WANDER, AI.SEARCH]:
		return
	if ambush_kill and _ambush_left <= 0.0 and global_position.distance_to(at) <= 3.0 * NoiseBus.METER:
		_ambush_facing = _facing  # 휘두르는 소리에 돌아보기 직전의 방향 (바로 맞으면 그래도 기습)
		_ambush_left = 0.5
	if is_cautious():
		radius_px *= float(_caution().get("hearing_mult", 1.5))  # 경계 중엔 더 잘 듣는다 (살금 밤 2m → 3m)
	var d := global_position.distance_to(at)
	if d > radius_px:
		return
	# 소리는 벽·물건 너머로도 넘어간다. 막혀 있으면 들리는 거리가 70% (player.json noise_m.through_walls)
	var walls: Dictionary = GameData.player.get("noise_m", {}).get("through_walls", {})
	var mult := float(walls.get("mult", 0.7)) if bool(walls.get("pass", true)) else 0.0
	if d > radius_px * mult and _blocked(at):
		return  # 벽 너머라 덜 들린다 (70% 거리 밖)
	if NoiseBus.lure_look_s <= 0.0:
		hear(at, heard_look_s)
		return
	# 미끼(던진 돌): 경계 중 같은 자리(8m 안)면 가지 않고 던진 쪽을 돌아본다
	var c := _caution()
	if is_cautious() and _caution_spot.distance_to(at) <= float(c.get("ignore_same_lure_m", 8)) * NoiseBus.METER:
		if bool(c.get("looks_toward_thrower", true)) and NoiseBus.lure_from != Vector2.INF:
			look_toward(NoiseBus.lure_from)
		print("%s: 같은 자리 미끼 — 안 감, 던진 쪽을 봄" % name)
		return
	hear(at, NoiseBus.lure_look_s)  # 던진 돌은 5초
	if ai == AI.SEARCH and _last_seen == at:
		_search_center_radius_m = float(c.get("spread_m", 8))  # 미끼를 확인한 뒤 둘레 8m를 흩어져 수색 (spread_after_lure_ko)
		start_caution(at)


## 소리를 들었다: 테오가 아니라 소리 난 자리로 걸어가서, 닿으면 look_s초 두리번 (노란 귀). 돌 꾀어내기도 이것을 쓴다
func hear(at: Vector2, look_s: float) -> void:
	if state != State.STAND or ai not in [AI.WANDER, AI.SEARCH]:
		return
	if ai == AI.SEARCH and not _heard_only:
		return  # 이미 테오를 언뜻 본 곳을 찾는 중이면 그쪽이 먼저
	_go_search(at, search_radius_m)
	_search_left = look_s
	_heard_only = true
	_go_first = true


## 이제부터 이 둘레에 머문다: 그리로 걸어가고, 순찰 길 대신 그 자리에서 배회한다 (4장: 남은 항아리로 망자 몰아 두기).
## 테오를 쫓는 중이면 쫓기를 마친 뒤 그리로 돌아간다
func settle_near(at: Vector2) -> void:
	_home = at
	patrol_points = PackedVector2Array()
	hear(at, heard_look_s)


# ---------------------------------------------------------------- 경계 (2026-12-16, player.json hiding.caution)
# 돌·횃불에 꾀인 망자는 30초 동안 경계: 흰 '?'가 계속 뜨고, 시야 120°·+1m, 듣는 거리 ×1.5.
# 같은 자리(8m) 미끼에는 다시 가지 않고 던진 쪽을 돌아본다. 꾀기 + 살금 걷기로 밤에 무적이 되지 않게.

func _caution() -> Dictionary:
	return GameData.player.get("hiding", {}).get("caution", {})


func is_cautious() -> bool:
	return _caution_left > 0.0


## 미끼(at)에 꾀였다: 경계 시작
func start_caution(at: Vector2) -> void:
	_caution_left = float(_caution().get("duration_s", 30))
	_caution_spot = at
	print("%s: 경계 %.0f초" % [name, _caution_left])


## 지금 테오가 보이는가 (돌 던지는 걸 봤나 같은 바깥 물음용)
func sees_player_now() -> bool:
	return state == State.STAND and _can_see_player()


## 그쪽으로 고개를 돌린다 (던지는 걸 봤을 때). 쫓는 중이면 그대로
func look_toward(at: Vector2) -> void:
	if state != State.STAND or ai not in [AI.WANDER, AI.SEARCH]:
		return
	var d := at - global_position
	if d.length() > 1.0:
		_facing = d.normalized()


## 던진 돌에 맞았다 (throw_stone.damage): 작은 피해와 잠깐 비틀거림. 돌로는 쓰러뜨리지 않는다(HP 1 남김).
## 테오를 쫓지 않고 돌이 떨어진 자리를 찾는다 (소리는 ThrownStone이 따로 낸다)
func take_stone_hit(dmg: float, at: Vector2) -> void:
	if state != State.STAND:
		return
	hp = maxf(1.0, hp - dmg)
	HitFeel.spawn_impact(get_parent(), at + Vector2(0, -20), "normal", 0)
	stagger(0.4)


## at까지 선이 벽·큰 물건(1번 층)에 막혀 있나
func _blocked(at: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), at + Vector2(0, -4), 1)
	q.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## 테오가 보인다 (배회·수색 중): 1초 넘게 보면 추격(붉은 눈), 그 전에는 본 곳으로 다가가며 두리번(노란 눈)
func _notice(delta: float) -> void:
	if _see_time >= _alert_after():
		_set_ai(AI.CHASE)
		return
	_go_search(_last_seen, search_radius_m)
	_walk_to(_last_seen, speed * wander_speed_mult, delta)


## 붉은 눈까지 걸리는 시간 (초)
func _alert_after() -> float:
	if alert_after_s > 0.0:
		return alert_after_s
	return float(GameData.player.get("hiding", {}).get("detection", {}).get("alert_after_s", 1.5))


## 속에 들어가는 걸 봤다: 그 숨을 곳으로 가서 둘레를 오래 뒤진다 (hiding.detection.inside_ko)
func search_spot(at: Vector2) -> void:
	if state != State.STAND or ai in [AI.CHASE, AI.WINDUP, AI.SWING, AI.RECOVER]:
		return
	_go_search(at, 0.8)
	_search_left = spot_search_s
	print("%s: 숨는 걸 봤다 — 그 자리를 뒤진다" % name)


## 알아챘다 (숨이 다해 헉헉거리는 테오 등): 그 자리를 향해 바로 쫓는다 (붉은 눈)
func alert_to(at: Vector2) -> void:
	if state != State.STAND:
		return
	_last_seen = at
	if ai not in [AI.WINDUP, AI.SWING, AI.RECOVER]:
		_set_ai(AI.CHASE)


## at으로 곧장 걸어간 뒤 그 둘레를 수색한다
func _go_search(at: Vector2, radius_m: float) -> void:
	_heard_only = false
	_go_first = false
	_last_seen = at
	_search_center_radius_m = radius_m
	_search_left = randf_range(search_time_min, search_time_max)
	_goal = at
	_wait_left = 0.0
	_set_ai(AI.SEARCH)


## 켜진 불빛(그룹 "light_lure") 가운데 이 망자가 볼 수 있는 가장 가까운 것 (2026-12-17 light_seen_by_los.by_light)
##   빛마다 방식(lure_kind → by_light):
##   - omni (횃불·모닥불·던진 횃불): 맵 안(cap_m 60m)에서 빛까지 선이 이어지면 방향과 상관없이 본다
##     선 = 빛 자리 또는 빛 둘레의 한 점이 망자 눈에서 보이고, 그 점에 빛이 닿을 때 (벽·닫힌 문·건물(1번 층)에 안 막힘)
##   - facing (등불 12m·광부의 등잔 8m): 빛(테오)이 이 망자 시야각(90°) 안 + range_m 안 + 눈→빛 선이 안 막힘
##   - beam_face (반사 등잔 12m): facing에 더해 이 망자가 빛줄기(앞쪽 60°) 안
##   react "run" = 달려온다. 집 안에서 켜면 밖 망자는 못 본다 (열린 문·창문으로는 새어 나감)
func _find_lure() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	_lure_fast = false
	if fears_fire_now():
		return null  # 보통 짐승은 밤에 불빛에 끌리지 않는다 (오히려 피한다)
	for n in get_tree().get_nodes_in_group("light_lure"):
		var lure := n as Node2D
		if lure == null or not lure.call("is_lit"):
			continue
		var at: Vector2 = lure.call("lure_point")
		var d := global_position.distance_to(at)
		var r := _lure_rule(lure)
		var mode := str(r.get("mode", "omni"))
		var max_px := float(r.get("cap_m", 60) if mode == "omni" else r.get("range_m", 12)) * NoiseBus.METER
		if d > max_px or d >= best_d:
			continue
		if mode == "omni":
			var glow := float(lure.call("vision_radius_px")) if lure.has_method("vision_radius_px") else NoiseBus.METER
			if not _sees_light(at, glow):
				continue
		else:
			# 등잔류: 바닥만 비춘다 — 빛을 정면으로 봐야(시야각 안, 선이 안 막힘) 안다
			if not faces_point(at) or not _clear_line(at):
				continue
			if mode == "beam_face" and lure.has_method("in_beam") and not lure.call("in_beam", global_position, max_px):
				continue  # 반사 등잔: 빛줄기 밖
		best = lure
		best_d = d
		_lure_fast = str(r.get("react", "run")) == "run" or rushes_fire()  # 변이 짐승은 늘 달려든다
	return best


# ---------------------------------------------------------------- 짐승과 불 (2026-12-16, undead.json rules.wild_animal.fear_fire)
## 보통 짐승(fears_fire: true, 늑대 등): 밤에 불빛(횃불·등잔·모닥불·던진 횃불) 반경 + 1m 안으로 들어오지 못한다.
##   가장자리에서 서성이다(fire_pace_s) 물러난다. 망자처럼 불빛에 끌려오지도 않는다
## 변이 짐승(fears_fire: false): 장막에 미쳐 불을 무서워하지 않고 불빛을 보면 멀리서도 달려든다

## 가장자리에서 서성이는 시간 (초), 그 뒤 물러난다
@export var fire_pace_s: float = 4.0
## 물러나는 거리 (미터, 불빛 가장자리에서)
@export var fire_retreat_m: float = 6.0

func fears_fire_now() -> bool:
	if not bool(_data.get("fears_fire", false)) or not GameState.is_night:
		return false
	var rule: Dictionary = GameData.undead_all.get("rules", {}).get("wild_animal", {}).get("fear_fire", {})
	return bool(rule.get("night", true))


func rushes_fire() -> bool:
	return str(_data.get("tier", "")) == "beast" and _data.has("fears_fire") and not bool(_data.get("fears_fire"))


## 짐승이 불에서 떨어지는 거리 (픽셀): 모닥불은 불 둘레 6m(밝히는 범위는 더 넓다), 횃불·등잔은 빛 반경. 거기에 + 1m
func _fire_keep_px(fire: Node2D) -> float:
	return float(fire.call("beast_keep_px" if fire.has_method("beast_keep_px") else "vision_radius_px")) + NoiseBus.METER


## 자리 at을 덮는 켜진 불빛 중 하나 (반경 + 1m 안). 없으면 null
func _fire_over(at: Vector2) -> Node2D:
	for n in get_tree().get_nodes_in_group("light_lure"):
		var lure := n as Node2D
		if lure == null or not lure.call("is_lit") or not lure.has_method("vision_radius_px"):
			continue
		var keep := _fire_keep_px(lure)
		if at.distance_to(lure.call("lure_point")) < keep:
			return lure
	return null


## 보통 짐승이 불빛 안으로 들어가려는 걸음을 막는다. 막았으면 true (velocity는 가장자리를 따라 옆걸음)
func _fire_keep_out(delta: float) -> bool:
	if not fears_fire_now():
		return false
	var next := global_position + velocity * delta * 4.0
	var fire := _fire_over(next)
	if fire == null:
		return false
	var c: Vector2 = fire.call("lure_point")
	var out := (global_position - c).normalized()
	var keep := _fire_keep_px(fire)
	if global_position.distance_to(c) < keep:
		velocity = out * speed  # 이미 안쪽이면 밖으로 물러난다
	else:
		velocity = out.orthogonal() * speed * wander_speed_mult * (1.0 if sin(_ai_time * 0.8) > 0.0 else -1.0)  # 가장자리 서성임
	_facing = (c - global_position).normalized()  # 불(테오) 쪽을 노려본다
	# 가끔은 불빛만 보고도 깜짝 놀라 바로 달아난다 (camp.night_watch.self_flee_chance)
	var watch: Dictionary = GameData.player.get("camp", {}).get("night_watch", {})
	var startled := _fire_scared_s <= 0.0 and randf() < float(watch.get("self_flee_chance", 0.3))
	_fire_scared_s += delta
	if (startled or _fire_scared_s >= fire_pace_s) and not _fleeing_fire:
		_flee_fire(c, keep)
	return true


## 테오가 횃불(켠 빛)을 들고 다가오면 불을 무서워하는 짐승은 바로 달아난다 (player.json camp.night_watch)
func _torch_scare() -> void:
	if _fleeing_fire or not fears_fire_now() or not (_player is Player):
		return
	var light := (_player as Player).light
	if light == null or not light.is_lit():
		return
	var keep := light.vision_radius_px() + NoiseBus.METER
	if global_position.distance_to(light.lure_point()) < keep:
		_flee_fire(light.lure_point(), keep)


## 불(가운데 c, 반경 keep)에서 멀리 달아난다
func _flee_fire(c: Vector2, keep: float) -> void:
	_fleeing_fire = true
	_fire_scared_s = maxf(_fire_scared_s, fire_pace_s)
	_lure = null
	_goal = c + (global_position - c).normalized() * (keep + fire_retreat_m * NoiseBus.METER)
	_home = _goal
	_wait_left = 0.0
	_search_left = 0.0
	_see_time = 0.0
	_set_ai(AI.WANDER)
	print("%s: 불이 무서워 물러남" % name)


## 이 불빛이 망자를 부르는 방식 (player.json light_slot.light_seen_by_los.by_light[lure_kind])
func _lure_rule(lure: Node) -> Dictionary:
	var kind := str(lure.call("lure_kind")) if lure.has_method("lure_kind") else "torch"
	return GameData.player.get("light_slot", {}).get("light_seen_by_los", {}).get("by_light", {}).get(kind, {"mode": "omni"})


## 망자 눈이 지금 낮 감각인지 밤 감각인지: 밤이거나, 낮이라도 어두운 던전·동굴이면 "night"
## (player.json hiding.day_night_senses.dark_dungeon, 2026-12-18). 시야 거리·시야각에만 쓴다
static func senses_key() -> String:
	if GameState.is_night:
		return "night"
	var rule: Dictionary = GameData.player.get("hiding", {}).get("day_night_senses", {}).get("dark_dungeon", {})
	var tree := Engine.get_main_loop() as SceneTree
	if tree and str(rule.get("senses", "night")) == "night" and tree.get_first_node_in_group("dark_dungeon") != null:
		return "night"
	return "day"


## 평소(경계 아님) 시야각: 낮 120°·밤(어두운 던전 포함) 90° (hiding.detection.vision_cone_deg_by_time, 2026-12-18)
## 낮 경계는 120° 그대로 (경계는 거리 +1m만 더함, day_night_senses.caution_by_day_ko)
static func detect_cone_deg() -> float:
	var det: Dictionary = GameData.player.get("hiding", {}).get("detection", {})
	var by_time: Dictionary = det.get("vision_cone_deg_by_time", {})
	return float(by_time.get(senses_key(), det.get("vision_cone_deg", 90)))


## at이 이 망자 앞쪽 시야각(hiding.detection.vision_cone_deg, 경계 중엔 넓게) 안인가
func faces_point(at: Vector2) -> bool:
	var v := at - global_position
	if v.length() < 1.0:
		return true
	var cone := float(_caution().get("vision_cone_deg", 120)) if is_cautious() else detect_cone_deg()
	return absf(_facing.angle_to(v)) <= deg_to_rad(cone) / 2.0


## 눈에서 at까지 선이 벽·닫힌 문·건물(1번 층)에 안 막히나
func _clear_line(at: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), at + Vector2(0, -4), 1)
	var ex: Array[RID] = [get_rid()]
	if _player is CollisionObject2D:
		ex.append((_player as CollisionObject2D).get_rid())  # 테오 몸은 선을 막지 않는다
	q.exclude = ex
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## 보던 불빛이 꺼졌다(또는 안 보이게 됐다) (light_seen_by_los.on_light_lost):
## 그 자리에서 멈춤 → '?' 3초 두리번 → 둘레 6m를 10초 배회 → 천천히 원래 자리로. 꺼진 불 자리까지 계속 오지 않는다
func _on_light_lost() -> void:
	if ai != AI.SEARCH:
		return
	var rule: Dictionary = GameData.player.get("light_slot", {}).get("light_seen_by_los", {}).get("on_light_lost", {})
	var look := float(rule.get("look_s", 3))
	_go_search(global_position, float(rule.get("wander_m", 6)))
	_heard_only = true   # 흰 '?'
	_search_left = look + float(rule.get("wander_s", 10))
	_wait_left = look    # 먼저 그 자리에 서서 두리번
	_lure_fast = false
	print("%s: 불빛이 사라짐 — 멈춰서 두리번" % name)


## 빛(가운데 at, 빛 반경 glow)이 보이나: 가운데와 둘레 8점(반경 70%) 중 하나라도
## 빛이 닿고(가운데→점) 눈에서 보이면(눈→점) 본 것으로
func _sees_light(at: Vector2, glow: float) -> bool:
	var space := get_world_2d().direct_space_state
	var eye := global_position + Vector2(0, -4)
	var pts: Array[Vector2] = [at]
	for i in 8:
		pts.append(at + Vector2.RIGHT.rotated(TAU * i / 8.0) * glow * 0.7)
	for pt in pts:
		if pt != at:
			var q1 := PhysicsRayQueryParameters2D.create(at + Vector2(0, -4), pt + Vector2(0, -4), 1)
			q1.exclude = [get_rid()]
			if not space.intersect_ray(q1).is_empty():
				continue  # 빛이 거기까지 못 감 (벽 안쪽)
		var q2 := PhysicsRayQueryParameters2D.create(eye, pt + Vector2(0, -4), 1)
		q2.exclude = [get_rid()]
		if space.intersect_ray(q2).is_empty():
			return true
	return false


func _set_ai(a: AI) -> void:
	ai = a
	_ai_time = 0.0
	queue_redraw()


# ---------------------------------------------------------------- 생각 (서 있을 때 매 프레임)

func _act(delta: float) -> void:
	_find_player()
	_ai_time += delta
	_ambush_left -= delta
	_shield_flash = maxf(0.0, _shield_flash - delta)
	_caution_left = maxf(0.0, _caution_left - delta)
	_torch_scare()
	var sees := _can_see_player() and not _fleeing_fire
	if sees:
		_last_seen = _player.global_position
		_see_time += delta
	else:
		_see_time = maxf(0.0, _see_time - see_decay_per_s * delta)
	# 불빛: 켜진 모닥불이 반경 안에 있으면 그 둘레로 와서 서성인다 (0.5초마다 살핌, 테오를 쫓을 때는 무시)
	_lure_check -= delta
	if _lure_check <= 0.0 and ai in [AI.WANDER, AI.SEARCH] and not sees:
		_lure_check = 0.5
		var lure := _find_lure()
		if lure != _lure:
			var lost := _lure != null and lure == null
			_lure = lure
			if lost:
				_on_light_lost()
			elif lure:
				_go_search(lure.call("lure_point"), float(lure.call("lure_pace_m")))
				_go_first = true  # 빛 자리까지 먼저 간다 (가까우면 달려서)
				if lure.has_method("is_bait") and lure.call("is_bait"):
					start_caution(lure.call("lure_point"))  # 던진 횃불에 꾀였다: 30초 경계 (hiding.caution)
				print("%s: 불빛을 봄 → %s" % [name, "달려옴" if _lure_fast else "걸어서 모임"])
		elif lure and ai == AI.SEARCH:
			_search_left = maxf(_search_left, 1.0)  # 불이 켜져 있는 동안은 떠나지 않는다
			# 움직이는 불빛(테오의 횃불)이면 새 자리로 따라간다
			var at: Vector2 = lure.call("lure_point")
			if at.distance_to(_last_seen) > NoiseBus.METER:
				_go_search(at, float(lure.call("lure_pace_m")))
	match ai:
		AI.WANDER:
			if sees:
				_notice(delta)
			elif not patrol_points.is_empty():
				_patrol(delta)
			else:
				_wander(delta, _home, wander_radius_m, 1.2 if _fleeing_fire else wander_speed_mult)  # 달아날 땐 뛴다
		AI.SEARCH:
			if sees:
				_notice(delta)
			elif _go_first:
				# 소리 난 자리로 먼저 걸어간다 (가는 동안은 두리번 시간이 줄지 않는다)
				var go_spd := speed if (_lure and _lure_fast) else speed * wander_speed_mult  # 가까운 불빛엔 달려감
				if global_position.distance_to(_last_seen) <= NoiseBus.METER * 0.5 or _walk_to(_last_seen, go_spd, delta):
					_go_first = false
					_wait_left = 0.6  # 닿으면 잠깐 서서 둘러본다
			else:
				_search_left -= delta
				var r := _search_center_radius_m if _search_center_radius_m > 0.0 else search_radius_m
				_wander(delta, _last_seen, r, wander_speed_mult)
				if _search_left <= 0.0:
					_goal = _home
					_search_center_radius_m = 0.0
					_set_ai(AI.WANDER)
		AI.CHASE:
			_chase(delta, sees)
		AI.WINDUP:
			velocity = Vector2.ZERO
			if _ai_time >= windup_s:
				_swing_done = false
				_set_ai(AI.SWING)
		AI.SWING:
			if not _swing_done:
				_swing_done = true
				_try_hit_player()
			if _ai_time >= swing_s:
				_set_ai(AI.RECOVER)
		AI.RECOVER:
			if _ai_time >= recover_s:
				_set_ai(AI.CHASE)


func _chase(delta: float, sees: bool) -> void:
	var to_target := _last_seen - global_position
	# 가까우면 예고 동작 시작 (방향은 이때 정해진다). 테오가 쉼터 안에 있으면 때리지 못한다
	var player_safe := sees and ShelterCross.find_at(get_tree(), _player.global_position) != null
	if sees and _in_attack_reach() and not player_safe:
		_facing = (_player_hurtbox.get_center() - _center()).normalized()
		velocity = Vector2.ZERO
		_set_ai(AI.WINDUP)
		return
	# 놓쳤고 마지막으로 본 곳에 닿았으면 수색
	if not sees and to_target.length() < 6.0:
		_search_left = randf_range(search_time_min, search_time_max)
		_search_center_radius_m = 0.0
		_goal = global_position
		_set_ai(AI.SEARCH)
		return
	# 마지막으로 본 곳이 쉼터 안이라 경계에 막혔고 테오도 안 보이면: 경계 둘레를 수색(서성임)
	if _walk_to(_last_seen, speed, delta) and not sees:
		_search_left = randf_range(search_time_min, search_time_max)
		_search_center_radius_m = 0.0
		_goal = global_position
		_set_ai(AI.SEARCH)


## center 둘레 radius_m 안에서 아무 곳이나 골라 걷고, 닿으면 잠깐 선다
func _wander(delta: float, center: Vector2, radius_m: float, speed_mult: float) -> void:
	if _wait_left > 0.0:
		_wait_left -= delta
		velocity = Vector2.ZERO
		if _wait_left <= 0.0:
			_goal = center + Vector2.from_angle(randf() * TAU) * randf() * radius_m * NoiseBus.METER
		return
	if global_position.distance_to(_goal) < 4.0 or _walk_to(_goal, speed * speed_mult, delta):
		_wait_left = randf_range(1.0, 2.5)


## 순찰: 점을 차례로 걸어가고, 점에 닿으면 잠깐 서서 둘러본다 (걷는 방향 = 보는 방향)
func _patrol(delta: float) -> void:
	if _wait_left > 0.0:
		_wait_left -= delta
		velocity = Vector2.ZERO
		return
	var goal := patrol_points[_patrol_i % patrol_points.size()]
	if global_position.distance_to(goal) < 4.0 or _walk_to(goal, speed * wander_speed_mult, delta):
		_patrol_i = (_patrol_i + 1) % patrol_points.size()
		_wait_left = patrol_wait_s


## goal 쪽으로 걷는다. 무언가에 막히면 true (배회는 다른 곳을 고른다)
func _walk_to(goal: Vector2, spd: float, _delta: float) -> bool:
	var to_goal := goal - global_position
	if to_goal.length() < 2.0:
		velocity = Vector2.ZERO
		return false
	_facing = to_goal.normalized()
	velocity = _facing * spd
	if _fire_keep_out(get_physics_process_delta_time()):
		move_and_slide()
		return false
	if _fleeing_fire or _fire_scared_s > 0.0:
		_fire_scared_s = maxf(0.0, _fire_scared_s - get_physics_process_delta_time() * 0.5)
		if _fire_scared_s <= 0.0:
			_fleeing_fire = false
	# 십자가 쉼터: 동그라미 안으로는 못 들어간다 → 경계를 따라 서성인다
	velocity = ShelterCross.keep_out(get_tree(), global_position, velocity, get_physics_process_delta_time(), goal)
	if velocity == Vector2.ZERO:
		return true  # 쉼터 경계에 막혔다 (배회는 다른 곳을 고른다)
	move_and_slide()
	return get_slide_collision_count() > 0 and get_real_velocity().length() < spd * 0.3


# ---------------------------------------------------------------- 보기 (시야)

func _center() -> Vector2:
	var hb := get_node_or_null("Hurtbox") as Node2D
	return hb.global_position if hb else global_position


## 시야 안(낮 6m)이고, 사이에 벽이 없으면 보인다.
## 벽 검사 = "광선 쏘기"(raycast): 내 몸통에서 테오 몸통까지 보이지 않는 선을 그어, 월드 층(1번) 물건에 걸리는지 본다.
## "보임" (1-12-1 4단계): 테오가 시야 거리(낮 6m·밤 4m) 안 + 벽·나무에 가리지 않음 + 숨지 않음.
## "들림"은 따로: NoiseBus 소리(발소리·숨소리·헉헉·싸우는 소리)가 반경 안이면 그 자리로 와서 수색(_on_noise).
## 그래서 숨어서 숨을 참고 있으면(소리 0) 바로 옆을 지나가도 모른다.
func _can_see_player() -> bool:
	if not is_instance_valid(_player_hurtbox):
		return false
	if _player is Player and (_player as Player).health and (_player as Player).health.is_down():
		return false  # 쓰러진 테오는 더 쫓지 않는다
	# 실제 시야 (player.json hiding.detection): ① 앞쪽 부채꼴 120° ② 거리(낮 6m·밤 4m) ③ 눈→테오 선이 막히지 않음
	var p := _player as Player
	if p and p.hiding and p.hiding.is_inside():
		return false  # 속에 숨었다: 어느 쪽에서도 안 보인다
	var det: Dictionary = GameData.player.get("hiding", {}).get("detection", {})
	# 선은 발밑끼리 잇는다 (탑다운이라 물건의 바닥 띠가 가린다)
	var from := global_position + Vector2(0, -4)
	var to := _player.global_position + Vector2(0, -4)
	var dist := from.distance_to(to)
	var cautious := is_cautious()
	if dist > sight_px + (float(_caution().get("vision_add_m", 1.0)) * NoiseBus.METER if cautious else 0.0):
		return false  # 경계 중엔 +1m
	# 쫓는 중이고 아주 가까우면(1.5m) 돌아서 본다. 아니면 앞쪽 부채꼴 밖(뒤쪽)은 가까워도 안 보인다
	if CropField.hides(get_tree(), from, to):
		return false  # 키 큰 밭: 2m 안에서만 서로 보인다
	var chasing := ai in [AI.CHASE, AI.WINDUP, AI.SWING, AI.RECOVER]
	if not (chasing and dist <= 1.5 * NoiseBus.METER) and dist > 1.0:
		var cone := float(_caution().get("vision_cone_deg", 120)) if cautious else detect_cone_deg()
		var half := deg_to_rad(cone) / 2.0  # 경계 중엔 120°
		if absf(_facing.angle_to(to - from)) > half:
			return false
	# 서 있으면 큰 물건(1번 층 world)만, 앉아 있으면 낮은 물건(6번 층 props)도 가린다.
	# 빛을 켜고 앉아 있으면 빛 때문에 낮은 물건 너머로도 보인다 (hiding.torch_lit_reveals)
	var mask := 1
	if p and p.is_low():  # 숨을 곳 뒤에 앉음 또는 살금 걷기
		var lit: bool = p.light != null and p.light.is_lit() and bool(GameData.player.get("hiding", {}).get("torch_lit_reveals", true))
		if not lit:
			mask |= 32
	var query := PhysicsRayQueryParameters2D.create(from, to, mask)
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# ---------------------------------------------------------------- 공격

func _reach_px() -> float:
	return attack_range_m * NoiseBus.METER


## 사다리·지붕 위 테오는 손이 닿지 않는다 (rules.cannot_climb). 사다리 아래쪽 1m까지는 닿는다
func _too_high() -> bool:
	return _player is Player and (_player as Player).height_px > NoiseBus.METER


func _in_attack_reach() -> bool:
	if _too_high():
		return false
	return _center().distance_to(_player_hurtbox.get_center()) <= _reach_px() + _player_hurtbox.radius


## 휘두르는 순간 한 번: 테오가 닿는 거리와 부채꼴 안에 있으면 맞는다
func _try_hit_player() -> void:
	if not is_instance_valid(_player_hurtbox):
		return
	if ShelterCross.find_at(get_tree(), _player.global_position) != null:
		return  # 휘두르는 사이 테오가 쉼터 안으로 들어갔다: 안 맞음
	if _too_high():
		return
	var to := _player_hurtbox.get_center() - _center()
	if to.length() > _reach_px() + _player_hurtbox.radius:
		return
	if abs(_facing.angle_to(to)) > deg_to_rad(attack_arc_deg) / 2.0:
		return
	var dir := to.normalized()
	_player_hurtbox.take_hit({
		"damage": damage,
		"dir": dir,
		"from": _center(),
		"step": 1,
		"crit": false,
		"grade": "normal",
		"push_m": 0.0,
		"knockdown": false,
		"hit_point": HitFeel.hit_point(_player_hurtbox.get_center(), _player_hurtbox.radius, dir),
		"attacker": self,
	})


## undead.json rules.night
func _night_rules() -> Dictionary:
	return GameData.undead_all.get("rules", {}).get("night", {})


## 지금 밤 규칙을 받는가: 밤이고, 이 망자의 등급(tier)이 applies_to_tiers 안 (장막 망자·직속 부하 등)
func _night_rule_applies() -> bool:
	if not GameState.is_night and str(_data.get("tier", "")) == "beast":
		return false  # 땅 밑(sunless)에서도 짐승은 한 번에 쓰러진다
	return GameState.night_rules_on() and str(_data.get("tier", "")) in _night_rules().get("applies_to_tiers", [])


## 지금 방어 (0~0.9): undead.json의 defense, 밤 규칙을 받으면 + undead_defense_add(15%)
func get_defense() -> float:
	var d := float(_data.get("defense", 0.0))
	if _night_rule_applies():
		d += float(_night_rules().get("undead_defense_add", 0.15))
	return clampf(d, 0.0, 0.9)


## 망자인가 (장막 망자·직속 부하·망령). 짐승·사람은 아니다
func is_undead() -> bool:
	return _data.has("tier") and _holy_works()


## 신성이 통하는 상대인가: 망자·망령·직속 부하 (짐승·사람에게는 안 통함, holy_rule.lore_ko)
func _holy_works() -> bool:
	return not (str(_data.get("tier", "")) in ["beast", "animal", "human"])


## 맞은 피해 = 공격력 × (1 + 신성 옵션 × 밤 1.0 / 낮 0.3, 성물일 때만) × (1 − 방어)
## 테오의 공격이 아니면(holy 칸 없음) 방어만 적용
func _adjust_damage(info: Dictionary) -> float:
	var dmg := float(info.get("damage", 0.0))
	if ambush_kill and is_unaware() and info.get("attacker") is Player \
			and (_ambush_facing if _ambush_left > 0.0 else _facing).dot(info.get("dir", Vector2.ZERO)) > 0.2:
		HitFeel.spawn_alert(get_parent(), global_position + Vector2(0, hp_bar_y))
		print("%s: 뒤에서 기습" % name)
		return maxf(dmg, hp + 1.0)
	var holy := bool(info.get("holy", false)) and _holy_works()
	_last_holy = holy
	_last_finish = bool(info.get("holy_finish", false)) and _holy_works()
	if state == State.DEAD:
		return 0.0  # 넘어진 몸: HP는 이미 0, 끝낼 수 있는 공격인지만 본다
	if holy:
		dmg *= 1.0 + float(info.get("holy_pct", 0.0)) * GameData.holy_time_ratio()
	if _holy_works():
		dmg *= float(info.get("undead_mult", 1.0))  # 고대 십자가 (목걸이)
		if str(_data.get("tier", "")) == "spirit":
			dmg *= float(info.get("spirit_mult", 1.0))
	return dmg * (1.0 - get_defense()) * _shield_mult(info)


## 정면 방패 (undead.json shield_front_block): 앞에서 맞으면 피해를 막는다. 뒤나 옆에서 때리면 그대로 들어간다.
## 강한 공격(3타 마지막 타·기술)은 방패에 금을 내고, 무기 종류마다 정한 횟수(rules.shield_break)면 부서진다.
## 도끼(ignore_shield)는 막기를 무시한다. 공격을 예고한 뒤에는 돌아서지 못하니 그때 뒤로 돌아가도 된다
func _shield_mult(info: Dictionary) -> float:
	var dir: Vector2 = info.get("dir", Vector2.ZERO)
	if not _shield_up or state != State.STAND or dir == Vector2.ZERO \
			or absf(_facing.angle_to(-dir)) > deg_to_rad(shield_arc_deg / 2.0):
		return 1.0
	if bool(info.get("strong", false)):
		var hits: Dictionary = _data.get("strong_hits", GameData.undead_all.get("rules", {}).get("shield_break", {}).get("strong_hits", {}))  # 보스는 자기 횟수
		crack_shield(1.0 / maxf(1.0, float(hits.get(str(info.get("line", "starter")), 2))))
		if not _shield_up:
			return 1.0
	_shield_flash = 0.2
	if not GameState.flags.get("told_shield_front", false):
		GameState.flags["told_shield_front"] = true
		Toast.say(get_tree(), tr("TOAST_SHIELD_FRONT"))
	if bool(info.get("ignore_shield", false)):
		return 1.0
	return 1.0 - float(_data.get("shield_front_block", 0.6))


## 방패에 금이 간다. 다 갈라지면(1) 부서져 다시 막지 못한다
func crack_shield(amount: float) -> void:
	if not _shield_up:
		return
	_shield_crack += amount
	if _shield_crack >= 0.99:
		_shield_up = false
		Toast.say(get_tree(), tr("TOAST_SHIELD_BROKEN"))
	queue_redraw()


## 밤에 넘어져 다시 일어나려는 몸은 맞을 수 있다 (성물로 마무리)
func _can_hit_while_down() -> bool:
	return _will_revive


## 바닥에 완전히 누운 뒤 다시 일어나기 시작할 때까지 (undead.json rules.night.revive_seconds 4초).
## 테오가 고대 십자가를 차고 있으면 누가 넘어뜨렸든 6초 (accessories.json undead_revive_s)
func _revive_seconds() -> float:
	var s := float(_night_rules().get("revive_seconds", 4.0))
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.attack:
		s = maxf(s, float(p.attack.holy_state().get("revive_s", 0.0)))
	return s


## 맞으면: 하던 공격이 끊기고, 때린 쪽을 쫓는다
func _on_hit(info: Dictionary) -> void:
	if hp <= 0.0:
		var was_down := state == State.DEAD
		if not was_down:
			_revive_s = _revive_seconds()
		_will_revive = _night_rule_applies() and not (_last_finish if was_down else _last_holy)
		_show_veil(_will_revive)
		if was_down and not _will_revive:
			_state_time = 0.0  # 성물로 마무리: 지금부터 2초 뒤 흐려진다
			print("망자: 성물로 마무리 — 다시 일어나지 않는다")
		elif not was_down:
			print("망자: %s" % ("넘어짐 — %.0f초 뒤 다시 일어남 (성물이 아닌 무기)" % _revive_s if _will_revive else "쓰러짐"))
		if was_down:
			return
	var attacker := info.get("attacker") as Node2D
	if attacker:
		_last_seen = attacker.global_position
	if ai != AI.CHASE:
		_set_ai(AI.CHASE)
	velocity = Vector2.ZERO


## 튕겨내기를 당하면: 예고·휘두름이 끊기고, 풀리면 다시 쫓는다
func _on_staggered() -> void:
	velocity = Vector2.ZERO
	_set_ai(AI.CHASE)


# ---------------------------------------------------------------- 쓰러짐 (낮 규칙)

func _on_dead_process(delta: float) -> void:
	# 밤 규칙: 보통 무기로 넘어졌으면, 완전히 누운 때부터 revive_seconds가 지난 뒤 일어나는 동작을 시작한다 (HP 가득)
	if _will_revive:
		if _lie_time >= _revive_s:
			_will_revive = false
			_show_veil(false)
			hp = max_hp
			_set_state(State.GET_UP)
			_set_ai(AI.CHASE)
			print("망자: 다시 일어남")
		return
	# 진짜 쓰러졌다 (낮, 또는 성물로): 동전을 한 번 떨어뜨린다. 다시 일어날 몸은 떨어뜨리지 않는다
	if not _coins_dropped:
		_coins_dropped = true
		_drop_coins()
	# 장막 망자: 잠깐 누워 있다가 회색 먼지가 되어 흩어진다 (undead.json rules.day.dust). 은화 1닢만 남는다
	var dust := _dust_rule()
	if not dust.is_empty():
		_dust = clampf((_state_time - dust_wait_s) / maxf(0.1, float(dust.get("dust_s", 0.9))), 0.0, 1.0)
		if _dust > 0.0:
			_finish_fx()
		if _dust >= 1.0:
			queue_free()
		return
	# death_ko: 쓰러짐 → 2초 뒤 흐려지며 사라짐
	if _state_time >= 2.0:
		if str(_data.get("tier", "")) in ["thrall", "spirit"]:
			_finish_fx()
		_fade += delta / 0.5
		modulate.a = 1.0 - _fade
		if _fade >= 1.0:
			queue_free()


## 완전히 끝난 순간 (먼지가 되기 시작할 때, 한 번): 성물이면 맑은 정화 소리, 낮의 보통 무기면 마른 바람 소리.
## 회색 먼지가 흩어지고 금빛 알갱이가 하늘로 올라간다 (data/fx.json undead_ash·undead_gold)
func _finish_fx() -> void:
	if _finish_done:
		return
	_finish_done = true
	SfxCue.play(get_parent(), global_position, "finish_holy" if _last_holy or _last_finish else "finish_day")
	var at := global_position + Vector2(body_size.y * 0.5 * _side(), -8.0)  # 누운 몸 가운데
	ParticleFx.burst(get_parent(), at, "undead_ash")
	ParticleFx.burst(get_parent(), at, "undead_gold")


## 밤에 보통 무기로 넘어진 몸 위로 피어오르는 보라 기운 = 곧 다시 일어난다 (fx.json veil_rise)
func _show_veil(on: bool) -> void:
	if on and _veil_fx == null:
		_veil_fx = ParticleFx.attach(self, Vector2(body_size.y * 0.5 * _side(), -6.0), "veil_rise")
	elif not on and _veil_fx != null:
		ParticleFx.fade_out(_veil_fx)
		_veil_fx = null


func _is_beast() -> bool:
	return str(_data.get("tier", "")) in ["beast", "animal"]


func _hit_cue() -> String:
	return "body_hit_beast" if _is_beast() else "body_hit"


func _fall_cue() -> String:
	if _will_revive:
		return "fall_night"
	if _is_beast():
		return "fall_beast"
	return "fall_body" if str(_data.get("tier", "")) == "human" else "fall_undead"


## 먼지 규칙 (undead.json rules.day.dust, 2026-12 극본 점검판): 장막 망자(tier veil)만. 아니면 빈 Dictionary
## 낮에 쓰러졌거나 밤에 성물로 끝낸 몸에만 쓴다 (다시 일어날 몸은 여기까지 오지 않는다)
func _dust_rule() -> Dictionary:
	var rule: Dictionary = GameData.undead_all.get("rules", {}).get("day", {}).get("dust", {})
	return rule if str(_data.get("tier", "")) in rule.get("tiers", []) else {}


## 동전 떨어뜨리기 (loot.json coin_drops): 등급(undead.json rank)의 동화 × 부 배수는 반드시,
## 강함·정예·보스는 확률로 은화, 무덤 쪽 망자(grave_silver)는 20%로 은화 1. 짐승 등(no_coins)은 없음
func _drop_coins() -> void:
	var rules: Dictionary = GameData.loot.get("coin_drops", {})
	for pat in rules.get("no_coins", []):
		if kind.match(str(pat)):
			_drop_items()
			return
	# 장막 망자는 등급표 대신 은화 1닢만 (loot.json coin_drops.veil_dust)
	var dust := _dust_rule()
	if bool(dust.get("only_coin", false)):
		var coins := int(dust.get("silver", 1))
		print("%s: 먼지가 됨, 은화 %d" % [name, coins])
		CoinPickup.drop(get_parent(), global_position, global_position + Vector2(0, 16), true, coins)
		_drop_items()  # 따로 남기는 재료가 있으면 (청동기 전사: 청동 조각)
		return
	var grade: Dictionary = rules.get("grades", {}).get(str(_data.get("rank", "normal")), {})
	var copper := int(grade.get("copper", 0)) * _part_mult(rules)
	var silver := 0
	if randf() < float(grade.get("silver_chance", 0.0)):
		var span: Array = grade.get("silver", [1, 1])
		silver = randi_range(int(span[0]), int(span[1]))
	var gs: Dictionary = rules.get("grave_silver", {})
	if silver == 0 and kind in gs.get("members", []) and randf() < float(gs.get("silver_chance", 0.0)):
		silver = 1
	print("%s 동전: 동화 %d, 은화 %d" % [name, copper, silver])
	var at := global_position
	if copper > 0:
		CoinPickup.drop(get_parent(), at, at + Vector2(10 if silver > 0 else 0, 16), false, copper)
	if silver > 0:
		CoinPickup.drop(get_parent(), at, at + Vector2(-10, 16), true, silver)


## 물건 떨어뜨리기: 짐승은 동전 대신 고기·가죽, 청동기 전사는 청동 조각 (undead.json drops: 물건 id → 확률, 1보다 크면 개수). 바닥에 떨어져 G로 줍는다
func _drop_items() -> void:
	var drops: Dictionary = (_data.get("drops", {}) as Dictionary).duplicate()
	# 부 퀘스트를 하는 동안에만 남기는 물건 (발굴꾼의 이름표)
	for q: String in _data.get("quest_drops", {}):
		if QuestBook.is_active(q) and QuestBook.count(q) < int(GameData.get_quest(q).get("count", 1)):
			drops[str(_data["quest_drops"][q])] = 1.0
	var x := -14.0
	for id: String in drops:
		if randf() >= float(drops[id]):
			continue
		var it := ForagePickup.new()
		it.item_id = id
		it.min_count = maxi(1, int(drops[id]))
		it.max_count = it.min_count
		get_parent().add_child(it)
		it.global_position = global_position + Vector2(x, 14)
		x += 26.0


## 지금 장이 몇 부인지로 동화 배수 (progression.json parts, loot.json coin_drops.part_mult)
func _part_mult(rules: Dictionary) -> int:
	var parts: Dictionary = GameData.progression.get("parts", {})
	for part in parts:
		var span: Array = parts[part]
		if GameState.chapter >= int(span[0]) and GameState.chapter <= int(span[1]):
			return int(rules.get("part_mult", {}).get(part, 1))
	return 1


# ---------------------------------------------------------------- 그림

func _draw_shape(white: float, dark: float) -> void:
	if _dust > 0.0:
		_draw_dust()
		return
	var col := body_color
	if state == State.STAND:
		match ai:
			AI.WINDUP: col = col.lerp(Color(0.95, 0.85, 0.3), 0.6)   # 예고: 누렇게
			AI.SWING: col = col.lerp(Color(0.9, 0.2, 0.15), 0.7)     # 휘두름: 붉게
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var outline := Color(0.12, 0.16, 0.1)
	var w := body_size.x
	var h := body_size.y
	if _facing.y < -0.3:
		_draw_shield(dark)  # 뒤를 보이면 방패는 몸에 가린다
	draw_rect(Rect2(-w / 2, -h, w, h), col)
	draw_rect(Rect2(-w / 2, -h, w, h), outline, false, 1.0)
	# 눈 두 점: 바라보는 쪽으로 치우침 (위를 보면 안 보임)
	if _facing.y > -0.5:
		var ex := roundf(_facing.x * w * 0.25)
		var eye := Color(0.85, 0.1, 0.1) if ai in [AI.CHASE, AI.WINDUP, AI.SWING, AI.RECOVER] else Color(0.1, 0.1, 0.1)
		draw_rect(Rect2(ex - 6, -h + 10, 3, 3), eye)
		draw_rect(Rect2(ex + 3, -h + 10, 3, 3), eye)
	# 팔: 예고 때 바라보는 쪽 팔을 머리 위로 든다, 휘두를 때 앞으로 뻗는다
	if state == State.STAND and ai in [AI.WINDUP, AI.SWING]:
		var side := 1.0 if _facing.x >= 0.0 else -1.0
		var shoulder := Vector2(side * w / 2, -h + 16)
		var hand := shoulder + (Vector2(side * 4, -22) if ai == AI.WINDUP else _facing * 22)
		draw_line(shoulder, hand, col.darkened(0.2), 5.0)
		draw_line(shoulder, hand, outline, 1.0)
	if _facing.y >= -0.3:
		_draw_shield(dark)


## 방패 (임시 그림): 바라보는 쪽 앞에 든 둥근 판
func _draw_shield(dark: float) -> void:
	if not _shield_up or state == State.DEAD:
		return
	var at := Vector2(0, -body_size.y * 0.45) + Vector2(_facing.x, _facing.y * 0.5) * 16.0
	var col := Color(0.72, 0.52, 0.28).darkened(dark).lerp(Color.WHITE, _shield_flash * 4.0 * HitFeel.flash_mult())
	draw_circle(at, 14, Color(0.12, 0.1, 0.08))
	draw_circle(at, 12, col)
	draw_circle(at, 4, col.lightened(0.35))
	if _shield_crack > 0.0:  # 금
		draw_polyline(PackedVector2Array([at + Vector2(-9, -8), at + Vector2(-2, -3), at + Vector2(-4, 3), at + Vector2(6, 10)]), Color(0.1, 0.06, 0.04), 2.0)
		draw_line(at + Vector2(-2, -3), at + Vector2(8, -7), Color(0.1, 0.06, 0.04), 2.0)


## 먼지 (임시 그림): 몸 네모를 작은 칸으로 쪼개, 머리 쪽부터 한 칸씩 회색이 되어 바람에 떠오르며 사라진다
func _draw_dust() -> void:
	var cell := 5.0
	var cols := int(body_size.x / cell)
	var rows := int(body_size.y / cell)
	var up := Vector2(0.45, -1.0).rotated(-PI / 2.0 * _side())  # 누운 몸 그림 안에서 '화면 위쪽'
	for r in rows:
		for c in cols:
			var seed_v := fmod(sin(float(r * 13 + c * 37)) * 43758.5, 1.0)
			var start := 0.55 * float(rows - 1 - r) / rows + 0.15 * absf(seed_v)
			var k := clampf((_dust - start) / 0.3, 0.0, 1.0)
			if k >= 1.0:
				continue
			var gray := body_color.lerp(Color(0.6, 0.6, 0.62), clampf(_dust * 4.0, 0.0, 1.0))
			gray.a = 1.0 - k
			var at := Vector2(-body_size.x / 2 + c * cell, -body_size.y + r * cell) + up * k * (14.0 + 10.0 * seed_v)
			draw_rect(Rect2(at, Vector2.ONE * cell * (1.0 - 0.5 * k)), gray)


## 알아챔 정도 (머리 위 눈 표시, player.json hiding.awareness_icons): "" / "suspicious"(노란 반쯤 뜬 눈) / "alerted"(붉은 눈)
## 눈 표시는 밤 시야 셰이더보다 위에서 그려야 밤에도 색이 보여서 AwarenessIcons(화면 층 6)가 그린다
## 아직 테오를 모르나 (배회하거나 소리만 듣고 두리번)
func is_unaware() -> bool:
	return state == State.STAND and ai in [AI.WANDER, AI.SEARCH]


func awareness() -> String:
	if Engine.is_editor_hint() or state != State.STAND:
		return ""
	if ai in [AI.CHASE, AI.WINDUP, AI.SWING, AI.RECOVER]:
		return "alerted"
	if ai == AI.SEARCH:
		return "heard" if _heard_only else "suspicious"
	if is_cautious():
		return "heard"  # 경계: 흰 '?'가 계속 떠 있다
	return ""


## 지금 테오와 싸우는 중인가 (전투 음악이 본다, PlaceMusic)
func is_in_fight() -> bool:
	return awareness() == "alerted"


## 머리 위 눈 표시 자리 (발밑 기준)
func awareness_icon_offset() -> Vector2:
	return Vector2(0, hp_bar_y - 12)


## 알아챈 망자의 붉은 눈 두 점 (발밑 기준). 몸 그림의 눈 자리와 같다 (_draw_shape)
func eye_offsets() -> Array[Vector2]:
	if _facing.y <= -0.5:
		return []  # 위를 보면 눈이 안 보임
	var ex := roundf(_facing.x * body_size.x * 0.25)
	var y := -body_size.y + 11.5
	return [Vector2(ex - 4.5, y), Vector2(ex + 4.5, y)]
