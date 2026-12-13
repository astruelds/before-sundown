class_name PlayerStamina
extends Node
## 빵 기운 (체력). 테오(Player)의 자식 노드 "Stamina".
## 규칙 (docs/game_data.md "HP와 체력 — 하트와 빵", data/player.json vitals_2026_12_08.stamina):
##   - 빵 막대 두 겹: 진한 부분 = 배부름(GameState.hunger, 음식으로만 참), 밝은 부분 = 지금 쓸 수 있는 기운(GameState.vigor)
##   - 공격·구르기·막아서 맞기·패링이 기운을 바로 쓴다 (cost)
##   - 마지막으로 쓴 뒤 0.8초 쉬면 초당 35씩, **배부름까지만** 다시 찬다
##   - 기운이 0이 되면 1초 숨 고르기: 그동안 공격·구르기·막기·패링을 못 한다
##     기운이 조금이라도 남아 있으면 그 행동은 할 수 있고, 모자란 만큼은 0에서 멈춘다
##   - 싸울수록 배가 고프다: 쓴 기운의 5%만큼 배부름이 깎이고, 움직이는 동안 1분에 1씩 줄어든다
## 달리기(초당 8)는 달리기를 만들 때, 30% 이하 파괴력 ×0.9와 굶주림은 음식을 만들 때 붙인다.

signal breath_started   # 숨 고르기 시작 (말풍선·소리를 나중에 붙인다)

var _player: Player
var _rules: Dictionary = {}
var _since_spend: float = 99.0
var _breath_left: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	_rules = GameData.player.get("vitals_2026_12_08", {}).get("stamina", {})
	GameState.vigor = GameState.hunger


## 행동 이름(cost의 키: attack_1, dodge, block_hit, parry …)의 기운 값
func cost_of(action: String) -> float:
	return float(_rules.get("cost", {}).get(action, 0.0))


## 숨 고르는 중이면 공격·구르기·막기·패링을 못 한다
func is_out_of_breath() -> bool:
	return _breath_left > 0.0


func can_act() -> bool:
	return not is_out_of_breath() and GameState.vigor > 0.0


## 기운을 쓴다. 할 수 없으면(숨 고르는 중·기운 0) false, 쓰면 true.
func try_spend(action: String) -> bool:
	if not can_act():
		return false
	spend(cost_of(action))
	return true


## 이미 일어난 일(막아서 맞기 등)의 기운을 뺀다. 할 수 있는지는 묻지 않는다.
func spend(amount: float) -> void:
	if amount <= 0.0:
		return
	var used := minf(amount, GameState.vigor)
	GameState.vigor -= used
	_since_spend = 0.0
	# 싸울수록 배가 고프다
	GameState.hunger = maxf(0.0, GameState.hunger - used * float(_rules.get("fullness_drain", {}).get("per_cost_point", 0.05)))
	GameState.vigor = minf(GameState.vigor, GameState.hunger)
	if GameState.vigor <= 0.0 and _breath_left <= 0.0:
		_breath_left = _breath_s()
		breath_started.emit()
		print("기운이 바닥났다: %.0f초 숨 고르기" % _breath_s())


func _breath_s() -> float:
	return float(_rules.get("empty_breath_s", 1.0))


func _physics_process(delta: float) -> void:
	_since_spend += delta
	_breath_left = maxf(0.0, _breath_left - delta)
	# 쉬면 다시 찬다 (배부름까지만)
	var regen: Dictionary = _rules.get("regen", {})
	if _since_spend >= float(regen.get("delay_s", 0.8)):
		GameState.vigor = minf(GameState.hunger, GameState.vigor + float(regen.get("per_s", 35)) * delta)
	# 움직이는 동안 배가 천천히 꺼진다 (1분에 1). 쓰러져 있을 때는 멈춤
	if not (_player.health and _player.health.is_down()):
		var per_min := float(_rules.get("fullness_drain", {}).get("per_minute", 1.0))
		GameState.hunger = maxf(0.0, GameState.hunger - per_min / 60.0 * delta)
		GameState.vigor = minf(GameState.vigor, GameState.hunger)
