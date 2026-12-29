class_name RivenReunion
extends RivenScene
## 9장 — 피난민 천막 사이에서 마르타와 리나를 다시 만난다.


func _run() -> void:
	lock()
	var m := level.marta
	var lina := level.get_node("World/Lina") as TownPerson
	player.aim_override = (m.global_position - player.global_position).normalized()
	SpeechBubble.say(lina, "ch9_lina_call")
	await wait(1.2)
	var side := (player.global_position - m.global_position).normalized()
	move(lina, player.global_position + Vector2(40, 22), 4.0)
	await move(m, player.global_position - side * 36.0, 4.0).finished
	await talk("ch9_marta")
	move(lina, m.global_position + Vector2(40, 16), 2.4)
	await wait(0.4)
	follow_again()
