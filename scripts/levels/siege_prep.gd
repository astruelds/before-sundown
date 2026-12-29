class_name SiegePrep
extends StoryScene
## 6장 해 지기 전 준비 (quests.json siege_buddlemok.prep): G를 누른 채 상자·통·수레·마차를 밀어 울타리 틈을 막는다.
## 해가 지거나, 자경단장에게 준비가 끝났다고 하면 밤이 온다.

var level: Buddlemok


func _ready() -> void:
	player = level.player
	world = level.world
	player.health.respawn_point = level.gate.inside_spot()
	if GameState.is_night:
		TimeManager.start_phase(false)
	var limit := float(Buddlemok.rules().get("prep", {}).get("seconds", 240))
	if TimeManager.remaining_s() > limit:
		TimeManager.set_remaining(limit)
	QuestTracker.find(get_tree()).track(Buddlemok.QUEST, "GOAL_SIEGE_PREP")
	SpeechBubble.say(player, "bark_siege_prep")
	level.captain.label_key = "PROMPT_READY"
	level.captain.enabled = true
	level.captain.mark = "story"
	level.captain.interacted.connect(_ask)
	TimeManager.phase_changed.connect(_on_phase)


func _ask(_p: Player) -> void:
	var lines: Array[String] = [tr("SIEGE_READY_ASK")]
	var open := 0
	for i in level.gap_count():
		if SiegeNight.props_in(get_tree(), level.gap_at(i)).is_empty():
			open += 1
	if open > 0:
		lines.append(tr("SIEGE_OPEN_GAPS").replace("{n}", str(open)))
	ConfirmWindow.ask(get_tree(), lines, tr("SIEGE_READY_GO"), _over)


func _on_phase(night: bool) -> void:
	if night:
		_over()


func _over() -> void:
	if TimeManager.phase_changed.is_connected(_on_phase):
		TimeManager.phase_changed.disconnect(_on_phase)
	level.captain.interacted.disconnect(_ask)
	level.captain.enabled = false
	level.captain.mark = ""
	level.captain.label_key = "PROMPT_TALK"
	done()
