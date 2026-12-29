extends SceneTree
## แปลง MP3 เป็น WAV ให้ voice.js: godot --headless -s art_source/mp3_to_wav.gd -- <เข้า.mp3> <ออก.wav>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var song := AudioStreamMP3.load_from_file(a[0])
	var player := song.instantiate_playback()
	player.start()
	var rate := AudioServer.get_mix_rate()
	var frames := player.mix_audio(1.0, int(song.get_length() * rate))
	var pcm := PackedByteArray()
	pcm.resize(frames.size() * 2)
	for i in frames.size():
		pcm.encode_s16(i * 2, int(clampf((frames[i].x + frames[i].y) / 2, -1, 1) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(rate)
	wav.data = pcm
	wav.save_to_wav(a[1])
	print("wav %.1fs of %.1fs at %d" % [wav.get_length(), song.get_length(), rate])
	quit()
