class_name BaliFetch
extends Node
## 발리의 동전 줍기 (docs/game_data.md "동물 동료가 주워 온다", player.json pickup.pet_fetch). 발리(BaliHelper·BaliScout)의 자식으로 붙인다.
## 발리 둘레 4m 안의 동전이 발리 쪽으로 날아오고(CoinPickup이 찾아온다), 발리는 받을 때 깡충 뛴다. 돈은 테오의 것이 된다.

const GROUP := "coin_pet"

## 지금 바쁜가 (싸우는 중이면 줍지 않는다). 발리가 정해 준다
var busy: Callable = Callable()
## 깡충 뛰는 높이(픽셀)와 시간(초)
@export var hop_px: float = 12.0
@export var hop_s: float = 0.3

static var _said_ms: int = -1000000   # "발리가 물어 왔다!"를 마지막으로 띄운 때
var _hop_left: float = 0.0


static func rule() -> Dictionary:
	return GameData.player.get("pickup", {}).get("pet_fetch", {}).get("barley", {})


## at에 떨어진 동전을 물어 올 수 있는 발리 (없으면 null)
static func near(tree: SceneTree, at: Vector2) -> BaliFetch:
	for n in tree.get_nodes_in_group(GROUP):
		var f := n as BaliFetch
		if f and f.can_fetch() and f.spot().distance_to(at) <= float(rule().get("radius_m", 4.0)) * NoiseBus.METER:
			return f
	return null


func _ready() -> void:
	add_to_group(GROUP)


func spot() -> Vector2:
	return (get_parent() as Node2D).global_position


func can_fetch() -> bool:
	return can_process() and (get_parent() as Node2D).is_visible_in_tree() and not (busy.is_valid() and busy.call())


## 동전을 받았다: 깡충. 알림은 가끔만 (line_again_s)
func got() -> void:
	_hop_left = hop_s
	var now := Time.get_ticks_msec()
	if now - _said_ms >= int(float(rule().get("line_again_s", 20.0)) * 1000.0):
		_said_ms = now
		Toast.say(get_tree(), tr("TOAST_BALI_FETCH"))


func _process(delta: float) -> void:
	if _hop_left > 0.0:
		_hop_left = maxf(0.0, _hop_left - delta)
		(get_parent() as Node2D).queue_redraw()


## 지금 몸을 얼마나 띄워 그릴까 (발리의 _draw가 쓴다)
func lift() -> Vector2:
	return Vector2(0, -sin((1.0 - _hop_left / hop_s) * PI) * hop_px) if _hop_left > 0.0 else Vector2.ZERO
