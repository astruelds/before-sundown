class_name RoofRaider
extends Node2D
## 지붕 위 약탈자 (4장, 임시 색 네모). 던지는 사람(thrower) 또는 망보는 사람(watcher).
##   - 던지는 사람은 throw_every_s마다 항아리를 jar_target으로 던진다. 항아리가 깨지면 큰 소리 → 망자가 그쪽으로 몰린다
##   - 테오가 뒤에 서 있을 때 항아리가 날아가면 타이밍 바가 뜬다. '쨍그랑' 구간에서 공격하면 소리가 묻혀 기절
##   - 구간을 벗어나 때리거나, 바 없이 그냥 때리면 '퍽' → 들킴(noticed)
##   - 망보는 사람을 먼저 재워야 한다: 깨어 있는데 던지는 사람을 재우면 들킨다
## 싸우는 AI는 없다 (들킨 뒤의 일은 4장 미션이 정한다).

signal jar_thrown
signal knocked_out(who: RoofRaider)
signal noticed(who: RoofRaider)

@export_enum("thrower", "watcher", "chief") var role: String = "watcher"
## 같은 지붕의 무리 이름 (서로의 항아리 소리를 듣는다)
@export var team: String = "roof1"
## 항아리가 떨어지는 곳 (맵 좌표)
@export var jar_target: Vector2 = Vector2.ZERO
@export var throw_every_s: float = 4.0
## 이 거리 안, 뒤쪽에 있어야 재울 수 있다 (미터)
@export var reach_m: float = 1.3
@export var body_color: Color = Color(0.55, 0.35, 0.3)
## 몸 크기 배율 (두목 1.2)
@export var size_mult: float = 1.0

var is_out: bool = false
var is_alert: bool = false
var _throw_left: float = 0.0
var _jar: float = -1.0          # 항아리가 날아가는 중 (0 → 1)
var _jar_s: float = 0.7


func _ready() -> void:
	add_to_group("roof_raider")
	z_index = 1                 # 지붕보다 위에 그린다
	OverHead.attach(self, _draw_stars)
	_throw_left = throw_every_s
	_connect_player.call_deferred()


func _connect_player() -> void:
	var p := _player()
	if p and p.attack:
		p.attack.swung.connect(_on_player_swung)


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _facing() -> Vector2:
	return (jar_target - global_position).normalized()


## 테오가 지붕 위, 닿는 거리, 뒤쪽에 있나
func can_be_hit_by(p: Player) -> bool:
	if is_out or p == null or not p.is_elevated() or p.pose == "climb":
		return false
	var off := p.global_position - global_position
	return off.length() <= reach_m * NoiseBus.METER and _facing().dot(off.normalized()) < 0.2


func _team() -> Array[RoofRaider]:
	var out: Array[RoofRaider] = []
	for n in get_tree().get_nodes_in_group("roof_raider"):
		var r := n as RoofRaider
		if r and r.team == team:
			out.append(r)
	return out


func _physics_process(delta: float) -> void:
	if _jar >= 0.0:
		_jar += delta / _jar_s
		if _jar >= 1.0:
			_jar = -1.0
			# 쨍그랑: 망자가 이 소리로 몰린다 (noise_lure.jar_noise_m)
			NoiseBus.make_noise(jar_target, float(GameData.player.get("noise_lure", {}).get("jar_noise_m", 14.0)))
	if role == "thrower" and not is_out and not is_alert:
		_throw_left -= delta
		if _throw_left <= 0.0:
			_throw_left = throw_every_s
			_throw()
	queue_redraw()


func _throw() -> void:
	# 항아리가 깨지는 순간 = 바늘이 '쨍그랑' 구간 한가운데
	var bar: Dictionary = GameData.player.get("timing_bar", {}).get("bars", {}).get("roof_knockout", {})
	var z: Array = bar.get("zone", [0.42, 0.58])
	_jar_s = float(bar.get("seconds", 1.4)) * (float(z[0]) + float(z[1])) / 2.0
	_jar = 0.0
	jar_thrown.emit()
	# 테오 뒤에 가장 가까운 한 사람에게만 바를 띄운다
	var p := _player()
	var best: RoofRaider = null
	for r in _team():
		if r.can_be_hit_by(p) and (best == null or r.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = r
	if best and p.pose == "":
		TimingBar.find(get_tree()).start("roof_knockout", p, "timing", best._on_bar_done)


func _on_bar_done(result: String, _ratio: float) -> void:
	if result == "skip":
		return  # 치지 않았다: 다음 항아리를 기다린다
	if result == "miss":
		_smack()
		return
	is_out = true
	knocked_out.emit(self)
	print("%s: 소리 없이 기절" % name)
	for r in _team():
		if r != self and not r.is_out and r.role == "watcher":
			r.notice()  # 망보는 사람이 봤다


## 타이밍 바 없이 그냥 때렸다: 퍽
func _on_player_swung(_step: int) -> void:
	if can_be_hit_by(_player()):
		_smack()


func _smack() -> void:
	var bar: Dictionary = GameData.player.get("timing_bar", {}).get("bars", {}).get("roof_knockout", {})
	NoiseBus.make_noise(global_position, float(bar.get("miss_noise_m", 12.0)))
	notice()


func notice() -> void:
	if is_alert or is_out:
		return
	is_alert = true
	noticed.emit(self)
	HitFeel.spawn_alert(get_parent(), global_position + Vector2(0, -66))
	print("%s: 들켰다" % name)


func _draw() -> void:
	var line := Color(0.15, 0.1, 0.08)
	if is_out:
		draw_rect(Rect2(-26, -16, 40, 16), body_color.darkened(0.3))
		draw_circle(Vector2(20, -9), 9, Color(0.85, 0.7, 0.58))
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size_mult)
	draw_rect(Rect2(-12, -36, 24, 36), body_color)
	draw_rect(Rect2(-12, -36, 24, 36), line, false, 1.0)
	draw_circle(Vector2(0, -44), 10, Color(0.85, 0.7, 0.58))
	var f := _facing()
	draw_line(Vector2(0, -28), Vector2(0, -28) + f * 18, Color(1, 0.4, 0.3) if is_alert else Color(0.9, 0.9, 0.6), 3.0)
	if role == "watcher":
		draw_rect(Rect2(-13, -56, 26, 5), Color(0.3, 0.3, 0.35))  # 망보는 사람 = 모자
	if role == "chief":  # 두목 = 어깨에 멘 도끼
		draw_line(Vector2(14, -4), Vector2(14, -58), Color(0.42, 0.3, 0.18), 4.0)
		draw_rect(Rect2(12, -62, 14, 14), Color(0.62, 0.63, 0.68))
	draw_set_transform(Vector2.ZERO)
	if _jar >= 0.0:
		var to := jar_target - global_position
		var at := to * _jar + Vector2(0, -40 * (1.0 - _jar) - sin(_jar * PI) * 60.0)
		draw_circle(at, 7, Color(0.7, 0.42, 0.28))


## 기절했을 때 머리 위를 도는 별 (맨 위 층)
func _draw_stars(c: CanvasItem) -> void:
	if not is_out:
		return
	var t := Time.get_ticks_msec() / 300.0
	for i in 3:
		var a := t + TAU * i / 3.0
		c.draw_circle(Vector2(20 + cos(a) * 14, -26 + sin(a) * 4), 2.0, Color(1, 0.9, 0.4))
