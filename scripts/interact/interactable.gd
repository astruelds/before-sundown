class_name Interactable
extends Node2D
## G(interact)로 무언가 할 수 있는 것 (십자가 기도, 모닥불, 나중에 무덤·상자·사람 …).
## 테오가 가까이 가면 머리 위에 "[G] 기도" 같은 행동 안내가 뜨고(PlayerInteract가 그림), G를 누르면 interact()가 불린다.
## 규칙: data/player.json prompts.world (종류마다 글자·닿는 거리), CLAUDE.md 10절 "행동 안내".
## 이 노드의 위치 = 테오와 거리를 재는 곳 (대상의 발밑).

const GROUP := "interactable"

signal interacted(player: Player)

## player.json prompts.world의 종류 이름 (cross, campfire, grave …). 닿는 거리를 여기서 읽는다
@export var kind: String = "cross"
## 안내에 쓰는 글자의 번역 키 (data/translations/ui.csv)
@export var label_key: String = "PROMPT_PRAY"
## 누르는 키의 Input Map 이름 (보통 interact = G, 숨을 곳은 crouch = Ctrl). 안내의 키 글자도 여기서 읽는다
@export var action: String = "interact"
## 안내가 뜨는 자리 (이 노드 위치에서 얼마나 위)
@export var prompt_offset: Vector2 = Vector2(0, -80)
## 지금 할 수 없으면 false (예: 이미 쓰는 중)
var enabled: bool = true


func _ready() -> void:
	add_to_group(GROUP)


## 지금 G를 받나 (안내도 이때만 뜬다)
func can_use() -> bool:
	return enabled


func get_range_px() -> float:
	var w: Dictionary = GameData.player.get("prompts", {}).get("world", {}).get(kind, {})
	return float(w.get("range_m", 1.5)) * NoiseBus.METER


func get_label() -> String:
	return tr(label_key)


## G를 눌렀을 때. 물려받은 스크립트가 _on_interact를 채운다.
func interact(player: Player) -> void:
	interacted.emit(player)
	_on_interact(player)


func _on_interact(_player: Player) -> void:
	pass
