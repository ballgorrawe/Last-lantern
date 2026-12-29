class_name Sound
extends Node
## เสียงและเพลง เรียก Sound.play("build") จากที่ไหนก็ได้ ไฟล์สร้างจาก art_source/sound.js เสียงพูดจาก art_source/voice.js

const NAMES := ["tap", "open", "build", "coin", "hit", "sword", "chime", "horn", "win", "lose", "roar", "thunder"]
const SONGS := ["music", "music_2", "music_3", "music_4", "music_5", "music_6", "music_end"]   # หน้าแรกกับด่าน 1, ด่าน 2 ถึง 6, ตอนจบ
const ENDING := 7
const MUSIC_DB := -9.0    # ความดังเมื่อเลื่อนแถบสุด
const SOUND_DB := -1.0
const AIR_DB := -4.0      # เสียงบรรยากาศ ลมหรือกองไฟ
const VOICE_DB := -1.0
const DUCK := 9.0         # เพลงเบาลงเท่านี้ตอนมีคนพูด
const DEFAULT := 0.7

static var it: Sound
var volume := {"music": DEFAULT, "voice": DEFAULT, "effects": DEFAULT}   # 0 ถึง 1
var music := AudioStreamPlayer.new()
var voice := AudioStreamPlayer.new()
var air := AudioStreamPlayer.new()
var playing := "music"
var wanted := "music"
var heard := 1.0   # เพลงเก่าจางลงถึง 0 แล้วเพลงใหม่ค่อยดังขึ้น
var duck := 0.0
var turn := 0   # นับบทพูด บทเก่าที่รอเวลาอยู่จะไม่ดังทับ
var players := {}

func _ready() -> void:
	it = self
	for n in NAMES:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.wav" % n)
		p.max_polyphony = 3
		add_child(p)
		players[n] = p
	music.stream = _looped(playing)
	add_child(music)
	add_child(voice)
	add_child(air)
	for what in volume:
		set_volume(what, Menu.setting("sound", what, DEFAULT))

static func _looped(n: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % n)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = roundi(s.get_length() * s.mix_rate)
	return s

## เพลงของด่าน 1 ถึง 6 หรือ ENDING
static func song(stage: int) -> void:
	if it:
		it.wanted = SONGS[stage - 1]

## เสียงบรรยากาศของฉาก "" = เงียบ
static func around(n: String) -> void:
	if it == null:
		return
	if n == "":
		it.air.stop()
		it.air.stream = null
	elif it.air.stream != load("res://assets/audio/%s.wav" % n):
		it.air.stream = _looped(n)
		it.air.play()

func _exit_tree() -> void:
	it = null

static func play(n: String) -> void:
	if it and it.volume.effects > 0.0:
		it.players[n].play()

## พูดบทพูด ไม่มีไฟล์ของบทนั้นก็เงียบ
static func speak(line: String, delay := 0.0) -> void:
	hush()
	var path := "res://assets/audio/voice/%s.wav" % line
	if it == null or it.volume.voice == 0.0 or not ResourceLoader.exists(path):
		return
	var mine := it.turn
	if delay > 0.0:
		await it.get_tree().create_timer(delay).timeout
		if it == null or it.turn != mine:
			return
	it.voice.stream = load(path)
	it.voice.play()

static func hush() -> void:
	if it:
		it.turn += 1
		it.voice.stop()

func _process(delta: float) -> void:
	var goal := DUCK if voice.playing else 0.0
	duck = move_toward(duck, goal, delta * 30.0)
	heard = move_toward(heard, 1.0 if wanted == playing else 0.0, delta * 1.4)
	if heard == 0.0:
		playing = wanted
		music.stream = _looped(playing)
		if volume.music > 0.0:
			music.play()
	music.volume_db = MUSIC_DB + linear_to_db(maxf(volume.music * heard, 0.001)) - duck

func set_volume(what: String, value: float) -> void:
	volume[what] = clampf(value, 0.0, 1.0)
	var db := linear_to_db(maxf(volume[what], 0.001))
	if what == "effects":
		for p in players.values():
			p.volume_db = SOUND_DB + db
		air.volume_db = AIR_DB + db
		return
	if what == "voice":
		voice.volume_db = VOICE_DB + db
		return
	if volume.music == 0.0:
		music.stop()
	elif not music.playing:
		music.play()

## สลับหน้าต่างหรือแท็บอื่นแล้วเงียบ
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)
