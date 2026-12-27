@tool
class_name Militia
extends Brawler
## 버들목 자경단원 (6장, 임시 색 네모). 무리 싸움(Brawler)의 마을 사람 편.
##   - 멧돼지: 정면으로 막지 않고 돌담 옆(post)으로 흩어져 있다가, 기절하면 다 같이 달려든다
##   - 밤: 창으로 찔러 망자를 넘어뜨리기만 한다 (성물이 없어 4초 뒤 다시 일어난다). 맡은 자리(post)에서 멀리 나가지 않는다
##   - 쓰러지면 옆에서 G를 2초 누르고 있어 일으킨다 (quests.json siege_buddlemok.day.allies.revive_hold_s)

## 서 있을 자리
var post: Vector2 = Vector2.INF
## 맡은 자리에서 이만큼까지만 나가 싸운다 (미터). 0이면 제한 없음
@export var leash_m: float = 0.0
## 걷는 빠르기 (미터/초)
@export var own_speed_mps: float = 3.0
## 일어날 때 HP (최대의 몇 할, 시험값)
@export var revive_hp: float = 0.5

var _help: Interactable
var _helper: Player = null
var _held: float = 0.0


static func make(at: Vector2, rule: Dictionary) -> Militia:
	var n := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Node
	n.set_script(load("res://scripts/companions/militia.gd"))
	var m := n as Militia
	m.side = "villager"
	m.kind = "human_looter"
	m.body_color = Color(0.42, 0.46, 0.34)
	m.own_hp = float(rule.get("hp", 60))
	m.own_damage = float(rule.get("damage", 6))
	m.own_speed_mps = float(rule.get("speed_mps", 3.0))
	m.attack_range_m = float(rule.get("range_m", 1.8))
	m.position = at
	m.post = at
	return m


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	add_to_group("militia")
	_help = Interactable.new()
	_help.kind = "npc"
	_help.label_key = "PROMPT_HELP_UP"
	_help.prompt_offset = Vector2(0, -44)
	_help.enabled = false
	_help.interacted.connect(_on_help)
	add_child(_help)
	OverHead.attach(self, _draw_help)


func _apply_time_rules(_night: bool = false) -> void:
	super._apply_time_rules(_night)
	speed = own_speed_mps * NoiseBus.METER


func _boar() -> Boar:
	for n in get_tree().get_nodes_in_group("boar_boss"):
		var b := n as Boar
		if b and not b.is_dead() and b.hp > 0.0:
			return b
	return null


func _is_foe(n: Variant) -> bool:
	if is_instance_valid(n) and n is Boar:
		return (n as Boar).is_stunned() and (n as Boar).hp > 0.0
	if not super._is_foe(n):
		return false
	return leash_m <= 0.0 or post.distance_to((n as Node2D).global_position) <= leash_m * NoiseBus.METER


func _pick_foe() -> void:
	var b := _boar()
	if b:
		foe = b if b.is_stunned() else null
		return
	super._pick_foe()


func _act(delta: float) -> void:
	super._act(delta)
	if foe == null and not hold and ai not in [AI.WINDUP, AI.SWING, AI.RECOVER] and post != Vector2.INF:
		_go(post, delta)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if Engine.is_editor_hint():
		return
	_help.enabled = state == State.DEAD and _helper == null
	if _helper == null:
		return
	if not Input.is_action_pressed("interact") or _helper.pose != "climb" or _helper.health.is_pushed() or _helper.health.is_down() or state != State.DEAD:
		_stop_help()
		return
	_held += delta
	if _held >= _hold_s():
		_stop_help()
		stand_up()


func _hold_s() -> float:
	return float(GameData.quests_all.get("siege_buddlemok", {}).get("day", {}).get("allies", {}).get("revive_hold_s", 2.0))


func _on_help(p: Player) -> void:
	if p.pose != "":
		return
	_helper = p
	_held = 0.0
	p.pose = "climb"
	p.velocity = Vector2.ZERO


func _stop_help() -> void:
	if _helper and _helper.pose == "climb":
		_helper.pose = ""
		_helper.queue_redraw()
	_helper = null
	_held = 0.0


func stand_up() -> void:
	revive()
	hp = max_hp * revive_hp
	_told_down = false
	collision_layer = FOLK_LAYER
	foe = null
	_set_ai(AI.CHASE)


## 멧돼지에게 들이받혔다: 바로 쓰러진다
func run_over(dir: Vector2, by: Node2D) -> void:
	if state != State.STAND:
		return
	(get_node("Hurtbox") as Hurtbox).take_hit({"damage": max_hp, "dir": dir, "from": by.global_position, "step": 1, "crit": false,
		"grade": "heavy", "push_m": 0.0, "knockdown": true, "attacker": by, "hit_point": _center()})


func _draw_help(c: CanvasItem) -> void:
	if state != State.DEAD:
		return
	c.draw_string(ThemeDB.fallback_font, Vector2(-5, -26), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.45, 0.35))
	if _helper:
		c.draw_rect(Rect2(-24, -52, 48, 7), Color(0.1, 0.1, 0.14, 0.85))
		c.draw_rect(Rect2(-23, -51, 46 * clampf(_held / _hold_s(), 0.0, 1.0), 5), Color(0.55, 0.85, 0.5))
