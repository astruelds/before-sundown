class_name PlayerThrow
extends Node
## 던지기 (T, throwables.json). 지금은 돌만 (2026-12-16 꾀어내기, throw_stone.lure).
## - 퀵슬롯 5번(GameState.quick_items["5"])의 던질 것을 커서 쪽으로 던진다. 커서가 멀면 throw_range_m(10m)까지
## - 기운 3을 쓴다 (stamina.cost.throw). 공격·구르기·막기·쓰러짐 중엔 못 던진다
## - 숨을 곳에 앉은 채로 던질 수 있고, 던져도 숨은 상태가 풀리지 않는다
## - 던지는 동작 소리는 1m. 던지는 모습이 시야 안에 있으면 그 망자는 미끼가 아니라 테오를 쫓는다 (hiding.caution.throw_seen_ko)
## - 가는 길이 벽·큰 물건에 막히면 그 앞에 떨어진다

@export var slot: String = "5"
## 던진 뒤 다음 던지기까지 (초, throwables.json toss_s와 같게)
@export var toss_s: float = 0.3
## 던지는 동작 소리 (미터)
@export var toss_noise_m: float = 1.0

var _player: Player
var _cool: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player


func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if Input.is_action_just_pressed("throw") and not Input.is_action_pressed("sprint"):
		throw_at(_player.get_global_mouse_position())


func _entry() -> Dictionary:
	return GameState.quick_items.get(slot, {})


func count() -> int:
	return int(_entry().get("count", 0))


## at 쪽으로 던진다. 던졌으면 true
func throw_at(at: Vector2) -> bool:
	var p := _player
	var e := _entry()
	if _cool > 0.0 or count() <= 0:
		if count() <= 0:
			print("던질 것이 없다")
		return false
	if p.is_locked_pose() or p.swap.is_swapping() or (p.health and (p.health.is_down() or p.health.is_pushed())) or (p.dodge and p.dodge.is_rolling()) \
			or (p.attack and p.attack.is_attacking()) or (p.block and p.block.is_blocking()):
		return false
	if p.stamina and not p.stamina.try_spend("throw"):
		return false
	var item := GameData.get_throwable(str(e.get("id", "throw_stone")))
	var range_px := float(item.get("lure", {}).get("throw_range_m", item.get("range_m", 8))) * NoiseBus.METER
	var from := p.global_position
	var dir := at - from
	if dir.length() > range_px:
		dir = dir.normalized() * range_px
	var to := from + dir
	# 가는 길이 벽·큰 물건(1번 층)에 막히면 그 앞에 떨어진다
	var q := PhysicsRayQueryParameters2D.create(from + Vector2(0, -4), to + Vector2(0, -4), 1)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		to = hit["position"] + Vector2(0, 4) - dir.normalized() * 6.0
	e["count"] = count() - 1
	_cool = toss_s
	# 던지는 걸 본 망자는 미끼가 아니라 테오를 쫓는다 (소리 1m는 따로)
	for body in p.get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u and u.sees_player_now():
			print("%s: 던지는 걸 봤다 — 테오를 쫓음" % u.name)
			u.alert_to(from)
	NoiseBus.make_noise(from, toss_noise_m)
	var s := ThrownStone.new()
	s.from = from + Vector2(0, -2)
	s.to = to
	s.item = item
	s.flight_s = clampf(from.distance_to(to) / (18.0 * NoiseBus.METER), 0.2, 0.6)
	p.get_parent().add_child(s)
	print("돌 던짐 → %s (남은 돌 %d)" % [to.round(), count()])
	return true
