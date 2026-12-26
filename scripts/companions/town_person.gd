@tool
class_name TownPerson
extends Interactable
## 서 있는 사람 (마을 사람·동료·종지기, 임시 색 네모). dialogue_id가 있으면 G로 말을 건다.
## 미션이 할 일을 정할 때는 interacted 시그널을 듣고 dialogue_id는 비워 둔다. 그림이 생기면 _draw만 바꾼다.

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


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TALK"
	prompt_offset = Vector2(0, -84)


func _ready() -> void:
	super._ready()
	enabled = can_talk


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
	if armed:
		draw_line(Vector2(16, 0), Vector2(16, -tall - 12), Color(0.5, 0.36, 0.22), 3.0)
		for x: float in [11.0, 16.0, 21.0]:
			draw_line(Vector2(x, -tall - 12), Vector2(x, -tall - 24), Color(0.6, 0.6, 0.64), 2.0)
