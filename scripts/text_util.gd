class_name TextUtil
## TextUtil — 대사 글자 다듬기. Autoload가 아니라 어디서든 TextUtil.fill(...)로 부르는 도구 모음.
##
## 주인공 이름은 플레이어가 정하므로 대사에 직접 쓰지 않는다 (CLAUDE.md 2절 13).
##   "{name:이/가} 각목을 들었다."  →  이름이 "테오"면 "테오가 각목을 들었다."
##                                     이름이 "브람"이면 "브람이 각목을 들었다."
## 쓸 수 있는 표시: {name}  {name:이/가}  {name:은/는}  {name:을/를}  {name:과/와}  {name:아/야}
## 앞쪽이 받침 있을 때, 뒤쪽이 받침 없을 때다.


## 글 속의 {name}, {name:이/가} … 를 이름과 알맞은 조사로 바꾼다.
## who를 비우면 주인공 이름(GameState.player_name)을 쓴다.
static func fill(text: String, who: String = "") -> String:
	if who.is_empty():
		who = _player_name()
	var regex := RegEx.new()
	regex.compile("\\{name(?::([^/}]+)/([^}]+))?\\}")
	var result := ""
	var last := 0
	for m: RegExMatch in regex.search_all(text):
		result += text.substr(last, m.get_start() - last)
		if m.get_string(1).is_empty():
			result += who
		else:
			result += who + josa(who, m.get_string(1), m.get_string(2))
		last = m.get_end()
	return result + text.substr(last)


## 낱말 끝 글자에 받침이 있으면 with_batchim, 없으면 without_batchim.
## 예: josa("테오", "은", "는") → "는",  josa("브람", "은", "는") → "은"
## 끝 글자가 한글이 아니면(영어 이름 등) 둘 다 보여 준다: "이(가)"
static func josa(word: String, with_batchim: String, without_batchim: String) -> String:
	if word.is_empty():
		return without_batchim
	var has: int = _has_batchim(word.unicode_at(word.length() - 1))
	if has == 1:
		return with_batchim
	if has == 0:
		return without_batchim
	return "%s(%s)" % [with_batchim, without_batchim]


## GameState Autoload에서 주인공 이름을 꺼낸다. (도구 모음은 Autoload보다 먼저 읽힐 수 있어서
## 이름으로 바로 부르지 않고 장면 트리에서 찾는다.)
static func _player_name() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var state: Node = tree.root.get_node_or_null("GameState") if tree else null
	return str(state.get("player_name")) if state else "테오"


## 1 = 받침 있음, 0 = 없음, -1 = 한글이 아니라 모름.
## 한글 글자는 가(0xAC00)부터 28개씩 받침 순서대로 놓여 있어서, 나머지가 0이면 받침이 없다.
static func _has_batchim(code: int) -> int:
	if code < 0xAC00 or code > 0xD7A3:
		return -1
	return 1 if (code - 0xAC00) % 28 != 0 else 0
