extends Node

## Headless gameplay/story smoke tests for Son Vapur.
## Run: godot --headless --path son_vapur res://tests/test_runner.tscn

var _passed: int = 0
var _failed: int = 0
var _log: Array[String] = []


func check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		_log.append("PASS  " + label + (("  [" + detail + "]") if detail != "" else ""))
	else:
		_failed += 1
		_log.append("FAIL  " + label + (("  [" + detail + "]") if detail != "" else ""))


func _ready() -> void:
	await get_tree().process_frame
	await _run()
	for line in _log:
		print(line)
	print("TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _run() -> void:
	_test_story_data()
	GameState.delete_save()
	var main = preload("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main._debug_lock = true
	_test_board_assets(main)
	_test_state(main)
	await _test_ui_overlays(main)
	await _test_full_playthrough(main, [0, 0, 0, 0], 0, "kaptan", "Yeni Kaptan")
	GameState.delete_save()
	await _test_full_playthrough(main, [0, 0, 0, 0], 1, "sabah", "Sabaha Karşı")
	GameState.delete_save()
	await _test_full_playthrough(main, [1, 0, 1, 0], 1, "sessiz", "Sessiz Rıhtım")
	GameState.delete_save()
	await _test_save_continue(main)
	GameState.delete_save()
	main.queue_free()
	await get_tree().process_frame


func _test_story_data() -> void:
	check(StoryData.STOPS.size() == 5, "five chapters exist")
	check(StoryData.INTRO_PAGES.size() == 4, "four intro pages exist")
	check(StoryData.ENDINGS.size() == 3, "three endings exist")
	var ok := true
	for i in range(StoryData.STOPS.size()):
		var s: Dictionary = StoryData.STOPS[i]
		if not s.has("lines") or s["lines"].size() < 4:
			ok = false
		if not s.has("choices") or s["choices"].size() != 2:
			ok = false
		if String(s.get("item", "")) == "" or String(s.get("title", "")) == "":
			ok = false
		for c in s["choices"]:
			if String(c.get("tag", "")) == "" or String(c.get("label", "")) == "" or String(c.get("response", "")) == "":
				ok = false
	check(ok, "every chapter has four+ lines, two choices, an item and a title")
	check(StoryData.entry_ending(0, 0) == "kaptan", "ending: keeping the lantern always opens Yeni Kaptan")
	check(StoryData.entry_ending(1, 4) == "sabah", "ending: letting go with four poetic notes opens Sabaha Karşı")
	check(StoryData.entry_ending(1, 3) == "sessiz", "ending: letting go without all poetic notes opens Sessiz Rıhtım")
	check(StoryData.STOPS[0]["dock_px"][0] > 700.0 and StoryData.STOPS[0]["dock_px"][1] > 1000.0, "Eminönü dock coordinates are in the Bosphorus frame")


func _test_board_assets(main) -> void:
	var board = main.board
	check(board._mask_img != null, "water mask texture loaded")
	check(board._astar != null, "AStarGrid2D initialized")
	board.setup(StoryData.STOPS, StoryData.START_PX, 0, GameState.done_flags())
	var start := Vector2(StoryData.START_PX[0], StoryData.START_PX[1])
	check(board._can_occupy(start), "ferry starts on sailable water")
	var all_docks_ok := true
	var docks: Array[Vector2] = []
	for i in range(StoryData.STOPS.size()):
		var d := Vector2(StoryData.STOPS[i]["dock_px"][0], StoryData.STOPS[i]["dock_px"][1])
		docks.append(d)
		if not board._can_occupy(d):
			all_docks_ok = false
	check(all_docks_ok, "all five docks are on sailable water with clearance")
	check(start.distance_to(docks[0]) <= StoryData.INTERACT_RADIUS_PX, "first dock is within hailing distance at start")
	check(board.is_near_active_dock(), "active dock prompt is available at start")
	var chains_ok := true
	var prev := start
	for i in range(docks.size()):
		var path: PackedVector2Array = board._compute_path(prev, docks[i])
		if path.size() < 2:
			chains_ok = false
		prev = docks[i]
	check(chains_ok, "A* finds a water route start→I→II→III→IV→V")
	# A click on open water plans a route without crashing.
	board.set_input_enabled(true)
	board._set_autopilot(Vector2(1100, 1120), -1)
	check(board.is_autopilot() and board._path.size() > 1, "free-water autopilot creates a route")
	board._autopilot = false
	# Simulate the real steering loop from Eminönü dock to Galata dock (chapter II).
	var dock0 := Vector2(StoryData.STOPS[0]["dock_px"][0], StoryData.STOPS[0]["dock_px"][1])
	board.setup(StoryData.STOPS, [dock0.x, dock0.y], 1, GameState.done_flags())
	board.set_input_enabled(true)
	board._set_autopilot(Vector2.ZERO, 1)
	var auto_steps := 0
	while board.is_autopilot() and auto_steps < 3600:
		board._step_ferry(1.0 / 60.0)
		auto_steps += 1
	check(not board.is_autopilot() and auto_steps < 3600, "autopilot reaches Galata without running aground", "%d simulated frames" % auto_steps)
	check(board.get_ferry_plan_pos().distance_to(docks[1]) < 3.0, "autopilot snaps Poyraz to the Galata dock")
	board._ferry_pos = start
	board._ferry_pos = start
	board.set_input_enabled(false)
	# UI asset files and music lengths.
	var img := load("res://assets/images/map_plan.png") as Texture2D
	check(img != null and img.get_width() == 1800, "plan chart texture is 1800 px")
	var mask := load("res://assets/images/water_mask.png") as Texture2D
	check(mask != null and mask.get_width() == 1024, "water mask texture is 1024 px")
	var noct: AudioStream = load("res://assets/audio/bosphorus_nocturne.wav")
	var fin: AudioStream = load("res://assets/audio/sabaha_karsi_finale.wav")
	check(noct != null and noct.get_length() > 30.0, "nocturne soundtrack loaded", "%.1fs" % noct.get_length() if noct != null else "missing")
	check(fin != null and fin.get_length() > 20.0, "finale soundtrack loaded", "%.1fs" % fin.get_length() if fin != null else "missing")


func _test_state(main) -> void:
	GameState.new_game()
	check(GameState.started and GameState.current_stop == 0 and not GameState.has_save(), "new game resets journey and save")
	check(GameState.collected_count() == 0 and GameState.poetic_count() == 0, "new game has no memories")
	GameState.record_stop(0, 0, true)
	check(GameState.is_done(0) and GameState.current_stop == 1, "recording chapter I advances to chapter II")
	check(GameState.poetic_count() == 1 and GameState.tune_hit_count() == 1, "poetic note and tune hit are counted")
	var saved := GameState.save_game(Vector2(739.7, 1055.5))
	check(saved and GameState.has_save(), "save file written")
	GameState.record_stop(1, 1, false)
	GameState.choices[0] = -1
	var loaded: Dictionary = GameState.load_game()
	check(not loaded.is_empty(), "load_game returns a saved journey")
	check(GameState.choices[0] == 0 and GameState.choices[1] == -1, "load restores completed stops and clears later ones")
	check(GameState.current_stop == 1 and GameState.tune_hits[0], "load restores current stop and tune quality")
	check(Vector2(loaded["ferry"]).distance_to(Vector2(739.7, 1055.5)) < 0.1, "load restores ferry position")
	GameState.delete_save()


func _test_ui_overlays(main) -> void:
	main._start_new_game()
	main._enter_play_from_intro()
	check(main.mode == "PLAY" and main.game_layer.visible, "intro hands over to playable chart")
	main._open_journal()
	check(main.overlay_mode == "journal" and main.journal_card.visible and not main.board._input_enabled, "journal opens and pauses steering")
	main._close_overlay()
	check(main.overlay_mode == "" and main.board._input_enabled, "journal closes and resumes steering")
	main._open_pause()
	check(main.overlay_mode == "pause" and main.pause_card.visible, "pause opens")
	main._open_help_from_pause()
	check(main.overlay_mode == "help" and main.help_card.visible, "help opens from pause")
	main._close_overlay()
	check(main.overlay_mode == "pause", "closing help returns to pause menu")
	main._toggle_sound()
	check(GameState.sound_on == false, "sound toggle switches state")
	main._toggle_sound()
	check(GameState.sound_on == true, "sound toggle switches back")
	main._close_overlay()
	check(main.overlay_mode == "" and main.board._input_enabled, "closing pause restores steering")
	# A denied land-click toast and first interaction response.
	main._on_board_ferry_denied("Kara! Poyraz'ın suya ihtiyacı var.")
	await get_tree().process_frame
	check(main.toast_panel.visible and main.toast_label.text.begins_with("Kara!"), "denial toast surfaces feedback",
		"mode=%s vis=%s text=%s time=%.2f" % [main.mode, str(main.toast_panel.visible), main.toast_label.text, main._toast_time])
	main._return_to_title()


func _advance_until(main, target_modes: Array, max_steps: int = 20) -> bool:
	for _i in range(max_steps):
		if main.mode in target_modes:
			return true
		if main.mode == "STORY":
			main._advance_story()
		elif main.mode == "CHOICE" or main.mode == "FINALE":
			# Caller must make the choice; abort so the loop never guesses.
			return false
		else:
			break
	return main.mode in target_modes


func _complete_one_stop(main, choice: int, tune_ok: bool = true, advance_to_ending_ready: bool = false) -> bool:
	var idx: int = GameState.current_stop
	main._begin_stop(idx)
	if main.mode != "STORY":
		return false
	# Finish every line of the chapter.
	for _i in range(30):
		if main.mode != "STORY":
			break
		main._advance_story()
	if main.mode != "CHOICE":
		return false
	main._choose_option(choice)
	if main.mode != "STORY":
		return false
	for _i in range(10):
		if main.mode != "STORY":
			break
		main._advance_story()
	if main.mode != "TUNE":
		return false
	main._finish_tuning(tune_ok)
	return true


func _test_full_playthrough(main, choices: Array, final_choice: int, expected_ending: String, expected_title: String) -> void:
	GameState.delete_save()
	main._start_new_game()
	check(main.mode == "INTRO" and main.intro_layer.visible, "new journey opens on the intro")
	main._enter_play_from_intro()
	check(main.mode == "PLAY", "journey enters play after intro")
	var ok := true
	for i in range(4):
		if not _complete_one_stop(main, int(choices[i]), true):
			ok = false
			break
		if main.mode != "PLAY" or GameState.current_stop != i + 1:
			ok = false
			break
	check(ok, "chapters I–IV play from dock to dock (choices %s)" % str(choices))
	check(GameState.collected_count() == 4, "four memories recorded before Kız Kulesi")
	# Final chapter: lines -> tune -> final choice -> Nuri's reply -> ending.
	main._begin_stop(4)
	for _i in range(30):
		if main.mode != "STORY":
			break
		main._advance_story()
	check(main.mode == "TUNE", "Kız Kulesi lines lead into the final tuning")
	main._finish_tuning(true)
	check(main.mode == "FINALE", "final tuning leads into the lantern decision")
	main._choose_option(final_choice)
	check(main.mode == "STORY" and main._story_context == "final_response", "final choice gets Nuri's reply")
	for _i in range(10):
		if main.mode != "STORY":
			break
		main._advance_story()
	check(main.mode == "ENDING" and main.ending_layer.visible, "final reply opens the ending screen")
	check(GameState.ending_id == expected_ending, "ending id matches rules", "got %s, expected %s" % [GameState.ending_id, expected_ending])
	check(main.ending_title.text == expected_title, "ending title is displayed", main.ending_title.text)
	check(GameState.collected_count() == 5 and GameState.completed and not GameState.has_save(), "five memories, completed flag and cleared autosave at ending")
	await get_tree().process_frame
	await get_tree().process_frame
	check(main._play_music != null, "music player exists")
	main._return_to_title()
	check(main.mode == "TITLE" and main.title_layer.visible, "ending can return to title")


func _test_save_continue(main) -> void:
	GameState.delete_save()
	main._start_new_game()
	main._enter_play_from_intro()
	var done := _complete_one_stop(main, 0, true)
	check(done and main.mode == "PLAY" and GameState.current_stop == 1, "first chapter completes and returns to steering")
	check(GameState.has_save(), "autosave exists after first lantern")
	var saved_pos: Vector2 = main.board.get_ferry_plan_pos()
	main._return_to_title()
	check(main.mode == "TITLE", "returned to title with an autosave")
	check(not main.title_continue_btn.disabled, "Devam Et is enabled when a save exists")
	main._continue_game()
	check(main.mode == "PLAY" and GameState.current_stop == 1 and main.game_layer.visible, "Devam Et restores the next chapter")
	check(main.hud_chapter.text == String(StoryData.STOPS[1]["title"]), "HUD shows restored chapter title", main.hud_chapter.text)
	check(main.board.get_ferry_plan_pos().distance_to(saved_pos) < 0.1, "ferry position restored from autosave")
	# Opening the next chapter via the restored board should start at chapter II.
	main.board.reset_ferry(Vector2(StoryData.STOPS[1]["dock_px"][0], StoryData.STOPS[1]["dock_px"][1]))
	main._on_interact()
	check(main.mode == "STORY" and main._current_index == 1, "restored game can start chapter II")
	await get_tree().process_frame
	main._return_to_title()
