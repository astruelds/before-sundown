@tool
class_name Player
extends CharacterBody2D
## 테오 (지금은 색 네모). WASD로 8방향 걷고, 마우스 커서 쪽을 바라본다.
## 이 노드의 위치(원점) = 테오의 **발밑 가운데**. 그림은 위로, 부딪힘은 발밑만.
## 그림(teo8)이 붙으면 _draw() 대신 AnimatedSprite2D가 이 방향 이름으로 동작을 고른다.

## 8방향 이름. 그림 파일 이름과 같게 쓴다. 왼쪽 3방향은 오른쪽 그림을 좌우 반전한다.
const DIRS: Array[String] = ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]

## 바라보는 방향이 바뀔 때 기다리는 시간(초). 커서가 경계에서 흔들려도 그림이 떨리지 않게 (CLAUDE.md 10절).
@export var turn_delay: float = 0.1
## 살금 걸을 때 몸 높이 (임시 그림, 1 = 서 있을 때)
@export var sneak_height: float = 0.75
## 몸 크기 (픽셀). teo8: 몸 키 약 60.
@export var body_size: Vector2 = Vector2(32, 60):
	set(v): body_size = v; queue_redraw()
@export var body_color: Color = Color(0.3, 0.5, 0.9):
	set(v): body_color = v; queue_redraw()
## 겨누는 기준점 = 발밑에서 이만큼 위 (몸통 가운데). 커서 방향도, 공격 판정도 여기서 잰다.
@export var aim_origin: Vector2 = Vector2(0, -28)
## 0이 아니면 마우스 대신 이 방향을 본다 (연출 장면·자동 시험용. 평소엔 0)
var aim_override: Vector2 = Vector2.ZERO
## 특별한 자세 (""= 평소, "pray" = 무릎 꿇고 기도). 자세 중에는 움직이지 않는다
var pose: String = ""
## 왼팔의 모습을 장면이 잠깐 정할 때: "bare"(맨팔 + 십자가 반점) / "blood" / "clean". 비우면 GameState.arm_state()
var arm_show: String = "":
	set(v): arm_show = v; queue_redraw()
## 붕대가 감긴 정도 (0 = 다 풀림, 1 = 다 감김). 풀고 감는 장면에서만 바뀐다
var arm_wrap: float = 1.0:
	set(v): arm_wrap = v; queue_redraw()
## 오른손으로 왼팔을 움켜쥐고 있나 (5장 벽화 앞)
var arm_grip: bool = false:
	set(v): arm_grip = v; queue_redraw()
## 손이 묶인 자세: 공격·막기·패링·구르기·던지기·G를 못 한다 (사다리 오르기 climb · 사다리 눕히기 lay · 지붕에서 때릴 때 재기 timing · 요리 cook · 바위 밀기 push)
const LOCK_POSES: Array[String] = ["climb", "lay", "timing", "cook", "push"]
## 발밑 높이 (픽셀). 0 = 땅. 사다리·지붕 위면 그만큼 높다 → 망자가 닿지 못한다 (undead.json rules.cannot_climb)
var height_px: float = 0.0
var _ground_mask: int = 0        # 땅에 있을 때의 부딪힘 층 (지붕에서 내려오면 되돌림)

## 걷는 속도 (픽셀/초). data/player.json walk_speed_mps × METER. _ready에서 채운다.
var walk_speed: float = 0.0
## 지금 바라보는 방향 이름 (DIRS 중 하나)
var facing: String = "down"
var _pending_facing: String = "down"
var _pending_time: float = 0.0

@onready var attack: PlayerAttack = get_node_or_null("Attack")
@onready var targeting: PlayerTarget = get_node_or_null("Target")
@onready var block: PlayerBlock = get_node_or_null("Block")
@onready var parry: PlayerParry = get_node_or_null("Parry")
@onready var dodge: PlayerDodge = get_node_or_null("Dodge")
@onready var health: PlayerHealth = get_node_or_null("Health")
@onready var stamina: PlayerStamina = get_node_or_null("Stamina")
@onready var interact: PlayerInteract = get_node_or_null("Interact")
## 빛 칸 (C로 켜고 끔, 1-12c). _ready에서 만든다
var light: PlayerLight
## 밤눈 포션 (퀵슬롯에서 켜고 끔). _ready에서 만든다
var night_eye: PlayerNightEye
## 소모품 퀵슬롯 1~4 (성수·성유·밤눈 포션 켜기, 빵·약). _ready에서 만든다
var quick: PlayerQuickItems
## 발소리·숨소리·달리기 (1-12-1). _ready에서 만든다
var steps: PlayerSteps
## 숨기 (1-12-1, 숨을 곳 옆에서 Ctrl). _ready에서 만든다
var hiding: PlayerHide
var swap: PlayerSwap  # 손·등 무기 바꾸기 (휠·X)
var throwing: PlayerThrow  # T 던지기 (돌 꾀어내기)
## 클릭으로 이동·공격 (2026-12-26). _ready에서 만든다
var click_move: PlayerClickMove
var skills: PlayerSkills
var rush: PlayerRush
var leap: PlayerLeap
var poison: PlayerPoison  # 중독 (9장)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	walk_speed = float(GameData.player.get("walk_speed_mps", 4.0)) * NoiseBus.METER
	add_to_group("player")  # 망자가 테오를 찾을 때 쓰는 이름표
	light = PlayerLight.new()
	light.name = "Light"
	add_child(light)
	quick = PlayerQuickItems.new()
	quick.name = "QuickItems"
	add_child(quick)
	night_eye = PlayerNightEye.new()
	night_eye.name = "NightEye"
	add_child(night_eye)
	steps = PlayerSteps.new()
	steps.name = "Steps"
	add_child(steps)
	var water := PlayerWater.new()
	water.name = "Water"
	add_child(water)
	hiding = PlayerHide.new()
	hiding.name = "Hide"
	add_child(hiding)
	throwing = PlayerThrow.new()
	throwing.name = "Throw"
	add_child(throwing)
	swap = PlayerSwap.new()
	swap.name = "Swap"
	add_child(swap)
	GameState.equipment_changed.connect(queue_redraw)  # 등에 멘 것이 바뀌면 다시 그린다
	click_move = PlayerClickMove.new()
	click_move.name = "ClickMove"
	add_child(click_move)
	rush = PlayerRush.new()
	rush.name = "Rush"
	add_child(rush)
	leap = PlayerLeap.new()
	leap.name = "Leap"
	add_child(leap)
	poison = PlayerPoison.new()
	poison.name = "Poison"
	add_child(poison)
	skills = PlayerSkills.new()
	skills.name = "Skills"
	add_child(skills)
	var hb := get_node_or_null("Hurtbox") as Hurtbox
	if hb:
		hb.hit_taken.connect(_on_hit_taken)
	GameState.leveled_up.connect(func(_n: int) -> void: HitFeel.spawn_level_up(get_parent(), global_position))
	if health:
		health.respawned.connect(func():  # 쓰러졌다 다시 시작: 땅에서, 평소 자세로
			pose = ""
			get_tree().call_group("roof_house", "leave")
			set_elevated(0.0))
	# 낮이 끝나기 2분 전: 머리 위 말풍선 "해가 진다. 쉼터로 가야 해." (1-12)
	TimeManager.dusk_warning.connect(func(): SpeechBubble.say(self, "bark_dusk"))


## 소리를 낸다 (player.json noise_m.{kind}의 낮·밤 거리 × 갑옷 배율). 반경 안 망자가 그 자리로 와서 수색한다.
## kind 예: "attack_block"(때리거나 막을 때), "dig"(파기), "sprint", "dodge"
func make_noise(kind: String) -> void:
	var table: Dictionary = GameData.player.get("noise_m", {})
	var entry: Dictionary = table.get(kind, {})
	if kind == "sneak":
		entry = GameData.player.get("sneak", {}).get("noise_m", {})  # 살금 걸음: 낮 0.5m·밤 2m
	var meters := float(entry.get("night" if GameState.is_night else "day", 0.0))
	if kind in ["walk", "sneak", "sprint"]:
		var rustle := CropField.rustle_m(get_tree(), global_position, kind)  # 키 큰 밭을 헤치는 소리
		if rustle >= 0.0:
			meters = rustle
	var armor_id: String = GameState.equipment.get("armor", {}).get("id", "")
	meters *= float(table.get("armor_mult", {}).get(armor_id, 1.0))
	if meters > 0.0:
		NoiseBus.make_noise(global_position, meters)


## 테오가 맞았을 때: 구르기 무적 → 패링 → 막기 → HP(갑옷 방어·밀림·무적·쓰러짐) 순서로 거른다.
## 흔들림은 hit_feel.player_hit_ko대로 보통 등급의 절반.
func _on_hit_taken(info: Dictionary) -> void:
	if health and health.is_invulnerable():
		return  # 맞은 뒤 0.6초 무적·쓰러진 동안: 아무 일 없음
	if dodge and dodge.is_invincible():
		# 구르기 무적: 피해 0, 밀리지 않음, 타격 표시 없음 (맞지 않았으니까 — 타격 표시 법칙)
		print("테오가 구르기로 피함: 피해 0")
		return
	if parry and parry.try_parry(info):
		pass  # 패링 성공: 피해 0, 적 휘청, 반격 기회
	elif block:
		info = block.filter_hit(info)  # 막기·튕겨내기로 피해를 줄인다
	if info.get("block", "") in ["weapon", "shield", "deflect", "parry"]:
		make_noise("attack_block")  # 막은 소리 (쇳소리·나무 소리)
	elif parry and not info.get("unblockable", false):
		parry.note_unparried_hit()  # 이 직후 F·우클릭을 누르면 "너무 늦음"
	var lost := health.apply_hit(info) if health else float(info.get("damage", 0.0))
	_hit_fx(info)
	if info.get("block", "") not in ["weapon", "shield", "deflect", "parry"]:
		HurtEdge.flash(get_tree(), lost / maxf(1.0, float(GameState.energy_max)))  # 화면 가장자리 붉게
	if info.get("block", "") != "parry":  # 패링은 자기 연출(흰 불꽃·고리·PARRY!)이 따로 있다
		HitFeel.spawn_impact(get_parent(), info.get("hit_point", global_position), "normal",
			HitFeel.power_index(lost, float(GameState.energy_max), GameState.energy <= 0.0))
		HitFeel.shake_camera(get_tree(), HitFeel.grade("normal"), 0.5)
	var armor: Dictionary = GameState.equipment.get("armor", {})
	print("테오가 맞음: %s, HP -%.1f → %.1f / %.0f%s%s" % [info.get("block", "hit"), lost, GameState.energy,
		GameState.energy_max,
		(", 갑옷 내구도 %.1f" % armor.durability) if armor.has("durability") else "",
		(", 방패 내구도 %.1f" % info.shield_left) if info.has("shield_left") else ""])


## 맞거나 막은 순간의 소리와 불꽃. 패링은 PlayerParry가 따로 낸다
func _hit_fx(info: Dictionary) -> void:
	var how := str(info.get("block", ""))
	if how == "parry":
		return
	if how in ["shield", "weapon", "deflect"]:
		SfxCue.play(get_parent(), global_position, "block_shield" if how == "shield" else "block_weapon")
		var center := global_position + aim_origin
		var out: Vector2 = ((info.get("from", center) as Vector2) - center).normalized()  # 때린 쪽
		ParticleFx.burst(get_parent(), center + out * 20.0, "block_sparks", out)
	else:
		SfxCue.play(get_parent(), global_position, "teo_hurt")


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	# 1) 이동: 네 키를 하나의 방향으로 합친다. 두 키를 함께 누르면 대각선, 길이는 1로 맞춰져
	#    대각선이 더 빠르지 않다. 방향키·게임패드 스틱도 같은 액션이라 그대로 된다.
	#    WASD를 안 누르면 클릭 이동의 방향을 쓴다
	var input_dir := move_input()
	velocity = input_dir * walk_speed * (steps.speed_mult() if steps else 1.0) * CropField.speed_mult(get_tree(), global_position) * DrainPool.walk_mult(get_tree(), global_position)  # Shift 달리기 1.6배
	if (health and health.is_down()) or pose != "" or is_hidden() or (quick and quick.is_using()):
		velocity = Vector2.ZERO  # 쓰러져 있는 동안·기도하는 동안·숨어 있는 동안·먹고 마시는 동안(퀵슬롯)은 못 움직인다
	elif health and health.is_pushed() and not (rush and rush.is_rushing()):  # 대쉬 차징 중에는 맞아도 안 밀린다
		velocity = health.get_push_velocity()  # 맞아서 밀리는 중
	elif dodge and dodge.is_rolling():
		velocity = dodge.get_velocity()  # 구르는 동안은 정해진 방향·속도로만 (키로 꺾지 못함)
		queue_redraw()
	elif attack and attack.is_attacking():
		velocity = attack.get_move_velocity(velocity)  # 휘두르는 동안은 느리게, 4타는 달려감
	elif parry and parry.is_parrying():
		velocity *= attack.attack_move_mult if attack else 0.25  # 쳐내는 동안은 공격처럼 느리게
	elif block and block.is_blocking():
		velocity *= block.walk_mult  # 막는 동안은 걷기 절반
	velocity *= TimeFx.player_speed_mult()  # 패링 슬로우: 세상 0.5배일 때 테오는 0.8배로
	var move_before := velocity
	move_and_slide()  # 벽에 막히면 미끄러지듯 옆으로 비켜 간다
	if steps:
		steps.check_bump(move_before, delta)  # 정면으로 부딪히면 '쿵' (noise_m.bump)
	click_move.check_blocked(move_before)
	if health:
		var a := 1.0 if health.blink_visible() else 0.35
		var flash := HitFeel.flash_mult()  # 설정 "번쩍임": 약하면 옅게 깜빡이고, 끄면 깜빡이지 않고 조금 흐리게만
		if health.is_blinking():
			a = lerpf(0.7, a, flash)
		if modulate.a != a:
			modulate.a = a  # 맞은 뒤 무적 동안 깜빡임
	if health and health.is_down():
		return  # 쓰러져 있으면 방향도 바꾸지 않는다

	# 2) 바라보기: 커서 쪽 8방향 중 가장 가까운 것. 0.1초 동안 같은 방향이 유지될 때만 바꾼다.
	# 공격 중에는 벤 방향을 바로 바라본다 (기다리지 않음)
	var locked_dir := Vector2.ZERO
	if dodge and dodge.is_rolling():
		locked_dir = dodge.get_dodge_dir()  # 구르는 쪽을 본다
	elif attack and attack.is_attacking():
		locked_dir = attack.get_attack_dir()
	elif parry and parry.is_parrying():
		locked_dir = parry.get_parry_dir()  # 쳐내는 동안도 그 방향을 본다
	if locked_dir != Vector2.ZERO:
		var attack_facing := direction_name(locked_dir)
		if attack_facing != facing:
			facing = attack_facing
			queue_redraw()
		return
	var want := direction_name(get_aim_direction())
	if want == facing:
		_pending_facing = facing
		_pending_time = 0.0
	elif want != _pending_facing:
		_pending_facing = want
		_pending_time = 0.0
	else:
		_pending_time += delta
		if _pending_time >= turn_delay:
			facing = want
			queue_redraw()


## 걸으려는 방향: WASD(방향키·스틱)가 늘 먼저, 없으면 클릭 이동 (PlayerClickMove)
func move_input() -> Vector2:
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return keys if keys != Vector2.ZERO or click_move == null else click_move.get_input()


## 높이를 바꾼다 (Ladder·RoofHouse가 부름). 높은 곳에서는 땅의 벽에 부딪히지 않고, 집보다 앞에 그려진다
func set_elevated(px: float) -> void:
	if px > 0.0 and height_px <= 0.0:
		_ground_mask = collision_mask
		collision_mask = 0
		z_index = 2
	elif px <= 0.0 and height_px > 0.0:
		collision_mask = _ground_mask
		z_index = 0
	height_px = px


func is_elevated() -> bool:
	return height_px > 0.0


func is_locked_pose() -> bool:
	return pose in LOCK_POSES


## 숨을 곳 뒤에 숨어 있는가 (1-12-1)
## 마우스가 화면 버튼(퀵슬롯 칸 등) 위에 있나: 그 클릭은 공격이 아니다
func mouse_on_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null


func is_hidden() -> bool:
	return hiding != null and hiding.is_hidden()


## 몸이 낮은가 (앉음·숨을 곳 뒤에 앉음·살금 걷기): 낮은 물건(6번 층)에도 가려진다
func is_low() -> bool:
	return (hiding != null and hiding.is_crouching()) \
		or (steps != null and steps.is_crouched and bool(GameData.player.get("sneak", {}).get("body_low", true)))


## 앉아 있거나(살금 걷기 포함) 일어서는 중: 공격·막기·패링·구르기 못 함 (누르면 일어선 뒤 한다)
## 무기를 바꿔 드는 0.4초 동안도 못 한다
func combat_locked_by_sneak() -> bool:
	return is_locked_pose() or (swap != null and swap.is_swapping()) or (steps != null and steps.blocks_combat())


## 바라보는 방향(길이 1). **방향은 여기 한 곳에서만 정한다** (CLAUDE.md 5절 "플랫폼").
## PC = 마우스 커서 쪽. 나중에 폰에서는 이 함수만 "이동 방향 + 가까운 적"으로 바꾼다.
func get_aim_direction() -> Vector2:
	if aim_override != Vector2.ZERO:
		return aim_override.normalized()
	var to_mouse := get_global_mouse_position() - (global_position + aim_origin)
	if to_mouse.length() < 1.0:
		return Vector2.DOWN
	return to_mouse.normalized()


## 방향 벡터 → 8방향 이름. 45도씩 나눈 칸 중 가까운 것.
static func direction_name(dir: Vector2) -> String:
	var index := wrapi(roundi(dir.angle() / (PI / 4.0)), 0, 8)
	return DIRS[index]


## 서쪽 계열이면 그림을 좌우 반전한다 (오른쪽 그림을 뒤집어 쓴다).
static func is_mirrored(dir_name: String) -> bool:
	return dir_name in ["left", "up_left", "down_left"]


# ---------------------------------------------------------------- 임시 그림 (색 네모)

func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	var color := body_color
	if not Engine.is_editor_hint() and pose == "pray":
		# 기도 (임시 그림): 무릎 꿇어 키가 낮아진 몸 + 숙인 머리
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
		draw_circle(Vector2.ZERO, w * 0.45, Color(0, 0, 0, 130.0 / 255.0))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(-w / 2, -h * 0.45, w, h * 0.45), body_color)
		draw_circle(Vector2(0, -h * 0.52), w * 0.42, Color(0.93, 0.8, 0.66))
		_draw_left_arm(Vector2(w * 0.42, -h * 0.24))
		return
	if not Engine.is_editor_hint() and pose == "open":
		# 버려진 짐 열기 (임시 그림): 몸을 숙이고 손을 앞으로 뻗어 뒤적인다
		var t2 := fmod(Time.get_ticks_msec() / 500.0, 1.0)
		var reach := absf(sin(t2 * PI))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
		draw_circle(Vector2.ZERO, w * 0.45, Color(0, 0, 0, 130.0 / 255.0))
		draw_set_transform(Vector2.ZERO)
		var oh := h * 0.75
		draw_rect(Rect2(-w / 2, -oh, w, oh), body_color)
		draw_circle(Vector2(0, -oh - w * 0.3), w * 0.42, Color(0.93, 0.8, 0.66))
		draw_circle(Vector2(w * 0.2, -oh * 0.35 - 4.0 * reach), w * 0.18, Color(0.93, 0.8, 0.66))  # 뻗은 손
		_draw_left_arm(Vector2(w * 0.45, -oh * 0.45))
		queue_redraw()
		return
	if not Engine.is_editor_hint() and pose == "dig":
		# 땅 파기 (임시 그림, 묻힌 보따리 파내기용으로 남김): 몸을 숙였다 폈다 + 삽 (0.75초에 한 번)
		var t := fmod(Time.get_ticks_msec() / 750.0, 1.0)
		var bend := absf(sin(t * PI))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
		draw_circle(Vector2.ZERO, w * 0.45, Color(0, 0, 0, 130.0 / 255.0))
		draw_set_transform(Vector2.ZERO)
		var dh := h * (1.0 - 0.2 * bend)
		draw_rect(Rect2(-w / 2, -dh, w, dh), body_color)
		draw_circle(Vector2(w * 0.1 * bend, -dh - w * 0.3), w * 0.42, Color(0.93, 0.8, 0.66))  # 숙인 머리
		var tip := Vector2(w * 0.9, -4.0 - 10.0 * (1.0 - bend))
		draw_line(Vector2(w * 0.3, -dh * 0.6), tip, Color(0.45, 0.32, 0.2), 3.0)
		draw_rect(Rect2(tip - Vector2(4, 2), Vector2(8, 7)), Color(0.6, 0.6, 0.62))
		_draw_left_arm(Vector2(w * 0.45, -dh * 0.45))
		queue_redraw()
		return
	if not Engine.is_editor_hint() and pose in ["climb", "lay"]:
		# 사다리 오르기·눕히기 (임시 그림): 등을 보이고 두 손을 위로
		draw_rect(Rect2(-w / 2, -h * 0.66, w, h * 0.66), body_color)
		draw_circle(Vector2(0, -h * 0.78), w * 0.45, Color(0.3, 0.2, 0.14))  # 뒷머리
		var sway := 4.0 * signf(sin(height_px * 0.25)) if pose == "climb" else 0.0
		draw_circle(Vector2(-w * 0.35, -h * 0.85 - sway), w * 0.15, Color(0.93, 0.8, 0.66))
		draw_circle(Vector2(w * 0.35, -h * 0.85 + sway), w * 0.15, Color(0.93, 0.8, 0.66))
		_draw_left_arm(Vector2(-w * 0.42, -h * 0.7 - sway))
		queue_redraw()
		return
	if not Engine.is_editor_hint() and health and health.is_down():
		# 쓰러짐 (임시 그림): 옆으로 누운 회색 네모
		draw_rect(Rect2(-h * 0.5, -w * 0.6, h, w * 0.6), body_color.darkened(0.5))
		draw_circle(Vector2(h * 0.5 + w * 0.2, -w * 0.3), w * 0.35, Color(0.6, 0.5, 0.42))
		_draw_left_arm(Vector2(-2, -w * 0.3))
		return
	if not Engine.is_editor_hint() and hiding and hiding.is_inside():
		return  # 속에 숨었다: 몸이 보이지 않는다
	if not Engine.is_editor_hint() and steps and steps.is_sneaking:
		h *= sneak_height  # 살금 걷기 (임시 그림): 몸을 낮춤
	elif not Engine.is_editor_hint() and (is_hidden() or (steps and steps.is_crouched)):
		h *= hiding.crouch_height  # 앉기·숨기 (임시 그림): 웅크려 키가 반쯤
	if not Engine.is_editor_hint() and dodge and dodge.is_rolling() and not rush.is_rushing() and not leap.is_on():
		# 구르는 동안 납작하게 (임시 표시). 무적 동안은 반투명
		w *= dodge.squash.x
		h *= dodge.squash.y
		if dodge.is_invincible():
			color.a = 0.55
	# 발밑 그림자: 폭 = 몸 폭 × 0.9, 높이 = 폭 / 3 (handoff.md "그림자")
	var sw := w * 0.9
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
	draw_circle(Vector2.ZERO, sw / 2.0, Color(0, 0, 0, 130.0 / 255.0))
	draw_set_transform(Vector2.ZERO)
	# 등에 멘 것 (임시 그림): 무기 = 비스듬한 막대, 방패 = 둥근 판. 바꾸는 동안은 손을 등으로
	var on_back := "" if Engine.is_editor_hint() else str(GameState.equipment["back_weapon"].get("id", ""))
	var back_seen := facing.begins_with("up")  # 뒤돌아 있으면 등이 보이니 몸보다 나중에 그린다
	if not back_seen:
		_draw_back_gear(on_back, w, h)
	var arm := arm_pos() * Vector2(w / body_size.x, h / body_size.y)
	var arm_behind := _facing_vec().x > 0.3  # 오른쪽을 보면 왼팔은 몸 뒤
	if arm_behind:
		_draw_left_arm(arm)
	# 몸 + 머리 (3등신 느낌)
	draw_rect(Rect2(-w / 2, -h * 0.66, w, h * 0.66), color)
	draw_circle(Vector2(0, -h * 0.78), w * 0.45, Color(0.93, 0.8, 0.66))
	if back_seen:
		_draw_back_gear(on_back, w, h)
	if not arm_behind:
		_draw_left_arm(arm)
	if swap and swap.is_swapping():
		draw_circle(Vector2(w * 0.5, -h * 0.68), w * 0.16, Color(0.93, 0.8, 0.66))
	# 바라보는 방향 화살표 (몸 가운데에서)
	var center := Vector2(0, -h * 0.4)
	var d := Vector2.RIGHT.rotated(DIRS.find(facing) * PI / 4.0)
	var tip := center + d * 30.0
	draw_line(center, tip, Color.YELLOW, 3.0)
	draw_colored_polygon(PackedVector2Array([tip + d * 8, tip + d.orthogonal() * 6, tip - d.orthogonal() * 6]), Color.YELLOW)


func _facing_vec() -> Vector2:
	return Vector2.RIGHT.rotated(DIRS.find(facing) * PI / 4.0)


## 왼팔(반점 자리)의 위치 (발밑 기준). 보는 방향의 왼쪽: 앞을 보면 화면 오른쪽, 뒤돌면 화면 왼쪽, 왼쪽을 보면 몸 앞
func arm_pos() -> Vector2:
	var d := _facing_vec()
	return Vector2(d.y * body_size.x * 0.5 + d.x * body_size.x * 0.22, -body_size.y * 0.42)


## 왼팔 (임시 그림): 1장에서 물린 뒤 ~ 4장 밤 = 피 묻은 붕대, 4장 아침부터 = 깨끗한 붕대.
## 그림이 생기면 이 붕대를 왼팔 기준점에 붙인다 (서쪽은 좌우 반전 그림이라 팔이 바뀌지 않게 주의)
func _draw_left_arm(at: Vector2) -> void:
	if Engine.is_editor_hint():
		return
	var kind := arm_show if arm_show != "" else GameState.arm_state()
	if kind == "":
		return
	var size := Vector2(10, 20)
	var top := at - size / 2.0
	draw_rect(Rect2(top, size).grow(1), Color(0.2, 0.13, 0.1))
	draw_rect(Rect2(top, size), Color(0.93, 0.8, 0.66))
	if kind == "bare" or arm_wrap < 1.0:
		MuralWall.draw_pattern(self, at + Vector2(0, -2), 7.0, MuralWall.PATTERN)
	if kind != "bare" and arm_wrap > 0.0:
		var long := size.y * arm_wrap
		draw_rect(Rect2(top, Vector2(size.x, long)), Color(0.93, 0.91, 0.85) if kind == "clean" else Color(0.8, 0.74, 0.65))
		if kind == "blood":
			draw_rect(Rect2(top + Vector2(2, 0), Vector2(7, minf(long, 12))), Color(0.6, 0.12, 0.1))
			draw_rect(Rect2(top + Vector2(4, 0), Vector2(3, minf(long, 17))), Color(0.48, 0.08, 0.08))
		for y in range(4, int(long), 5):
			draw_line(top + Vector2(0, y), top + Vector2(size.x, y - 2), Color(0.45, 0.38, 0.32), 1.0)
		if arm_wrap < 1.0:  # 풀려 늘어진 끝
			draw_line(top + Vector2(size.x, long), top + Vector2(size.x + 5, long + 18), Color(0.85, 0.8, 0.72), 3.0)
	if arm_grip:
		draw_circle(at + Vector2(0, 2), 5.5, Color(0.2, 0.13, 0.1))
		draw_circle(at + Vector2(0, 2), 4.5, Color(0.93, 0.8, 0.66))


func _draw_back_gear(id: String, w: float, h: float) -> void:
	if id == "":
		return
	if GameData.shields.has(id):
		draw_circle(Vector2(0, -h * 0.42), w * 0.62, Color(0.15, 0.1, 0.06))
		draw_circle(Vector2(0, -h * 0.42), w * 0.56, Color(0.55, 0.38, 0.22))
		return
	var from := Vector2(-w * 0.7, -h * 0.15)
	var to := Vector2(w * 0.7, -h * 0.85)
	var wooden := id.begins_with("club")  # 몽둥이는 나무색, 나머지는 쇠색
	draw_line(from, to, Color(0.12, 0.1, 0.08), 7.0)
	draw_line(from, to, Color(0.5, 0.35, 0.2) if wooden else Color(0.68, 0.7, 0.74), 4.0)
