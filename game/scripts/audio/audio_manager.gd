extends "res://scripts/core/game_module_base.gd"

## Extracted audio responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _play_boss_summon_voice() -> void:
	var voice_path = _game.AUDIO_FEDOR_AGAIN_PATH if randi() % 2 == 0 else _game.AUDIO_FEDOR_READY_PATH
	_game._play_external_audio(voice_path, 0.0)

func _play_ending_theme() -> void:
	_game._radio_mode_before_ending = _game.radio_mode_active
	if not _game.music_on: return
	var ending_stream = load(_game.AUDIO_ENDING_THEME_PATH) as AudioStream
	if ending_stream == null:
		push_warning("Не найдена музыка концовок: " + _game.AUDIO_ENDING_THEME_PATH)
		return
	if _game.music_player != null and is_instance_valid(_game.music_player):
		var old_player = _game.music_player
		_game.music_player = null
		old_player.stop()
		old_player.queue_free()
	_game.radio_mode_active = false
	var ending_player = AudioStreamPlayer.new()
	ending_player.name = "EndingThemePlayer"
	ending_player.stream = ending_stream
	ending_player.volume_db = _game.music_vol
	ending_player.bus = "Master"
	_game.add_child(ending_player)
	_game.music_player = ending_player
	_game.current_music_key = "ending_theme"
	var mp3 = ending_stream as AudioStreamMP3
	if mp3 != null: mp3.loop = true
	ending_player.play()

func _play_external_audio(path: String, extra_volume_db: float = 0.0) -> void:
	if not _game.sfx_on or path.is_empty(): return
	var stream: AudioStream = _game.custom_audio_cache.get(path) as AudioStream
	if stream == null:
		stream = load(path) as AudioStream
		if stream == null:
			push_warning("Не удалось загрузить аудио: " + path)
			return
		_game.custom_audio_cache[path] = stream
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = clampf(_game.sfx_vol + extra_volume_db, -36.0, 4.0)
	player.bus = "Master"
	_game.add_child(player)
	player.finished.connect(func() -> void:
		if is_instance_valid(player): player.queue_free())
	player.play()

func _load_radio_preferences() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(_game.MUSIC_SETTINGS_PATH) == OK:
		_game.radio_track_index = wrapi(int(cfg.get_value("radio", "track_index", 1)), 0, _game.RADIO_TRACKS.size())
		_game.radio_playlist_mode = bool(cfg.get_value("radio", "playlist_mode", false))
		_game.music_on = bool(cfg.get_value("audio", "music_on", true))
		_game.sfx_on = bool(cfg.get_value("audio", "sfx_on", true))
		_game.music_vol = clampf(float(cfg.get_value("audio", "music_vol", -12.0)), -34.0, 0.0)
		_game.sfx_vol = clampf(float(cfg.get_value("audio", "sfx_vol", -8.0)), -34.0, 0.0)
		_game.resolution_index = clampi(int(cfg.get_value("video", "resolution_index", 2)), 0, _game.DISPLAY_RESOLUTIONS.size() - 1)
		_game.fullscreen_enabled = bool(cfg.get_value("video", "fullscreen", true))
		var saved_speed = float(cfg.get_value("game", "dice_speed", 1.0))
		_game.dice_speed = saved_speed if saved_speed in [1.0, 2.0, 4.0] else 1.0
		var saved_difficulty = float(cfg.get_value("game", "difficulty", 1.0))
		_game.difficulty = saved_difficulty if saved_difficulty in [0.35, 0.8, 1.0, 1.3] else 1.0

func _save_radio_preferences() -> void:
	var cfg = ConfigFile.new()
	# Merge the old radio preference with the new audio/game settings so existing
	# players keep their selected track while volume and toggles now persist too.
	cfg.set_value("radio", "track_index", _game.radio_track_index)
	cfg.set_value("radio", "playlist_mode", _game.radio_playlist_mode)
	cfg.set_value("audio", "music_on", _game.music_on)
	cfg.set_value("audio", "sfx_on", _game.sfx_on)
	cfg.set_value("audio", "music_vol", _game.music_vol)
	cfg.set_value("audio", "sfx_vol", _game.sfx_vol)
	cfg.set_value("game", "difficulty", _game.difficulty)
	cfg.set_value("game", "dice_speed", _game.dice_speed)
	cfg.set_value("video", "resolution_index", _game.resolution_index)
	cfg.set_value("video", "fullscreen", _game.fullscreen_enabled)
	var save_error = cfg.save(_game.MUSIC_SETTINGS_PATH)
	if save_error != OK:
		push_warning("Не удалось сохранить настройки звука: %s" % error_string(save_error))

func _refresh_radio_track_label() -> void:
	if _game.radio_track_label == null or not is_instance_valid(_game.radio_track_label) or _game.RADIO_TRACKS.is_empty(): return
	_game.radio_track_label.text = str(_game.RADIO_TRACKS[clampi(_game.radio_track_index, 0, _game.RADIO_TRACKS.size() - 1)]["name"])

func _cycle_radio_track(step: int) -> void:
	_game._play_radio_track(_game.radio_track_index + step)

func _on_radio_track_finished() -> void:
	# Режим «один трек» повторяет выбранную композицию, режим «подряд» включает следующую
	# по списку; после последней трека снова стартует первая.
	if _game.radio_mode_active and _game.music_on:
		_game.current_music_key = ""
		if _game.radio_playlist_mode:
			_game._play_radio_track(_game.radio_track_index + 1)
		else:
			_game._play_radio_track(_game.radio_track_index)

func _set_radio_playlist_mode(playlist: bool) -> void:
	_game.radio_playlist_mode = playlist
	# Уже играющий трек переключается между «зациклить» и «дойти до конца и перейти дальше».
	if _game.music_player != null and is_instance_valid(_game.music_player) and _game.music_player.stream is AudioStreamMP3:
		(_game.music_player.stream as AudioStreamMP3).loop = not playlist
	_game._save_radio_preferences()

func _play_radio_track(requested_index: int) -> void:
	if _game.RADIO_TRACKS.is_empty():
		return
	var next_index = wrapi(requested_index, 0, _game.RADIO_TRACKS.size())
	var next_key = "radio_%d" % next_index
	if next_key == _game.current_music_key and _game.music_player != null and is_instance_valid(_game.music_player) and _game.music_player.playing:
		_game.radio_track_index = next_index
		if _game.radio_option != null and is_instance_valid(_game.radio_option):
			_game.radio_option.select(next_index)
		_game._refresh_radio_track_label()
		return
	_game.radio_track_index = next_index
	_game._save_radio_preferences()
	if _game.radio_option != null and is_instance_valid(_game.radio_option):
		_game.radio_option.select(next_index)
	_game._refresh_radio_track_label()
	var track_def: Dictionary = _game.RADIO_TRACKS[next_index]
	var stream_path = str(track_def.get("path", ""))
	var radio_stream = load(stream_path) as AudioStream if ResourceLoader.exists(stream_path) else null
	if radio_stream == null and next_index != 1:
		push_warning("Не удалось загрузить музыкальный трек: " + stream_path + ". Переключаюсь на обычную музыку.")
		next_index = 1
		next_key = "radio_1"
		_game.radio_track_index = next_index
		track_def = _game.RADIO_TRACKS[next_index]
		stream_path = str(track_def.get("path", ""))
		radio_stream = load(stream_path) as AudioStream if ResourceLoader.exists(stream_path) else null
		_game._save_radio_preferences()
		if _game.radio_option != null and is_instance_valid(_game.radio_option):
			_game.radio_option.select(next_index)
		_game._refresh_radio_track_label()
	if radio_stream == null:
		push_error("Не удалось загрузить резервную музыку: " + stream_path)
		return
	if radio_stream is AudioStreamMP3:
		(radio_stream as AudioStreamMP3).loop = not _game.radio_playlist_mode
	if _game.music_player != null and is_instance_valid(_game.music_player):
		var old_player = _game.music_player
		_game.music_player = null
		var fade_old = _game.create_tween()
		fade_old.tween_property(old_player, "volume_db", -42.0, 0.35)
		fade_old.tween_callback(func() -> void:
			if is_instance_valid(old_player):
				old_player.stop()
				old_player.queue_free())
	var next_player = AudioStreamPlayer.new()
	next_player.name = "RadioTrackPlayer"
	next_player.stream = radio_stream
	next_player.volume_db = -38.0
	next_player.bus = "Master"
	_game.add_child(next_player)
	_game.music_player = next_player
	_game.current_music_key = next_key
	_game.current_music_biome = _game.biome_index()
	next_player.finished.connect(_game._on_radio_track_finished)
	next_player.play()
	next_player.stream_paused = not _game.music_on
	var fade_new = _game.create_tween()
	fade_new.tween_property(next_player, "volume_db", _game.music_vol, 0.55)
func wav_from_samples(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data = PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size(): data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav
func make_sfx_hit() -> AudioStreamWAV:
	var sr = 22050; var n := int(sr * 0.22)
	var out = PackedFloat32Array(); out.resize(n)
	var rng = RandomNumberGenerator.new(); rng.seed = 111
	for i in n:
		var tt = float(i) / sr
		var noise = rng.randf_range(-1.0, 1.0) * 0.3
		var tone = 0.35 * sin(TAU * (180.0 - 400.0 * tt) * tt)
		out[i] = (noise + tone) * exp(-14.0 * tt)
	return _game.wav_from_samples(out)
func make_sfx_hurt() -> AudioStreamWAV:
	var sr = 22050; var n := int(sr * 0.3)
	var out = PackedFloat32Array(); out.resize(n)
	for i in n:
		var tt = float(i) / sr
		out[i] = 0.3 * sin(TAU * (300.0 - 700.0 * tt) * tt) * exp(-8.0 * tt)
	return _game.wav_from_samples(out)
func make_sfx_card() -> AudioStreamWAV:
	var sr = 22050; var n := int(sr * 0.08)
	var out = PackedFloat32Array(); out.resize(n)
	for i in n:
		var tt = float(i) / sr
		out[i] = 0.25 * sin(TAU * 700.0 * tt) * exp(-30.0 * tt)
	return _game.wav_from_samples(out)
func make_sfx_heal() -> AudioStreamWAV:
	var sr = 22050; var n := int(sr * 0.35)
	var out = PackedFloat32Array(); out.resize(n)
	for i in n:
		var tt = float(i) / sr
		var freq = 523.0 if tt < 0.15 else 784.0
		out[i] = 0.22 * sin(TAU * freq * tt) * exp(-6.0 * tt)
	return _game.wav_from_samples(out)
func make_sfx_chest() -> AudioStreamWAV:
	var sr = 22050; var n := int(sr * 0.4)
	var out = PackedFloat32Array(); out.resize(n)
	var notes = [523.0, 659.0, 784.0]
	for i in n:
		var tt = float(i) / sr
		var seg = mini(int(tt / 0.12), 2)
		var local_t = fmod(tt, 0.12)
		out[i] = 0.22 * sin(TAU * notes[seg] * tt) * exp(-9.0 * local_t)
	return _game.wav_from_samples(out)
func make_sfx_victory() -> AudioStreamWAV:
	var sr = 22050
	var n = int(sr * 1.25)
	var out = PackedFloat32Array(); out.resize(n)
	var notes = [523.25, 659.25, 783.99, 1046.5]
	for i in range(n):
		var tt = float(i) / sr
		var note_idx = mini(int(tt / 0.28), 3)
		var local_t = fmod(tt, 0.28)
		var envelope = exp(-4.2 * local_t) * (1.0 - exp(-80.0 * local_t))
		var note: float = float(notes[note_idx])
		out[i] = 0.22 * (sin(TAU * note * tt) + 0.24 * sin(TAU * note * 2.0 * tt)) * envelope
	return _game.wav_from_samples(out)
func make_sfx_death() -> AudioStreamWAV:
	var sr = 22050
	var n = int(sr * 1.35)
	var out = PackedFloat32Array(); out.resize(n)
	var notes = [392.0, 311.13, 261.63, 196.0]
	for i in range(n):
		var tt = float(i) / sr
		var note_idx = mini(int(tt / 0.32), 3)
		var local_t = fmod(tt, 0.32)
		var envelope = exp(-3.4 * local_t) * exp(-1.0 * tt)
		out[i] = 0.24 * sin(TAU * notes[note_idx] * tt) * envelope
	return _game.wav_from_samples(out)
func generate_music(biome_idx: int, mode := "explore") -> AudioStreamWAV:
	# ПУНКТ 12: три настроения одного биома — обычное, спокойное (костёр/магазин), боевое (элита/босс)
	var sr = 22050
	var beat: float = _game.BEATS[biome_idx % _game.BEATS.size()]
	var vol = 1.0
	var lead_boost = 1.0
	if mode == "calm":
		beat *= 1.35 # медленнее и мягче
		vol = 0.7
		lead_boost = 0.6
	elif mode == "battle":
		beat *= 0.95 # МУЗЫКА БОССОВ: не быстрее, а шире и эпичнее
		vol = 0.85
		lead_boost = 1.1
	var tone: Dictionary = _game.BIOME_TONES.get(biome_idx, {"pitch": 1.0, "drum": 1.0, "lead": 1.0})
	var pitch: float = float(tone["pitch"])
	var drum: float = float(tone["drum"])
	var lead: float = float(tone["lead"])
	var drum_soft = 0.55 if mode == "battle" else 1.0 # барабан мягче в бою
	var bar = beat * 4.0
	var total = int(bar * 4.0 * sr)
	var out = PackedFloat32Array(); out.resize(total)
	var chords: Array = _game.CHORD_SETS[biome_idx % _game.CHORD_SETS.size()]
	for i in total:
		var tt = float(i) / sr
		var ch: Array = chords[int(tt / bar) % 4]
		var v = 0.0
		var tb = fmod(tt, beat)
		v += 0.18 * sin(TAU * float(ch[0]) * pitch * tt) * exp(-2.5 * tb)
		var trem = 0.85 + 0.15 * sin(TAU * 0.5 * tt)
		for j in range(1, 4):
			v += 0.04 * sin(TAU * float(ch[j]) * pitch * tt) * trem
			v += 0.02 * sin(TAU * float(ch[j]) * pitch * 1.003 * tt)
		var step = int(tt / (beat / 4.0))
		var ta = fmod(tt, beat / 4.0)
		var f: float = float(ch[1 + (step % 3)]) * 2.0 * lead * lead_boost
		v += 0.07 * sin(TAU * f * tt) * exp(-9.0 * ta)
		var td = fmod(tt, beat)
		v += 0.24 * drum_soft * sin(TAU * (55.0 * drum - 240.0 * drum * td) * td) * exp(-18.0 * td)
		if mode == "battle": v += 0.05 * sin(TAU * 55.0 * pitch * 0.5 * tt) # эпичный низкий гул
		out[i] = clampf(v * vol, -0.85, 0.85)
	return _game.wav_from_samples(out, true)
func ensure_music() -> void:
	if _game.radio_mode_active:
		_game._play_radio_track(_game.radio_track_index)
		return
	var b = _game.biome_index()
	var key = "%d_%s" % [b, _game.music_mode]
	if not _game.music_streams.has(key): _game.music_streams[key] = _game.generate_music(b, _game.music_mode)
	if _game.music_player and is_instance_valid(_game.music_player):
		if _game.music_player.stream == _game.music_streams[key] and _game.music_player.playing: return
		_game.music_player.queue_free()
		_game.music_player = null
	_game.music_player = AudioStreamPlayer.new()
	_game.music_player.stream = _game.music_streams[key]
	_game.music_player.volume_db = _game.music_vol
	_game.music_player.bus = "Master"
	_game.add_child(_game.music_player)
	_game.music_player.play()
	_game.music_player.stream_paused = not _game.music_on
func switch_music(mode := "") -> void:
	# При включённом радио смена локации не перебивает выбранную пользователем композицию.
	if _game.radio_mode_active:
		_game._play_radio_track(_game.radio_track_index)
		return
	# Резервный контекстный саундтрек: explore / calm / battle.
	if mode != "": _game.music_mode = mode
	var b = _game.biome_index()
	var key = "%d_%s" % [b, _game.music_mode]
	if key == _game.current_music_key and _game.music_player and is_instance_valid(_game.music_player) and _game.music_player.playing: return
	_game.current_music_key = key
	_game.current_music_biome = b
	if _game.music_player and is_instance_valid(_game.music_player):
		var old = _game.music_player
		_game.music_player = null
		var tw = _game.create_tween()
		tw.tween_property(old, "volume_db", -40.0, 0.6) # мягкий кроссфейд
		tw.tween_callback(func() -> void:
			old.stop()
			old.queue_free())
	_game.ensure_music()
func play_sfx(wav: AudioStreamWAV, volume_db := 0.0) -> void:
	if wav == null or not _game.sfx_on: return
	if _game.sfx_players.size() >= 8: return # защита от шквала звуков
	var p = AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = volume_db + _game.sfx_vol
	_game.add_child(p)
	_game.sfx_players.append(p)
	p.finished.connect(func() -> void:
		_game.sfx_players.erase(p)
		p.queue_free())
	p.play()

func _play_ui_hover() -> void:
	_game._play_external_audio(_game.AUDIO_UI_HOVER_PATH, 0.0)

func _play_ui_select() -> void:
	_game._play_external_audio(_game.AUDIO_UI_SELECT_PATH, 2.0)

func _play_shop_enter_sound() -> void:
	_game._play_external_audio(_game.AUDIO_SHOP_ENTER_PATH, 0.0)

func _play_shop_purchase_sound() -> void:
	_game._play_external_audio(_game.AUDIO_SHOP_PURCHASE_PATH, 0.0)

func _start_campfire_ambience() -> void:
	# Треск костра идёт без пауз всё время, пока игрок на привале (включая ковку и очищение).
	if not _game.sfx_on:
		return
	if _game.campfire_ambience_player != null and is_instance_valid(_game.campfire_ambience_player):
		return
	var stream = load(_game.AUDIO_CAMPFIRE_LOOP_PATH) as AudioStream
	if stream == null:
		push_warning("Не найден звук костра: " + _game.AUDIO_CAMPFIRE_LOOP_PATH)
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var player = AudioStreamPlayer.new()
	player.name = "CampfireAmbiencePlayer"
	player.stream = stream
	player.bus = "Master"
	var target_db = clampf(_game.sfx_vol + 6.0, -36.0, 4.0)
	player.volume_db = -50.0
	_game.add_child(player)
	_game.campfire_ambience_player = player
	player.play()
	var fade = player.create_tween()
	fade.tween_property(player, "volume_db", target_db, 0.9)

func _stop_campfire_ambience() -> void:
	var player = _game.campfire_ambience_player
	_game.campfire_ambience_player = null
	if player == null or not is_instance_valid(player):
		return
	var fade = player.create_tween()
	fade.tween_property(player, "volume_db", -50.0, 0.6)
	fade.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.stop()
			player.queue_free())
