@tool
class_name TownPerson
extends Interactable
## 서 있는 사람 (마을 사람·동료·종지기, 임시 색 네모). 미션이 할 일은 interacted 시그널을 듣거나 dialogue_id를 준다. 그림이 생기면 _draw만 바꾼다.
## 머리 위 표시 (2026-12-29, player.json npc_marks): 노란 ! = 이야기 퀘스트, 회색 ! = 부 퀘스트, ? = 정보. 화면에 보이면 바로 뜬다.
##   이야기 담당은 맵이 mark = "story" / "info"로 알려 주고, 끝나면 ""로 되돌린다.
## 표시가 있는 사람만 G로 말을 건다 (가게 주인처럼 serves를 켠 사람은 표시 없이도).
## 표시 없는 사람은 테오가 3m 안에 오면 먼저 말풍선으로 한마디 한다. 대사는 dialogue.json의 bark_ch<장>_<mutter_id>.

## 가죽 토시 색
const SLEEVE := Color(0.33, 0.19, 0.1)

@export var body_color: Color = Color(0.45, 0.5, 0.4):
	set(v): body_color = v; queue_redraw()
## 키 (픽셀, 테오 = 60)
@export var tall: float = 60.0:
	set(v): tall = v; queue_redraw()
@export var dialogue_id: String = ""
## G로 말을 걸 수 있나
@export var can_talk: bool = true
## 손에 쇠스랑·몽둥이를 들었나
@export var armed: bool = false:
	set(v): armed = v; queue_redraw()

## 두 팔에 가죽 토시를 꼈나. 브람(노드 이름 "Bram")은 늘 낀다: 팔의 무늬를 가리고 있다 (20장에서 걷는다)
@export var sleeves: bool = false:
	set(v): sleeves = v; queue_redraw()
## 지금 맡은 일: "" = 없음, "story" = 이야기 퀘스트, "info" = 정보
var mark: String = ""
## 표시가 없을 때 하는 한마디의 이름: "lina"면 9장에는 dialogue.json의 bark_ch9_lina, 10장에는 bark_ch10_lina (없으면 앞 장 것).
## 줄이 여럿이면 차례로 한 줄씩. dialogue.json에 있는 이름을 그대로 적으면 그 대사를 쓴다
@export var mutter_id: String = ""
## 표시가 없어도 G로 말을 걸 수 있나 (가게 주인, 나룻배 선장)
var serves: bool = false

const MARK_GOLD := Color(0.98, 0.84, 0.35)
const MARK_GRAY := Color(0.72, 0.73, 0.77)

static var _last_talker: TownPerson    # 바로 앞에 한마디 한 사람 (옆 사람과 말풍선이 겹치지 않게)
static var _last_ms: int = 0

var _mark_over: OverHead
var _mark_now: String = ""            # 지금 그려진 표시
var _mutter_line: int = 0             # 다음에 할 줄
var _mutter_ms: int = 0               # 이 시각까지는 다시 말하지 않는다
var _was_near: bool = false

## 자기 팔을 움켜쥐고 있나 (5장 벽화 앞의 브람)
var grip_arm: bool = false:
	set(v): grip_arm = v; queue_redraw()


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TALK"
	prompt_offset = Vector2(0, -84)


func _ready() -> void:
	super._ready()
	enabled = can_talk
	if name == "Bram":
		sleeves = true


## 0.1초쯤마다: 표시를 바꿀 때가 됐나, 한마디 할 때가 됐나
func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or Engine.get_process_frames() % 6 != 0:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var rule: Dictionary = GameData.player.get("npc_marks", {})
	var calm := not p.is_locked_pose() and is_visible_in_tree()  # 이야기 장면 중에는 쉰다
	# [G] 안내가 떠 있는 동안에는 같은 자리라 표시를 감춘다
	var want := mark_kind() if calm and enabled and p.interact.current != self else ""
	if want != _mark_now:
		_mark_now = want
		if _mark_over == null:
			_mark_over = OverHead.attach_text(self, _draw_mark)
		_mark_over.queue_redraw()
	var near := calm and not can_use() \
		and p.global_position.distance_to(global_position) <= float(rule.get("mutter_m", 3.0)) * NoiseBus.METER
	if near and not _was_near:
		_was_near = _mutter(rule)
	elif not near:
		_was_near = false


## 지금 보일 표시: "story" / "sub" / "info" / "" (표시 없음)
func mark_kind() -> String:
	return mark


## 표시가 있는 사람만 G로 말을 건다 (가게 주인은 늘)
func can_use() -> bool:
	return enabled and (serves or mark_kind() != "")


## 지금 할 한마디의 dialogue.json 이름. 지금 장의 것이 없으면 가장 가까운 앞 장의 것 ("" = 할 말 없음)
func mutter_key() -> String:
	if mutter_id == "" or GameData.dialogue.has(mutter_id):
		return mutter_id
	for ch in range(GameState.chapter, 0, -1):
		var id := "bark_ch%d_%s" % [ch, mutter_id]
		if GameData.dialogue.has(id):
			return id
	return ""


## 한마디. 조금 전에 했거나 바로 옆 사람이 말하는 중이면 false (그 말이 끝난 뒤 다시 해 본다)
func _mutter(rule: Dictionary) -> bool:
	var id := mutter_key()
	var now := Time.get_ticks_msec()
	if id == "" or now < _mutter_ms:
		return false
	if is_instance_valid(_last_talker) and _last_talker != self and now < _last_ms + int(float(rule.get("mutter_gap_s", 4.0)) * 1000.0) \
			and _last_talker.global_position.distance_to(global_position) < float(rule.get("mutter_gap_m", 5.0)) * NoiseBus.METER:
		return false
	SpeechBubble.say(self, id, _mutter_line)
	_mutter_line += 1
	_mutter_ms = now + int(float(rule.get("mutter_again_s", 20.0)) * 1000.0)
	_last_talker = self
	_last_ms = now
	return true


func _draw_mark(c: CanvasItem) -> void:
	var top := Vector2(0, -tall - 14)
	match _mark_now:
		"story": _draw_letter(c, "!", top, 36, MARK_GOLD)
		"info": _draw_letter(c, "?", top, 32, MARK_GOLD)
		"sub": _draw_letter(c, "!", top, 28, MARK_GRAY)


func _draw_letter(c: CanvasItem, text: String, at: Vector2, px: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2.0
	c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(0.08, 0.08, 0.12))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _on_interact(_player: Player) -> void:
	if dialogue_id != "":
		DialogBox.play(get_tree(), dialogue_id)


func _draw() -> void:
	var line := Color(0.15, 0.1, 0.08)
	var h := tall * 0.66
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / 3.0))
	draw_circle(Vector2.ZERO, 13, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-12, -h, 24, h), body_color)
	draw_rect(Rect2(-12, -h, 24, h), line, false, 1.0)
	draw_circle(Vector2(0, -h - 9), 11, Color(0.9, 0.76, 0.62))
	if sleeves:
		draw_sleeves(self, h, grip_arm)
	if armed:
		draw_line(Vector2(16, 0), Vector2(16, -tall - 12), Color(0.5, 0.36, 0.22), 3.0)
		for x: float in [11.0, 16.0, 21.0]:
			draw_line(Vector2(x, -tall - 12), Vector2(x, -tall - 24), Color(0.6, 0.6, 0.64), 2.0)


## 두 팔과 가죽 토시 (임시 그림): 소매 → 팔꿈치 아래 토시 → 손. grip = 오른손으로 왼팔 토시를 움켜쥔다
static func draw_sleeves(c: CanvasItem, h: float, grip: bool = false) -> void:
	var skin := Color(0.9, 0.76, 0.62)
	for side: float in [-1.0, 1.0]:
		var elbow := Vector2(side * 15.0, -h * 0.62)
		var wrist := Vector2(side * 15.0, -h * 0.26)
		if grip and side > 0.0:
			wrist = Vector2(-9.0, -h * 0.45)
		c.draw_line(elbow, wrist, Color(0.15, 0.1, 0.08), 8.0)
		c.draw_line(elbow, wrist, SLEEVE, 6.0)
		for k: float in [0.25, 0.6]:  # 조임 끈
			var at := elbow.lerp(wrist, k)
			var across := (wrist - elbow).normalized().orthogonal() * 3.0
			c.draw_line(at - across, at + across, SLEEVE.lightened(0.35), 1.0)
		c.draw_circle(wrist + (wrist - elbow).normalized() * 3.0, 3.5, skin)
