class_name Sound
extends Node
## เสียงและเพลง เรียก Sound.play("build") จากที่ไหนก็ได้ ไฟล์สร้างจาก art_source/sound.js เสียงพากย์จาก art_source/voice.js

const NAMES := ["tap", "open", "build", "coin", "hit", "sword", "chime", "horn", "win", "lose", "roar"]
const MUSIC_DB := -9.0    # ความดังเมื่อเลื่อนแถบสุด
const SOUND_DB := -1.0
const VOICE_DB := 1.0
const DUCK := 9.0         # เพลงเบาลงเท่านี้ตอนมีคนพูด
const DEFAULT := 0.7

static var it: Sound
var volume := {"music": DEFAULT, "voice": DEFAULT, "effects": DEFAULT}   # 0 ถึง 1
var music := AudioStreamPlayer.new()
var voice := AudioStreamPlayer.new()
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
	var song: AudioStreamWAV = load("res://assets/audio/music.wav")
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = roundi(song.get_length() * song.mix_rate)
	music.stream = song
	add_child(music)
	add_child(voice)
	for what in volume:
		set_volume(what, Menu.setting("sound", what, DEFAULT))

func _exit_tree() -> void:
	it = null

static func play(n: String) -> void:
	if it and it.volume.effects > 0.0:
		it.players[n].play()

## พูดบทพากย์ ไม่มีไฟล์ของบทนั้นก็เงียบ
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
	if duck != goal:
		duck = move_toward(duck, goal, delta * 30.0)
		music.volume_db = MUSIC_DB + linear_to_db(maxf(volume.music, 0.001)) - duck

func set_volume(what: String, value: float) -> void:
	volume[what] = clampf(value, 0.0, 1.0)
	var db := linear_to_db(maxf(volume[what], 0.001))
	if what == "effects":
		for p in players.values():
			p.volume_db = SOUND_DB + db
		return
	if what == "voice":
		voice.volume_db = VOICE_DB + db
		return
	music.volume_db = MUSIC_DB + db - duck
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
