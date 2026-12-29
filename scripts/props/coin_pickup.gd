class_name CoinPickup
extends Node2D
## 땅에 떨어진 동전 더미 (1-13 2단계). docs/game_data.md "주울 것" 표, player.json pickup.coins.
##   - 그림: 동전 하나 + 개수 숫자 (은화 = 흰 은색, 동화 = 구리색). 2초마다 반짝
##   - 테오가 3m(magnet_m) 안에 오면 0.25초(fly_seconds) 동안 테오에게 날아와 저절로 들어간다 (가방이 차도 동전은 주움)
##   - 테오가 멀어도 발리가 4m 안에 있으면 발리 쪽으로 날아가 테오의 돈이 된다 (BaliFetch)
##   - 들어가면 화면 오른쪽 아래에 "은화 +2"가 1.5초 (Toast)
##   - 생길 때 짐·망자 자리에서 톡 튀어나와 떨어진다 (pop_from)

## 은화면 true, 동화면 false
@export var silver: bool = false
## 몇 개
@export var count: int = 1
## 튀어나오는 높이 (픽셀)
@export var pop_height: float = 18.0
## 튀어나오는 시간 (초)
@export var pop_s: float = 0.3

var _player: Node2D
var _flying: float = -1.0      # 날아가는 중이면 0 → 1
var _fly_from: Vector2
var _pet: BaliFetch            # 테오가 아니라 발리에게 날아가는 중이면
var _pop_left: float = 0.0
var _pop_from: Vector2
var _pop_to: Vector2
var _t: float = 0.0


## 동전 더미를 하나 만들어 from에서 to로 톡 튀어나오게 떨어뜨린다 (짐·망자가 부름)
static func drop(parent: Node, from: Vector2, to: Vector2, is_silver: bool, n: int) -> CoinPickup:
	if n <= 0 or parent == null:
		return null
	var coin := CoinPickup.new()
	coin.silver = is_silver
	coin.count = n
	parent.add_child(coin)
	coin.global_position = to
	coin.pop_from(from)
	return coin


## from에서 지금 자리로 톡 튀어나오게 한다 (add_child 뒤에 부른다)
func pop_from(from: Vector2) -> void:
	_pop_from = from
	_pop_to = global_position
	_pop_left = pop_s
	global_position = from


func _ready() -> void:
	add_to_group("coin_pickup")


func _coins_rule() -> Dictionary:
	return GameData.player.get("pickup", {}).get("coins", {})


func _process(delta: float) -> void:
	_t += delta
	if _pop_left > 0.0:
		_pop_left = maxf(0.0, _pop_left - delta)
		var k := 1.0 - _pop_left / pop_s
		global_position = _pop_from.lerp(_pop_to, k) + Vector2(0, -sin(k * PI) * pop_height)
		queue_redraw()
		if _pop_left <= 0.0:
			_merge_nearby()
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player == null:
			return
	var target := _player.global_position + Vector2(0, -20)
	if is_instance_valid(_pet):
		target = _pet.spot() + Vector2(0, -20)
	if _flying < 0.0:
		var magnet := float(_coins_rule().get("magnet_m", 3.0)) * NoiseBus.METER
		if global_position.distance_to(_player.global_position) <= magnet:
			_flying = 0.0
			_fly_from = global_position
		else:
			_pet = BaliFetch.near(get_tree(), global_position)
			if _pet:
				_flying = 0.0
				_fly_from = global_position
	else:
		_flying = minf(1.0, _flying + delta / float(_coins_rule().get("fly_seconds", 0.25)))
		global_position = _fly_from.lerp(target, _flying * _flying)  # 점점 빨라지며 빨려 든다
		if _flying >= 1.0:
			_take()
			return
	queue_redraw()


## 1m 안에 같은 돈 더미가 있으면 하나로 합쳐 숫자만 늘린다 (loot.json coin_drops.ground.merge_ko)
func _merge_nearby() -> void:
	for other in get_tree().get_nodes_in_group("coin_pickup"):
		var o := other as CoinPickup
		if o == null or o == self or o.silver != silver or o._flying >= 0.0 or o._pop_left > 0.0:
			continue
		if o.global_position.distance_to(global_position) <= NoiseBus.METER:
			o.count += count
			o.queue_redraw()
			queue_free()
			return


## 돈에 더하고 알림을 띄운다
func _take() -> void:
	var per := int(GameData.currency.get("copper_per_silver", 10))
	GameState.add_money(count * (per if silver else 1))
	Toast.coins(get_tree(), silver, count)
	SfxCue.play(get_parent(), global_position, "pickup_coins" if count > 1 else "pickup_coin")
	ParticleFx.burst(get_parent(), global_position + Vector2(0, -8), "pickup_glint")
	if is_instance_valid(_pet):
		_pet.got()
	print("동전 주움: %s %d (지금 은화 %d 동화 %d)" % ["은화" if silver else "동화", count, GameState.get_silver(), GameState.get_copper_rest()])
	queue_free()


func _draw() -> void:
	var face := Color(0.86, 0.88, 0.92) if silver else Color(0.8, 0.5, 0.25)
	var rim := face.darkened(0.35)
	if _flying < 0.0 and _pop_left <= 0.0:
		draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 7, Color(0, 0, 0, 0.35))  # 바닥 그림자
		draw_set_transform(Vector2.ZERO)
	var c := Vector2(0, -7)
	draw_circle(c, 7, rim)
	draw_circle(c, 5.5, face)
	draw_rect(Rect2(c + Vector2(-1, -3), Vector2(2, 6)), rim)  # 동전 무늬
	# 2초마다 반짝 (0.2초): 동전 위 흰 십자 빛
	var s := fmod(_t, 2.0)
	if s < 0.2:
		var a := 1.0 - s / 0.2
		var sp := c + Vector2(4, -4)
		draw_line(sp + Vector2(-5, 0), sp + Vector2(5, 0), Color(1, 1, 1, a), 1.0)
		draw_line(sp + Vector2(0, -5), sp + Vector2(0, 5), Color(1, 1, 1, a), 1.0)
	if count > 1 and _flying < 0.0:
		var font := ThemeDB.fallback_font
		var txt := str(count)
		var at := c + Vector2(8, 5)
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_string(font, at + o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.05, 0.05, 0.1))
		draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
