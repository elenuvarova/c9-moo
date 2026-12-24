extends GdUnitTestSuite
## The booth's sounds: effects, the beam hum and the night's music.


func before_test() -> void:
	AudioServer.set_bus_mute(0, false)
	AudioServer.set_bus_volume_db(0, 0.0)


func _sound() -> Sound:
	var s: Sound = auto_free(Sound.new())
	add_child(s)
	return s


func test_the_loudest_moment_does_not_overload_the_speakers() -> void:
	# Dawn over a full beam: music, the hum, and every effect player busy.
	var s := _sound()
	_sound() # a second one must not stack another limiter
	var limiters := range(AudioServer.get_bus_effect_count(0)).filter(func(i: int) -> bool:
		return AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter)
	assert_int(limiters.size()).is_equal(1)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	s.music(true)
	s.hum(true)
	for sfx: StringName in [&"moo", &"combo", &"pop", &"rooster", &"bark", &"slipper", &"shutters", &"hour"]:
		s.play(sfx)
	await get_tree().create_timer(0.6).timeout
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	assert_float(peak).is_greater(0.1) # it was heard
	assert_float(peak).override_failure_message("peak %.2f of full scale" % peak).is_less_equal(1.0)


func test_music_turned_back_on_during_a_night_returns() -> void:
	var s := _sound()
	s.music(true)
	assert_bool(s.music_playing()).is_true()
	s.music_enabled = false
	assert_bool(s.music_playing()).is_false()
	s.music_enabled = true
	assert_bool(s.music_playing()).is_true()


func test_music_turned_on_outside_a_night_stays_silent() -> void:
	var s := _sound()
	s.music(true)
	s.music(false)
	s.music_enabled = false
	s.music_enabled = true
	assert_bool(s.music_playing()).is_false()


func test_music_turned_on_under_the_operator_menu_waits_for_it_to_close() -> void:
	var s := _sound()
	s.music_enabled = false
	s.music(true)
	s.hushed = true
	s.music_enabled = true
	assert_bool(s.music_playing()).is_false()
	s.hushed = false
	assert_bool(s.music_playing()).is_true()


func test_the_operator_menu_holds_the_music_and_gives_it_back() -> void:
	var s := _sound()
	s.music(true)
	s.hushed = true
	assert_bool(s.music_playing()).is_false()
	s.hushed = false
	assert_bool(s.music_playing()).is_true()


func test_every_sound_is_ready_before_the_first_night() -> void:
	# Loading them at the first press froze the first night for a third of a second.
	var s := _sound()
	for sfx: StringName in Sound.NAMES:
		assert_object(s._streams.get(sfx)).override_failure_message(String(sfx)).is_not_null()
	assert_object(s._music.stream).is_not_null()
	var files := Array(DirAccess.get_files_at(Sound.SFX_DIR)).filter(func(f: String) -> bool: return f.ends_with(".wav.import"))
	assert_int(Sound.NAMES.size()).is_equal(files.size())


func test_on_the_website_every_sound_is_copied_for_the_browser_in_advance() -> void:
	var one := AudioStreamWAV.new()
	var two := AudioStreamWAV.new()
	assert_array(Sound.to_register([one, null, two], true)).is_equal([one, two])
	assert_array(Sound.to_register([one, two], false)).is_empty()
