extends Node
## Settings — 언어·음량 같은 "환경 설정"을 컴퓨터에 저장하고 불러온다.
## 게임 저장(세이브)과는 따로다: 새 게임을 해도 설정은 그대로 남는다.
## 파일 위치: user://settings.cfg (맥: ~/Library/Application Support/Godot/app_userdata/Before Sundown/)

signal language_changed(lang: String)

const FILE_PATH := "user://settings.cfg"
const LANGUAGES: Array[String] = ["ko", "en"]

var language: String = "ko"
var volume_master: float = 1.0   # 0.0 ~ 1.0
var volume_music: float = 1.0
var volume_sfx: float = 1.0
## 화면 흔들림 세기: 0 = 끔, 0.5 = 약하게, 1 = 보통 (hit_feel.shake_ko "설정에서 흔들림 끄기/약하게")
var screen_shake: float = 1.0
## 번쩍임 세기: 0 = 끔, 0.5 = 약하게, 1 = 보통. 맞은 몸의 흰 번쩍, 타격 빛, 막기·패링 빛, 번개, 맞은 뒤 깜빡임 (HitFeel.flash_mult)
var flash_strength: float = 1.0
## 대사 글자 속도 배율: 0.5 = 느리게, 1 = 보통, 2 = 빠르게, 99 = 바로 (Typewriter)
var text_speed: float = 1.0
## 대사 타이핑 소리 크기: 0 = 끔, 0.5 = 작게, 1 = 보통
var type_volume: float = 1.0
## 발소리 크기: 0 = 끔, 0.5 = 작게, 1 = 보통 (귀로 듣는 소리만. 망자가 듣는 거리는 그대로)
var step_volume: float = 1.0
## 주변 소리 크기 (바람·새·물결): 0 = 끔, 0.5 = 작게, 1 = 보통 (Ambience)
var ambience_volume: float = 1.0
## 패링 성공 슬로우 (0.3초 느리게) 켜기/끄기. 멀미 나면 끔 (docs/settings.md, weapons.json success_fx.slow.setting)
var parry_slow: bool = true
## 시험용: 패링 타이밍 표시 ("패링 성공 (0.12초 전) / 너무 늦음 / 너무 이름"). 시제품 점검 동안 켬
var parry_timing_hint: bool = true
## 숨어 있을 때 가까운 망자의 시야 부채꼴을 바닥에 보여 주기 (docs/settings.md "망자 시야 표시", hiding.detection.show_cone_ko)
var show_vision_cone: bool = true
## 소리 고리 보이기: 소리가 나면 그 자리에서 소리 거리만큼 옅은 고리가 퍼짐 (hiding.noise_ring.setting)
var show_noise_ring: bool = true
## 빵·약 자동 사용 기준 (0.1 ~ 0.5). 0 = 아직 안 고름 → player.json quickslots.items.auto_use의 기본값(20%)
var auto_use_food: float = 0.0
var auto_use_medicine: float = 0.0


func _ready() -> void:
	load_settings()
	TranslationServer.set_locale(language)
	add_child(UiSfx.new())  # 메뉴 소리 (장면이 바뀌어도 남아 있게 여기에 둔다)


## 언어를 바꾸고 바로 저장한다. 화면의 Label·Button 글자는 저절로 다시 번역된다.
func set_language(lang: String) -> void:
	if lang not in LANGUAGES:
		push_warning("Settings: 모르는 언어 — " + lang)
		return
	language = lang
	TranslationServer.set_locale(lang)
	save_settings()
	language_changed.emit(lang)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("general", "language", language)
	cfg.set_value("audio", "master", volume_master)
	cfg.set_value("audio", "music", volume_music)
	cfg.set_value("audio", "sfx", volume_sfx)
	cfg.set_value("audio", "type_volume", type_volume)
	cfg.set_value("audio", "step_volume", step_volume)
	cfg.set_value("audio", "ambience_volume", ambience_volume)
	cfg.set_value("game", "text_speed", text_speed)
	cfg.set_value("video", "screen_shake", screen_shake)
	cfg.set_value("video", "flash_strength", flash_strength)
	cfg.set_value("video", "parry_slow", parry_slow)
	cfg.set_value("game", "parry_timing_hint", parry_timing_hint)
	cfg.set_value("game", "show_vision_cone", show_vision_cone)
	cfg.set_value("game", "show_noise_ring", show_noise_ring)
	cfg.set_value("game", "auto_use_food", auto_use_food)
	cfg.set_value("game", "auto_use_medicine", auto_use_medicine)
	var err := cfg.save(FILE_PATH)
	if err != OK:
		push_error("Settings: 저장 실패 (%d)" % err)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE_PATH) != OK:
		# 처음 켠 때: 컴퓨터 언어가 한국어면 한국어, 아니면 영어
		language = "ko" if OS.get_locale_language() == "ko" else "en"
		return
	language = cfg.get_value("general", "language", language)
	if language not in LANGUAGES:
		language = "en"
	volume_master = cfg.get_value("audio", "master", volume_master)
	volume_music = cfg.get_value("audio", "music", volume_music)
	volume_sfx = cfg.get_value("audio", "sfx", volume_sfx)
	type_volume = cfg.get_value("audio", "type_volume", type_volume)
	step_volume = cfg.get_value("audio", "step_volume", step_volume)
	ambience_volume = cfg.get_value("audio", "ambience_volume", ambience_volume)
	text_speed = cfg.get_value("game", "text_speed", text_speed)
	screen_shake = cfg.get_value("video", "screen_shake", screen_shake)
	flash_strength = cfg.get_value("video", "flash_strength", flash_strength)
	parry_slow = cfg.get_value("video", "parry_slow", parry_slow)
	parry_timing_hint = cfg.get_value("game", "parry_timing_hint", parry_timing_hint)
	show_vision_cone = cfg.get_value("game", "show_vision_cone", show_vision_cone)
	show_noise_ring = cfg.get_value("game", "show_noise_ring", show_noise_ring)
	auto_use_food = cfg.get_value("game", "auto_use_food", auto_use_food)
	auto_use_medicine = cfg.get_value("game", "auto_use_medicine", auto_use_medicine)
