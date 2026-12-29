class_name RivenConfession
extends RivenScene
## 9장 — 뒷골목 술집의 말콤. 고백을 듣고, 술집 앞 계단에서 테오가 왕도로 가기로 마음먹는다. 단서 3 (말콤의 고백).


func _run() -> void:
	lock()
	await fade(1.0)
	var m := level.malcolm
	m.enabled = false
	var c := m.global_position
	stand(c + Vector2(-58, 26), c + Vector2(-104, 34), c + Vector2(-120, 8))
	player.aim_override = Vector2.RIGHT
	await fade(0.0)
	await talk("ch9_malcolm")
	if GameState.add_readable(Riven.CLUE):
		Toast.say(get_tree(), tr("TOAST_CLUE").replace("{name}", tr("CLUE_MALCOLM")))
	await wait(0.6)
	await fade(1.0)
	# 술집 밖, 문 앞 계단
	var door := level.at(86, 51.8)
	stand(door, door + Vector2(8, -52), door + Vector2(-18, -44))
	level.bram.place(level.at(86.2, 50.4))
	level.pip.place(level.at(85.6, 50))
	player.steps.set_crouched(true)
	player.aim_override = Vector2.DOWN
	level.bali.global_position = door + Vector2(-90, 34)
	await fade(0.0)
	await wait(0.9)
	move(level.bram, door + Vector2(52, 4), 2.0)
	await move(level.pip, door + Vector2(-56, 12), 2.0).finished
	await talk("ch9_decide")
	SpeechBubble.say(level.bali, "ch4_bali_bark")
	await wait(1.4)
	player.steps.set_crouched(false)
	await talk("ch9_to_gate")
	follow_again()
