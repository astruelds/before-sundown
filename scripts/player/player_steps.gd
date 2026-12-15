class_name PlayerSteps
extends Node
## 발소리·숨소리와 달리기 (1-12-1 1단계). 테오(Player)의 자식 노드 "Steps" (Player._ready에서 만든다).
## 규칙 (docs/game_data.md "1-1" 소리 표, data/player.json noise_m·sprint, vitals_2026_12_08.stamina.cost.sprint_per_s):
##   - 걸으면 step_interval_s마다 발소리 (낮 1m · 밤 5m), 달리면 더 크게 (낮 3m · 밤 8m)
##   - 가만히 서 있으면 breath_interval_s마다 숨소리 (낮 0 · 밤 1.5m) — 밤엔 숨까지 듣는다
##   - 구르기는 구를 때 한 번 (낮 3m · 밤 6m)
##   - Shift(sprint)를 누르고 있으면 걷기 × 1.6. 빵 기운을 초당 8 쓴다 (CLAUDE.md "Shift 달리기, 빵 기운을 씀")
##     기운이 바닥나면 걷기로 돌아오며 헉헉(gasp: 낮 2m · 밤 4m)
##   - 공격·막기·패링·구르기 중에는 달리지 않는다 (sprint.no_attack_block_hide)
## 소리는 Player.make_noise(kind)로 낸다 → NoiseBus → 반경 안 망자가 그 자리로 와서 수색.

## 걸을 때 발소리 간격 (초)
@export var step_interval_s: float = 0.5
## 가만히 있을 때 숨소리 간격 (초)
@export var breath_interval_s: float = 1.0

var is_sprinting: bool = false
var _player: Player
var _sprint: Dictionary = {}
var _step_left: float = 0.0
var _breath_left: float = 0.0
var _was_rolling: bool = false


func _ready() -> void:
	_player = get_parent() as Player
	_sprint = GameData.player.get("sprint", {})
	if _player.stamina:
		_player.stamina.breath_started.connect(_on_out_of_breath)


## 이동 속도에 곱할 값: 달리면 1.6, 아니면 1
func speed_mult() -> float:
	return float(_sprint.get("speed_mult", 1.6)) if is_sprinting else 1.0


## 지금 달릴 수 있는가: Shift를 누르고, 움직이고, 다른 행동 중이 아니고, 기운이 있을 때
func _want_sprint(moving: bool) -> bool:
	if not moving or not Input.is_action_pressed("sprint"):
		return false
	var p := _player
	if p.pose != "" or (p.health and (p.health.is_down() or p.health.is_pushed())):
		return false
	if (p.dodge and p.dodge.is_rolling()) or (p.attack and p.attack.is_attacking()) \
			or (p.block and p.block.is_blocking()) or (p.parry and p.parry.is_parrying()):
		return false
	return p.stamina == null or p.stamina.can_act()


func _physics_process(delta: float) -> void:
	var p := _player
	var moving := Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO \
		and p.velocity.length() > 1.0
	is_sprinting = _want_sprint(moving)
	if is_sprinting and p.stamina:
		p.stamina.spend(float(GameData.player.get("vitals_2026_12_08", {}).get("stamina", {}) \
			.get("cost", {}).get("sprint_per_s", 8)) * delta)

	# 구르기: 시작하는 순간 한 번
	var rolling := p.dodge != null and p.dodge.is_rolling()
	if rolling and not _was_rolling:
		p.make_noise("dodge")
	_was_rolling = rolling
	if rolling or (p.health and p.health.is_down()):
		return

	if moving:
		_breath_left = 0.0
		_step_left -= delta
		if _step_left <= 0.0:
			_step_left = step_interval_s
			p.make_noise("sprint" if is_sprinting else "walk")
	else:
		_step_left = 0.0  # 다시 걷기 시작하면 첫 걸음에 바로 소리
		_breath_left -= delta
		if _breath_left <= 0.0:
			_breath_left = breath_interval_s
			p.make_noise("breathing_still")  # 낮 0 = 소리 없음, 밤 1.5m


## 기운이 바닥났다 (달리다가든 싸우다가든): 헉헉
func _on_out_of_breath() -> void:
	is_sprinting = false
	_player.make_noise("gasp")
	print("헉헉 — 숨이 찬 소리 (gasp)")
