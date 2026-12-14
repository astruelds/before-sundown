class_name CrossPrayer
extends Interactable
## 십자가 앞 기도 (G). docs/game_data.md 3절, CLAUDE.md "기도 대사 규칙".
##   - 테오가 무릎 꿇고(pray) 짧게 기도한다. 기도 대사의 마지막 줄은 반드시 player.json prayer.ending_ko
##     ("예수님 이름으로 기도합니다. 아멘.")에서 읽어 붙인다 (대사마다 직접 쓰지 않는다)
##   - 그 쉼터에서 **처음** 기도하면 대화창이 끝난 뒤 최대 HP +10 (player.json prayer_bonus, 최대 energy_max_cap 200)
##     기도한 쉼터는 GameState.prayed_shelters에 shelter_id로 적는다. 두 번째부터는 기도만 한다
## 기도 대사: data/dialogue.json shelter_prayer (처음) / shelter_prayer_again (다시)

## 쉼터마다 다른 이름 (저장에 쓰인다). 맵마다 겹치지 않게
@export var shelter_id: String = "test_village_cross"


func _init() -> void:
	kind = "cross"
	label_key = "PROMPT_PRAY"
	prompt_offset = Vector2(0, -180)


func _on_interact(player: Player) -> void:
	var first := not (shelter_id in GameState.prayed_shelters)
	var lines := _prayer_lines("shelter_prayer" if first else "shelter_prayer_again")
	player.pose = "pray"
	player.queue_redraw()
	var box := DialogBox.find(get_tree())
	var done := func():
		if first:
			_bless(player)
		else:
			player.pose = ""
			player.queue_redraw()
	if box:
		box.show_lines(lines, done)
	else:
		done.call()


## 처음 기도: 최대 HP를 올리고 알림 한 줄
func _bless(player: Player) -> void:
	GameState.prayed_shelters.append(shelter_id)
	var bonus := float(GameData.player.get("prayer_bonus", 10))
	var cap := float(GameData.player.get("energy_max_cap", 200))
	var before := GameState.energy_max
	GameState.energy_max = minf(cap, GameState.energy_max + bonus)
	GameState.energy = minf(GameState.energy_max, GameState.energy + (GameState.energy_max - before))
	print("첫 기도: 최대 HP %.0f → %.0f" % [before, GameState.energy_max])
	var box := DialogBox.find(get_tree())
	var line := {"name": "", "text": tr("PRAY_MAX_HP_UP").replace("{n}", str(int(GameState.energy_max - before)))}
	var stand := func():
		player.pose = ""
		player.queue_redraw()
	if box and GameState.energy_max > before:
		box.show_lines([line], stand)
	else:
		stand.call()


## dialogue.json의 대사 + 마지막 줄 "예수님 이름으로 기도합니다. 아멘." (언어에 맞게, {name} 채움)
func _prayer_lines(id: String) -> Array:
	var en := TranslationServer.get_locale().begins_with("en")
	var data: Dictionary = GameData.dialogue.get(id, {})
	var who := GameState.player_name
	var out: Array = []
	var body: Array = data.get("lines", [])
	for i in body.size():
		var l: Dictionary = body[i]
		var text := TextUtil.fill(str(l.get("en" if en else "ko", "")))
		if i == body.size() - 1:
			# 기도 대사 규칙: 마지막 줄에 끝맺음을 붙인다
			var p: Dictionary = GameData.player.get("prayer", {})
			text += "\n" + str(p.get("ending_en" if en else "ending_ko", ""))
		out.append({"name": who, "text": text})
	return out
