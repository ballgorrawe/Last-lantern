class_name Sound
extends Node
## เสียงและเพลง เรียก Sound.play("build") จากที่ไหนก็ได้ ไฟล์สร้างจาก art_source/sound.js

const NAMES := ["tap", "open", "build", "coin", "hit", "sword", "chime", "horn", "win", "lose", "roar"]
const MUSIC_DB := -9.0    # ความดังเมื่อเลื่อนแถบสุด
const SOUND_DB := -1.0
const DEFAULT := 0.7

static var it: Sound
var volume := {"music": DEFAULT, "effects": DEFAULT}   # 0 ถึง 1
var music := AudioStreamPlayer.new()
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
	for what in volume:
		set_volume(what, Menu.setting("sound", what, DEFAULT))

func _exit_tree() -> void:
	it = null

static func play(n: String) -> void:
	if it and it.volume.effects > 0.0:
		it.players[n].play()

func set_volume(what: String, value: float) -> void:
	volume[what] = clampf(value, 0.0, 1.0)
	var db := linear_to_db(maxf(volume[what], 0.001))
	if what == "effects":
		for p in players.values():
			p.volume_db = SOUND_DB + db
		return
	music.volume_db = MUSIC_DB + db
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
