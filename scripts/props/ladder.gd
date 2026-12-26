@tool
class_name Ladder
extends Interactable
## 사다리 (4장, player.json ladder). 위치(원점) = 사다리 발밑. 집(RoofHouse) 앞벽에 기대 있다.
##   - 앞에 서서 W = 붙잡고 오르기, S = 내려가기. 지붕에서는 사다리 앞에서 S = 내려가기
##   - 오르는 동안 공격·막기·구르기·던지기를 못 한다 (Player.LOCK_POSES)
##   - can_lay면 땅에서 G = 사다리 눕히기 (TimingBar "ladder_lay"). '조용히' 구간에서 멈추면 소리 없이,
##     벗어나면 "쿵" 하고 큰 소리(miss_noise_m)가 난다 → thudded 시그널 (미션이 들킴으로 처리)
##   - 눕힌 사다리는 쓸 수 없다. 누가 다시 세우면 stand_up()

## 사다리가 바닥에 누웠다 (quiet = 조용히 성공했나)
signal laid(quiet: bool)
## 쿵 소리를 냈다 (들킴)
signal thudded

## 기댄 집
@export var house_path: NodePath
## G로 눕힐 수 있나 (아니면 G도 오르기)
@export var can_lay: bool = false:
	set(v):
		can_lay = v
		label_key = "LADDER_LAY_START" if v else "PROMPT_CLIMB"  # 미션이 도중에 켤 수 있다 (4장 지붕 1·2)
		queue_redraw()
## 에디터에서 보이는 높이 (게임에서는 집 앞벽 높이를 쓴다)
@export var height: float = 88.0:
	set(v): height = v; queue_redraw()
## W를 이만큼 누르고 있으면 붙잡는다 (초). G로 눕히려고 다가설 때 잘못 오르지 않게
@export var grab_hold_s: float = 0.25

var house: RoofHouse
var is_laid: bool = false
var _climber: Player = null
var _climb: float = 0.0        # 발이 올라온 높이 (픽셀)
var _hold: float = 0.0
var _step_left: float = 0.0
var _laying: bool = false
var _lean: float = 0.0         # 눕는 정도 (0 = 서 있음, 1 = 바닥)


func _init() -> void:
	kind = "ladder"
	label_key = "PROMPT_CLIMB"
	prompt_offset = Vector2(0, -104)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	OverHead.attach_text(self, _draw_prompt)
	process_physics_priority = 5
	house = get_node_or_null(house_path) as RoofHouse
	if house:
		height = house.wall_h
		house.ladders.append(self)


func _rule() -> Dictionary:
	return GameData.player.get("ladder", {})


func get_range_px() -> float:
	return float(_rule().get("range_m", 1.0)) * NoiseBus.METER


func _find_player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _on_interact(player: Player) -> void:
	if is_laid or player.pose != "" or player.is_elevated():
		return
	if can_lay:
		_start_lay(player)
	else:
		_grab(player, 0.0)


# ---------------------------------------------------------------- 오르내리기

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := _find_player()
	if p == null or is_laid:
		return
	if _laying:
		_update_lay(p)
		return
	if _climber:
		_update_climb(p, delta)
		return
	# 안내: 지붕 위에 있으면 땅의 G 안내를 띄우지 않는다
	enabled = not p.is_elevated()
	if p.pose != "" or house == null or (p.health and p.health.is_down()):
		_hold = 0.0
		return
	var want := false
	if p.is_elevated():
		want = Input.is_action_pressed("move_down") and p.global_position.distance_to(_top()) < 22.0
	else:
		var off := p.global_position - global_position
		want = Input.is_action_pressed("move_up") and absf(off.x) < 16.0 and off.y > -4.0 and off.y < 22.0
	_hold = _hold + delta if want else 0.0
	if _hold >= grab_hold_s:
		_grab(p, height if p.is_elevated() else 0.0)
	queue_redraw()


## 지붕 위 사다리 앞자리
func _top() -> Vector2:
	return Vector2(global_position.x, house.roof_rect().end.y) if house else global_position + Vector2(0, -height)


func _grab(p: Player, from_height: float) -> void:
	if house == null:
		return
	_hold = 0.0
	_climber = p
	_climb = from_height
	_step_left = 0.0
	p.pose = "climb"
	if p.steps:
		p.steps.set_crouched(false)
	p.set_elevated(maxf(1.0, _climb))
	p.queue_redraw()


func _update_climb(p: Player, delta: float) -> void:
	if p.health and (p.health.is_down() or p.health.is_pushed()):
		_release(p, global_position + Vector2(0, 12))  # 맞아서 떨어졌다
		return
	var dir := Input.get_axis("move_up", "move_down")
	_climb = clampf(_climb - dir * float(_rule().get("climb_mps", 1.6)) * NoiseBus.METER * delta, 0.0, height)
	p.global_position = global_position + Vector2(0, -_climb)
	p.set_elevated(maxf(1.0, _climb))
	if dir != 0.0:
		_step_left -= delta
		if _step_left <= 0.0:
			_step_left = 0.4
			var n: Dictionary = _rule().get("noise_m", {})
			NoiseBus.make_noise(global_position, float(n.get("night" if GameState.is_night else "day", 0.5)))
	if dir < 0.0 and _climb >= height:
		_climber = null
		p.pose = ""
		p.global_position = _top()
		house.enter(p)
		p.queue_redraw()
	elif dir > 0.0 and _climb <= 0.0:
		_release(p, global_position + Vector2(0, 12))


## 땅으로 내려섰다
func _release(p: Player, at: Vector2) -> void:
	_climber = null
	p.pose = ""
	p.global_position = at
	house.leave()
	p.set_elevated(0.0)
	p.queue_redraw()


# ---------------------------------------------------------------- 눕히기

func _start_lay(p: Player) -> void:
	var bar := TimingBar.find(get_tree())
	if bar == null or not bar.start("ladder_lay", p, "lay", _on_lay_done):
		return
	_laying = true
	enabled = false
	p.global_position = global_position + Vector2(0, 12)


func _update_lay(p: Player) -> void:
	var bar := TimingBar.find(get_tree())
	if p.health and (p.health.is_down() or p.health.is_pushed()):
		bar.force_miss()
		return
	_lean = clampf(bar.ratio / float(bar.zone()[1]), 0.0, 1.0) * 0.95  # 바늘 = 사다리가 눕는 속도
	queue_redraw()


func _on_lay_done(result: String, _ratio: float) -> void:
	_laying = false
	is_laid = true
	enabled = false
	_lean = 1.0
	queue_redraw()
	if result != "ok":
		var bar: Dictionary = GameData.player.get("timing_bar", {}).get("bars", {}).get("ladder_lay", {})
		NoiseBus.make_noise(global_position, float(bar.get("miss_noise_m", 12.0)))
		thudded.emit()
	laid.emit(result == "ok")


## 누가 사다리를 다시 세웠다 (지붕 1에서 들켰을 때 지붕 2의 약탈자)
func stand_up() -> void:
	is_laid = false
	enabled = true
	_lean = 0.0
	queue_redraw()


# ---------------------------------------------------------------- 임시 그림

func _draw() -> void:
	var wood := Color(0.62, 0.45, 0.26)
	var line := Color(0.25, 0.16, 0.09)
	draw_set_transform(Vector2.ZERO, _lean * PI / 2.0)
	for x in [-9.0, 9.0]:
		draw_line(Vector2(x, 2), Vector2(x, -height - 8), line, 5.0)
		draw_line(Vector2(x, 2), Vector2(x, -height - 8), wood, 3.0)
	var y := -8.0
	while y > -height - 4:
		draw_line(Vector2(-9, y), Vector2(9, y), wood.lightened(0.1), 3.0)
		y -= 13.0
	draw_set_transform(Vector2.ZERO)


## 오르기·내려가기 안내 (맨 위 층)
func _draw_prompt(c: CanvasItem) -> void:
	if Engine.is_editor_hint() or is_laid or _laying or _climber:
		return
	# 오르기 안내 [W] (눕히기 G 안내와 함께 보이게 옆에). 지붕 위에서는 [S] 내려가기
	var p := _find_player()
	if p == null or p.pose != "" or house == null:
		return
	if p.is_elevated():
		if p.global_position.distance_to(_top()) < 40.0:
			PlayerInteract.draw_prompt(c, "move_down", tr("PROMPT_CLIMB_DOWN"), _top() - global_position + Vector2(0, -84), 18)
	elif can_lay and p.global_position.distance_to(global_position) <= get_range_px():
		PlayerInteract.draw_prompt(c, "move_up", tr("PROMPT_CLIMB"), Vector2(0, -132), 18)
