class_name QuestBook
extends RefCounted
## 퀘스트 장부 (docs/script_review.md "공통 규칙 — 퀘스트 목록"). 어떤 퀘스트를 하고 있고 어떤 목표를 지나왔는지 적어 둔다.
## 이야기 퀘스트는 QuestTracker가, 부 퀘스트는 아래 start·add·finish_sub가 여기에 적는다. 글은 data/quests.json의 log·sub_quests.
## 장부는 GameState.quest_log[id] = {"goals": [목표…], "done": 끝남, "closed": 못 끝내고 닫힘, "n": 센 수}
##   목표 하나 = {"key": 번역 키} 또는 {"i": quests.json 목표 번호}


static func entry(id: String) -> Dictionary:
	if not GameState.quest_log.has(id):
		GameState.quest_log[id] = {"goals": [], "done": false}
	return GameState.quest_log[id]


static func known(id: String) -> bool:
	return GameState.quest_log.has(id)


static func is_done(id: String) -> bool:
	return GameState.quest_log.get(id, {}).get("done", false)


static func is_active(id: String) -> bool:
	var e: Dictionary = GameState.quest_log.get(id, {})
	return not e.is_empty() and not e.get("done", false) and not e.get("closed", false)


static func is_sub(id: String) -> bool:
	return GameData.get_quest(id).get("kind", "") == "sub"


## 목록에 보일 글이 있는 곳 (짧은 제목·맡긴 사람·줄거리)
static func info(id: String) -> Dictionary:
	return GameData.get_quest(id) if is_sub(id) else GameData.quests_all.get("log", {}).get(id, {})


static func title(id: String) -> String:
	var i := info(id)
	return GameData.localized(i, "short") if not i.is_empty() else GameData.localized(GameData.get_quest(id), "title")


static func text(id: String, field: String) -> String:
	return TextUtil.fill(GameData.localized(info(id), field))


static func chapter(id: String) -> int:
	return int(GameData.get_quest(id).get("chapter", 0))


# ---------------------------------------------------------------- 목표

## 목표 하나를 글로
static func goal_text(id: String, goal: Dictionary) -> String:
	if goal.has("key"):
		return (Engine.get_main_loop() as SceneTree).root.tr(str(goal["key"])).replace("{n}", str(goal.get("n", 0)))
	var i := int(goal.get("i", 0))
	if is_sub(id):
		var list: Array = GameData.get_quest(id).get("goals", [])
		if i >= list.size():
			return ""
		var en := TranslationServer.get_locale().begins_with("en")
		return str(list[i]["en" if en else "ko"]).replace("{n}", str(count(id)))
	var goals := QuestTracker.goals_for(GameData.get_quest(id), GameState.quests.get(id, {}).get("plan", {}))
	return goals[i] if i < goals.size() else ""


## 지금 목표의 글
static func now_text(id: String) -> String:
	var goals: Array = GameState.quest_log.get(id, {}).get("goals", [])
	return goal_text(id, goals[-1]) if not goals.is_empty() else ""


## 지금 목표를 적는다. 예전에 지나온 목표로 돌아갔으면(도망쳤다 다시) 그 뒤에 적은 것을 지운다. 새 목표면 true
static func note_goal(id: String, goal: Dictionary) -> bool:
	var goals: Array = entry(id)["goals"]
	for i in goals.size():
		if goals[i].get("key", "") == goal.get("key", "") and goals[i].get("i", -1) == goal.get("i", -1):
			goals[i] = goal
			var changed := i < goals.size() - 1
			goals.resize(i + 1)
			return changed
	goals.append(goal)
	return true


# ---------------------------------------------------------------- 끝내기

## 끝났다고 적는다 (이야기 퀘스트는 결과창이 부른다)
static func finish(id: String) -> void:
	var e := entry(id)
	if e["done"]:
		return
	e["done"] = true
	if GameState.followed_quest == id:
		GameState.followed_quest = ""
	_tell("QUEST_FINISHED", title(id))


## 부가 끝났다: 그 부의 못 끝낸 부 퀘스트를 닫는다
static func close_part(part: int) -> void:
	var span: Array = GameData.progression.get("parts", {}).get(str(part), [0, -1])
	for id: String in GameState.quest_log:
		if is_sub(id) and is_active(id) and chapter(id) >= int(span[0]) and chapter(id) <= int(span[1]):
			entry(id)["closed"] = true
	_refresh()


# ---------------------------------------------------------------- 부 퀘스트

static func start(id: String) -> void:
	if known(id):
		return
	note_goal(id, {"i": 0})
	_tell("QUEST_NEW", title(id))
	UiSfx.play("quest_new")
	_check_count(id)


## 센 수: 물건을 모으는 퀘스트는 가방에 든 수, 나머지는 장부에 적은 수
static func count(id: String) -> int:
	var q := GameData.get_quest(id)
	var n := GameState.bag_count(str(q["item"])) if q.has("item") else int(GameState.quest_log.get(id, {}).get("n", 0))
	return mini(n, int(q.get("count", n)))


## 하나 했다 (붕대 하나, 덫 하나, 쥐 하나)
static func add(id: String) -> void:
	if not is_active(id):
		return
	entry(id)["n"] = int(entry(id).get("n", 0)) + 1
	UiSfx.play("quest_goal")
	_check_count(id)


static func goal_index(id: String) -> int:
	var goals: Array = GameState.quest_log.get(id, {}).get("goals", [])
	return int(goals[-1].get("i", 0)) if not goals.is_empty() else -1


## 다음 목표로 (마지막 목표였으면 그대로)
static func next_goal(id: String) -> void:
	var i := goal_index(id) + 1
	if is_active(id) and i < (GameData.get_quest(id).get("goals", []) as Array).size():
		note_goal(id, {"i": i})
		_tell("QUEST_CHANGED", now_text(id))
		UiSfx.play("quest_goal")


## 모으던 수가 다 찼는지 본다 (물건을 주웠을 때도 부른다)
static func _check_count(id: String) -> void:
	var q := GameData.get_quest(id)
	if not is_active(id) or not q.has("count") or goal_index(id) != 0:
		_refresh()
		return
	if count(id) < int(q["count"]):
		_refresh()
	elif q.get("finish_at_count", false):
		finish_sub(id)
	else:
		next_goal(id)


## 가방에 무언가 들어왔다: 물건을 모으는 부 퀘스트를 다시 센다
static func recount() -> void:
	for id: String in GameState.quest_log:
		if is_sub(id) and GameData.get_quest(id).has("item"):
			_check_count(id)


## 맡긴 사람에게 알릴 차례인가 (마지막 목표)
static func is_ready(id: String) -> bool:
	return is_active(id) and goal_index(id) == (GameData.get_quest(id).get("goals", []) as Array).size() - 1


## 부 퀘스트를 끝내고 보상을 준다
static func finish_sub(id: String) -> void:
	if not is_active(id):
		return
	var q := GameData.get_quest(id)
	var tree := Engine.get_main_loop() as SceneTree
	if q.get("take_item", false):
		GameState.bag_take(str(q["item"]), int(q["count"]))
	var reward: Dictionary = q.get("reward", {})
	var ups := GameState.add_xp(int(reward.get("xp", 0)))
	var silver := int(reward.get("silver", 0))
	entry(id).merge({"xp": int(reward.get("xp", 0)), "silver": silver}, true)
	Toast.say(tree, tree.root.tr("QUEST_XP").replace("{n}", str(int(reward.get("xp", 0)))))
	if silver > 0:
		GameState.add_money(silver * int(GameData.currency.get("copper_per_silver", 10)))
		Toast.coins(tree, true, silver)
	for item: String in reward.get("items", {}):
		GameState.bag_add(item, int(reward["items"][item]))
		Toast.say(tree, "%s +%d" % [GameData.item_name(item), int(reward["items"][item])])
	if ups > 0:
		Toast.say(tree, tree.root.tr("TOAST_LEVEL_UP").replace("{n}", str(GameState.level)))
	if q.has("readable"):
		GameState.add_readable(str(q["readable"]))
	finish(id)
	UiSfx.play("quest_complete")


## 보상을 글로 (부 퀘스트)
static func reward_text(id: String) -> String:
	var q := GameData.get_quest(id)
	var reward: Dictionary = q.get("reward", {})
	var root := (Engine.get_main_loop() as SceneTree).root
	var out := PackedStringArray([root.tr("QUEST_XP").replace("{n}", str(int(reward.get("xp", 0))))])
	if int(reward.get("silver", 0)) > 0:
		out.append(root.tr("QUEST_SILVER").replace("{n}", str(int(reward["silver"]))))
	if q.has("reward_ko"):
		out.append(GameData.localized(q, "reward"))
	else:
		for item: String in reward.get("items", {}):
			out.append("%s %d" % [GameData.item_name(item), int(reward["items"][item])])
	return ", ".join(out)


# ---------------------------------------------------------------- 화면

static func _tracker() -> QuestTracker:
	return QuestTracker.find(Engine.get_main_loop() as SceneTree)


static func _tell(key: String, what: String) -> void:
	if _tracker():
		_tracker().announce(key, what)
		_tracker().refresh_line()


static func _refresh() -> void:
	if _tracker():
		_tracker().refresh_line()
