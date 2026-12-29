class_name PlayerParry
extends Node2D
## 패링 (1-7b, 1-9c). Player 장면의 자식 "Parry"로 붙는다.
## 2026-12-14 세키로식: F(block)를 맞기 직전 0.2초 안에 누르기 시작하면 패링, 계속 누르고 있으면 막기 (PlayerBlock이 판정해 succeed()를 부름).
## 우클릭(parry)도 당분간 같은 패링으로 남긴다 (쳐내는 동작 0.61초).
## 성공 표시: 부딪힌 자리 위 "PARRY!" 0.5초, 흰 불꽃 크게 + 바깥으로 퍼지는 고리, '띵' 소리(파일이 없으면 코드로 만든 소리).
## 시험용 표시: 화면 구석 "패링 성공 (0.12초 전) / 너무 늦음 / 너무 이름" (설정 parry_timing_hint).
## 규칙 (CLAUDE.md 5절, weapons.json combo.parry_anim, shields.json block_rules.parry):
##   - 우클릭을 누른 뒤 0.2초(window_s) 안에 앞쪽에서 맞으면 패링 성공: 피해 0, 때린 적이 1초 휘청.
##   - 성공하면 0.6초 안에 좌클릭 = 2타 그림의 남은 절반으로 반격, 피해 ×1.5, **반드시 치명타** (PlayerAttack이 함).
##     저절로 반격하지 않는다. 놓치면 일반 연속 공격 1타부터.
##   - 쳐내는 동작(2타 그림 앞 절반 → 되돌림, frame_ms 합 약 0.61초) 동안은 다시 패링·공격 못 하고 걸음이 느리다.
##     0.2초가 지난 뒤 맞으면 그냥 맞는다 (헛친 틈).

## 쳐내는 범위 (앞쪽 각도). 2타 가로베기와 같은 120°
@export var parry_arc_deg: float = 120.0
## 반격할 수 있는 시간 (초) — weapons.json combo.parry_anim.counter_on_success "0.6초 안에 좌클릭"
@export var counter_window_s: float = 0.6
## 동작 그림(임시): 쳐내는 호의 반지름
@export var swing_radius: float = 26.0

var _player: Player
var _motion_left: float = 0.0      # 쳐내는 동작이 끝나기까지
var _motion_total: float = 0.61
var _since_press: float = 99.0
var _dir: Vector2 = Vector2.DOWN
var _success_left: float = 0.0     # 성공 반짝 (그림)
var _rim_left: float = 0.0         # 몸 둘레 금빛 테두리가 사라지기까지 (실제 시간, data/fx.json parry_rim)


func _ready() -> void:
	_player = get_parent() as Player
	position = _player.aim_origin
	var anim: Dictionary = GameData.weapons_all.get("combo", {}).get("parry_anim", {}).get("parry", {})
	var total := 0.0
	for ms in anim.get("frame_ms", []):
		total += float(ms) / 1000.0
	if total > 0.0:
		_motion_total = total


func is_parrying() -> bool:
	return _motion_left > 0.0


func get_parry_dir() -> Vector2:
	return _dir


func _window_s() -> float:
	return float(GameData.shields_all.get("block_rules", {}).get("parry", {}).get("window_s", 0.2))


func _physics_process(delta: float) -> void:
	_since_press += delta
	if _hint_left > 0.0:
		_hint_left -= TimeFx.real_delta(delta)
		if _hint_left <= 0.0 and _hint_label:
			_hint_label.visible = false
	_motion_left = maxf(0.0, _motion_left - delta)
	_success_left = maxf(0.0, _success_left - delta)
	_rim_left = maxf(0.0, _rim_left - TimeFx.real_delta(delta))
	var rolling := (_player.dodge != null and _player.dodge.is_rolling()) \
		or (_player.health != null and _player.health.is_down()) or _player.is_hidden() \
		or _player.combat_locked_by_sneak() \
		or (_player.attack != null and not _player.attack.can_cancel())  # 타격 프레임 전엔 끊고 쳐낼 수 없다
	if Input.is_action_just_pressed("parry") or Input.is_action_just_pressed("block"):
		note_press()
	if Input.is_action_just_pressed("parry") and _motion_left <= 0.0 and not rolling:
		if _player.stamina == null or _player.stamina.try_spend("parry"):  # 빵 기운 3, 숨 고르는 중엔 못 함
			_start()
	queue_redraw()


func _start() -> void:
	if _player.attack:
		_player.attack.reset_combo()  # 패링을 누르면 연속 공격은 끊긴다
	_dir = _player.get_aim_direction()
	_since_press = 0.0
	_motion_left = _motion_total


## 테오가 맞기 직전에 부른다. 패링에 성공하면 true (info의 피해를 0으로 바꾸고 "block" = "parry").
func try_parry(info: Dictionary) -> bool:
	if _motion_left <= 0.0:
		return false
	if _since_press > _window_s():
		if not info.get("unblockable", false):
			note_too_early(_since_press)  # 우클릭이 너무 일렀다 (헛친 틈에 맞음)
		return false
	if info.get("unblockable", false):
		return false
	var from: Vector2 = info.get("from", global_position)
	var to_attacker := from - global_position
	if to_attacker.length() > 0.5 and abs(_dir.angle_to(to_attacker)) > deg_to_rad(parry_arc_deg) / 2.0:
		return false
	succeed(info, _since_press)
	return true


## 패링 성공 (우클릭·F 공통): 피해 0, 때린 적 1초 휘청, 0.6초 반격 기회, 성공 연출.
## pressed_ago = 누른 뒤 맞기까지 걸린 시간 (시험용 표시)
func succeed(info: Dictionary, pressed_ago: float) -> void:
	var rule: Dictionary = GameData.shields_all.get("block_rules", {}).get("parry", {})
	info["damage"] = float(info.get("damage", 0.0)) * float(rule.get("damage_taken", 0.0))
	info["block"] = "parry"
	var attacker := info.get("attacker") as HitBody
	if attacker:
		attacker.stagger(float(rule.get("enemy_stagger_s", 1.0)))
		if _player.attack:
			_player.attack.open_counter(attacker, counter_window_s)
	_success_left = 0.15
	_rim_left = _rim_s()
	queue_redraw()  # 곧 세상이 0.08초 멈춘다: 멈춘 동안에도 테두리가 보이게
	var from: Vector2 = info.get("from", global_position)
	var at: Vector2 = info.get("hit_point", global_position + (from - global_position).limit_length(16.0))
	HitFeel.spawn_parry(_player.get_parent(), at)     # 흰 불꽃 크게 + 퍼지는 고리
	_spawn_label(at)                                   # "PARRY!"
	HitFeel.shake_camera(get_tree(), HitFeel.grade("normal"))
	_success_fx(attacker)
	show_timing("PARRY_HINT_OK", pressed_ago)


## 패링 성공 연출 (weapons.json combo.parry_anim.success_fx):
##   "챙—!" 소리 → 둘 다 0.08초 멈춤 → 0.3초 느리게(세상 0.5배, 테오 0.8배) → 그 사이 좌클릭하면 바로 풀리며 반격.
##   3초 안에 다시 패링하면 느리게는 없이 소리·멈춤만. 설정 parry_slow를 끄면 멈춤만. 휘청이는 적 몸에 노란 테두리.
func _success_fx(attacker: HitBody) -> void:
	var fx: Dictionary = GameData.weapons_all.get("combo", {}).get("parry_anim", {}).get("success_fx", {})
	if attacker:
		attacker.mark_parried()
	# 소리 차례: 따로 만든 "챙—!" 파일 → sfx_cues.json parry → 둘 다 없으면 코드로 만든 '띵'
	if not _play_sound(str(fx.get("sound", ""))) and not SfxCue.play(_player.get_parent(), global_position, "parry"):
		_play_ting()
	var settings := get_node_or_null("/root/Settings")
	var allow_slow: bool = settings == null or bool(settings.get("parry_slow"))
	TimeFx.parry_sequence(get_tree(), float(fx.get("hitstop_s", 0.08)), fx.get("slow", {}), allow_slow)


## 소리 자리: assets/audio/sfx/defend/{이름}_01~04 (hit_sfx.defend_files_ko). 파일이 없으면 false
func _play_sound(sound_name: String) -> bool:
	if sound_name == "":
		return false
	for ext in ["ogg", "wav"]:
		var path := "res://assets/audio/sfx/defend/%s_%02d.%s" % [sound_name, randi_range(1, 4), ext]
		if ResourceLoader.exists(path):
			var p := AudioStreamPlayer2D.new()
			p.stream = load(path)
			p.bus = SfxCue.bus
			p.global_position = global_position
			_player.get_parent().add_child(p)
			p.finished.connect(p.queue_free)
			p.play()
			return true
	return false


static var _ting: AudioStreamWAV


## 임시 '띵' 소리: 높은 사인파 두 개(2.4kHz·3.6kHz)를 빠르게 줄어들게 섞어 코드로 만든다 (0.35초, 한 번 만들어 둠)
func _play_ting() -> void:
	if _ting == null:
		var rate := 22050
		var n := int(rate * 0.35)
		var bytes := PackedByteArray()
		bytes.resize(n * 2)
		for i in n:
			var t := float(i) / rate
			var v := (0.6 * sin(TAU * 2400.0 * t) + 0.3 * sin(TAU * 3600.0 * t)) * exp(-t * 14.0) * 0.5
			bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
		_ting = AudioStreamWAV.new()
		_ting.format = AudioStreamWAV.FORMAT_16_BITS
		_ting.mix_rate = rate
		_ting.data = bytes
	var p := AudioStreamPlayer.new()
	p.stream = _ting
	p.bus = SfxCue.bus
	p.volume_db = -6.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## "PARRY!" 글자 (영어 그대로): 부딪힌 자리 위에서 조금 떠오르며 0.5초 뒤 사라진다 (weapons.json parry_anim.success_fx.label)
func _spawn_label(at: Vector2) -> void:
	var fx: Dictionary = GameData.weapons_all.get("combo", {}).get("parry_anim", {}).get("success_fx", {})
	var path := str(fx.get("label", "assets/fx/parry/parry_label.png"))
	if not path.begins_with("res://"):
		path = "res://" + path
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.z_index = 10
	sp.global_position = at + Vector2(0, -24)
	_player.get_parent().add_child(sp)
	var time := float(fx.get("label_time_s", 0.5))
	var tw := sp.create_tween()
	tw.set_ignore_time_scale(true)  # 슬로우 중에도 실제 0.5초
	tw.tween_property(sp, "global_position:y", sp.global_position.y - 10.0, time)
	tw.parallel().tween_property(sp, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.tween_callback(sp.queue_free)


# ---------------------------------------------------------------- 시험용 타이밍 표시

var _hint_layer: CanvasLayer
var _hint_label: Label
var _hint_left: float = 0.0
var _last_unparried_ms: int = -100000   # 패링 못 하고 앞에서 맞은 때 (너무 늦음 판정)


## 화면 구석에 "패링 성공 (0.12초 전)" 같은 글을 1.5초 보여 준다. 설정 parry_timing_hint가 꺼져 있으면 안 보임
func show_timing(key: String, seconds: float) -> void:
	var settings := get_node_or_null("/root/Settings")
	if settings and not bool(settings.get("parry_timing_hint")):
		return
	if _hint_label == null:
		_hint_layer = CanvasLayer.new()
		_hint_layer.layer = 11
		add_child(_hint_layer)
		_hint_label = Label.new()
		_hint_label.position = Vector2(24, 200)  # 왼쪽, 상태창 아래
		_hint_label.add_theme_font_size_override("font_size", 26)
		_hint_label.add_theme_constant_override("outline_size", 6)
		_hint_label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12))
		_hint_layer.add_child(_hint_label)
	_hint_label.text = tr(key).replace("{s}", "%.2f" % seconds)
	_hint_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0) if key == "PARRY_HINT_OK" else Color(1.0, 0.8, 0.4))
	_hint_label.visible = true
	_hint_left = 1.5
	print("패링 표시: ", _hint_label.text)


## 막기 상태로 맞았지만 누른 지 0.2초가 지났다 (F를 너무 일찍 누름)
func note_too_early(pressed_ago: float) -> void:
	if pressed_ago < 1.0:  # 1초 넘게 누르고 있었으면 그냥 막기 (표시 안 함)
		show_timing("PARRY_HINT_EARLY", pressed_ago)


## 패링·막기 없이 맞았다: 이 직후 F·우클릭을 누르면 "너무 늦음"
func note_unparried_hit() -> void:
	_last_unparried_ms = Time.get_ticks_msec()


## F·우클릭을 막 눌렀다: 방금(0.3초 안) 맞았으면 "너무 늦음 (0.08초 늦음)"
func note_press() -> void:
	var late := float(Time.get_ticks_msec() - _last_unparried_ms) / 1000.0
	if late <= 0.3:
		show_timing("PARRY_HINT_LATE", late)
		_last_unparried_ms = -100000


func _rim_s() -> float:
	return float(ParticleFx.data().get("parry_rim", {}).get("time_s", 0.45))


## 패링 성공: 테오 몸 둘레의 금빛 테두리가 밝았다가 흐려진다 (임시 그림: 몸 네모 둘레. 도트 그림을 붙이면 윤곽선 셰이더로 바꾼다)
func _draw_rim() -> void:
	var k := _rim_left / maxf(_rim_s(), 0.01) * HitFeel.flash_mult()
	if k <= 0.0:
		return
	var rim: Dictionary = ParticleFx.data().get("parry_rim", {})
	var col := Color(str(rim.get("color", "#ffd24a")))
	var w := float(rim.get("width_px", 3.0))
	var size := _player.body_size
	var body := Rect2(-size.x / 2.0, -size.y, size.x, size.y)
	body.position -= position  # 이 노드는 몸통 가운데에 있다: 발밑 기준으로 되돌린다
	body = body.grow(float(rim.get("spread_px", 12.0)) * (1.0 - _rim_left / maxf(_rim_s(), 0.01)))  # 바깥으로 번진다
	draw_rect(body.grow(w * 1.8), Color(col, 0.35 * k), false, w * 2.0)
	draw_rect(body.grow(w * 0.5), Color(col, k), false, w)


## 임시 그림: 누른 뒤 0.2초 동안 앞쪽 호를 빠르게 긋고, 성공하면 금빛으로 번쩍
func _draw() -> void:
	_draw_rim()
	if _motion_left <= 0.0 and _success_left <= 0.0:
		return
	var half := deg_to_rad(parry_arc_deg) / 2.0
	var base := _dir.angle()
	var in_window := _since_press <= _window_s()
	var t := clampf(_since_press / maxf(_window_s(), 0.01), 0.0, 1.0)
	if _success_left > 0.0:
		draw_arc(Vector2.ZERO, swing_radius, base - half, base + half, 16, Color(1.0, 0.85, 0.3), 3.0)
	elif in_window:
		# 오른쪽 끝에서 왼쪽 끝으로 쓸고 지나감 (가로베기)
		var a := lerpf(base + half, base - half, t)
		draw_arc(Vector2.ZERO, swing_radius, a, base + half, 12, Color(1, 1, 1, 0.7), 2.0)
		draw_line(Vector2.ZERO, Vector2.from_angle(a) * (swing_radius + 4.0), Color(0.6, 0.45, 0.28), 4.0)
	else:
		# 되돌리는 중 (헛친 틈): 무기를 다시 앞으로
		var back := 1.0 - _motion_left / _motion_total
		var a2 := lerpf(base - half, base, back)
		draw_line(Vector2.ZERO, Vector2.from_angle(a2) * (swing_radius - 4.0), Color(0.5, 0.38, 0.24, 0.8), 3.0)
