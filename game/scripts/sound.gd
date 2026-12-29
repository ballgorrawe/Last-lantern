class_name Sound
extends Node
## เสียงและเพลง เรียก Sound.play("build") จากที่ไหนก็ได้ ไฟล์สร้างจาก art_source/sound.js

enum { ALL, NO_MUSIC, OFF }
const LEVEL_NAMES := ["เสียง: เปิด", "เสียง: ไม่มีเพลง", "เสียง: ปิด"]
const NAMES := ["tap", "open", "build", "coin", "hit", "sword", "chime", "horn", "win", "lose", "roar"]
const MUSIC_DB := -13.0
const SOUND_DB := -5.0

static var it: Sound
var level := ALL
var music := AudioStreamPlayer.new()
var players := {}

func _ready() -> void:
	it = self
	for n in NAMES:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.wav" % n)
		p.volume_db = SOUND_DB
		p.max_polyphony = 3
		add_child(p)
		players[n] = p
	var song: AudioStreamWAV = load("res://assets/audio/music.wav")
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = roundi(song.get_length() * song.mix_rate)
	music.stream = song
	music.volume_db = MUSIC_DB
	add_child(music)
	set_level(clampi(Menu.setting("sound", "level", ALL), ALL, OFF))

func _exit_tree() -> void:
	it = null

static func play(n: String) -> void:
	if it and it.level != OFF:
		it.players[n].play()

func set_level(new_level: int) -> void:
	level = new_level
	if level != ALL:
		music.stop()
	elif not music.playing:
		music.play()

## สลับหน้าต่างหรือแท็บอื่นแล้วเงียบ
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)
