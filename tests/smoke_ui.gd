extends SceneTree
## Headless UI flow test for The Missing Zero.

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _solve_with_taps() -> void:
	var sol: Array = E.solution_states(main.level)
	var rows: Array = main.level["rows"]
	for r in range(rows.size()):
		for f in range(2):
			var disp := str(rows[r][1 + f])
			if not E.is_short(disp):
				continue
			var guard := 0
			while int(main.state[r][f]) != int(sol[r][f]) and guard < 5:
				main._tap_field(r, f)
				guard += 1
			if main.solved_now:
				return


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)

	main.today_override = "2026-12-29"
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": false}, "current": 0}
	main._normalize_progress()
	main._go_title()
	await _frames(2)
	_ck(main.screen == "title", "boot to title")
	_ck(main.font_display != null and main.font_mono != null, "fonts loaded")
	_ck(main.levels.size() == 90 and main.chapters.size() == 6 and main.daily_map.size() == 366, "data loaded")

	# start batch 1
	main._on_button("begin")
	await _frames(1)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "begin starts batch 1")
	_ck(str(main.eval_now["reason"]) == "missing", "initial state missing")
	_ck(int(main.eval_now["missing"]) == 4, "batch 1 has 4 missing rows")

	# hint places one true zero
	main._on_button("hint")
	await _frames(1)
	_ck(main.hints_used == 1, "hint counter")
	_ck(main.hint_cell[0] >= 0 and main.hint_cell[1] >= 0, "hint cell recorded")
	var sol0: Array = E.solution_states(main.level)
	var hr := int(main.hint_cell[0])
	var hf := int(main.hint_cell[1])
	_ck(int(main.state[hr][hf]) == int(sol0[hr][hf]), "hint state matches unique answer")
	_ck(int(main.eval_now["missing"]) == 3, "hint reduces missing rows by 1")

	# reset
	main._on_button("reset")
	await _frames(1)
	_ck(main.hints_used == 0 and int(main.eval_now["missing"]) == 4, "reset restores initial")
	_ck(int(main.state[0][0]) == 0 and int(main.state[0][1]) == 0, "reset zeroes states")

	# cycle validation: non-short fields do nothing
	main._tap_field(0, 1)  # day 15 is fixed two-digit
	_ck(int(main.state[0][1]) == 0, "fixed field ignores taps")

	# tapping month '1' cycles 0 -> 1 -> 2 -> 0
	main._tap_field(0, 0)
	_ck(int(main.state[0][0]) == 1, "month cycle 0->1")
	main._tap_field(0, 0)
	_ck(int(main.state[0][0]) == 2, "month 1 cycle 1->2")
	main._tap_field(0, 0)
	_ck(int(main.state[0][0]) == 0, "month 1 cycle 2->0")

	# spacing feedback via wrong zero on batch 4 (day '3' -> '30')
	main._on_button("reset")
	main._start_at(3)
	for r in range(4):
		main._tap_field(r, 0)
	main._tap_field(0, 1)  # day 3 -> 03 (solution)
	main._tap_field(0, 1)  # day 3 -> 30 (valid date, breaks the printed step)
	main._tap_field(1, 1)  # day 8 -> 08 (solution)
	await _frames(1)
	_ck(str(main.eval_now["reason"]) == "spacing" and int(main.eval_now["bad_gap"]) == 1, "spacing branch triggered")
	var lines: Array = main._status_lines(main.eval_now)
	_ck(str(lines[0]).begins_with("ROW 2 FALLS"), "spacing status headline")
	_ck(str(lines[1]) == "EVERY GAP MUST BE +5 DAYS.", "spacing status detail")
	main._on_button("reset")
	main._start_at(0)

	# solve batch 1 by real taps
	_solve_with_taps()
	await _frames(2)
	_ck(main.solved_now and bool(main.eval_now["solved"]), "batch 1 solved by taps")
	_ck(main.progress["solved"].has("0"), "progress records batch 1")
	_ck(FileAccess.file_exists(main.SAVE_PATH), "save file written")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
	_ck(typeof(saved) == TYPE_DICTIONARY and saved["solved"].has("0"), "save contains solved 0")
	# tapping after solved is locked
	var locked: Array = []
	for row in main.state:
		locked.append(row.duplicate())
	main._tap_field(0, 0)
	_ck(main.state == locked and main.solved_now, "solved board locks input")

	# next goes to batch 2
	main._on_button("next")
	await _frames(1)
	_ck(not main.solved_now and main.level_index == 1 and str(main.eval_now["reason"]) == "missing", "next opens batch 2")

	# invalid_date status rendering helper
	var inv: Array = main._status_lines({"reason": "invalid_date", "invalid_row": 1})
	_ck(str(inv[0]) == "ROW 2 IS NOT A REAL DATE.", "invalid date status headline")
	var tot: Array = main._status_lines({"reason": "totals", "month_sum": 40, "target_month": 4, "day_sum": 30, "target_day": 30})
	_ck(str(tot[0]) == "COLUMN TOTALS DO NOT MATCH." and str(tot[1]) == "MONTH 40/4  ·  DAY 30/30", "totals status detail")

	# chapters screen and chapter cards
	main._on_button("chapters")
	await _frames(1)
	_ck(main.screen == "chapters", "chapters screen")
	main._on_button("chapter:5")
	await _frames(1)
	_ck(main.screen == "game" and int(main.level["chapter"]) == 5 and main.level_index == 75, "chapter VI opens its first batch")
	main._on_button("back")
	_ck(main.screen == "chapters", "back from game to chapters")
	main._on_button("back")
	_ck(main.screen == "title", "back from chapters to title")

	# daily for 2026-12-29 (uses 12-29 key)
	main._on_button("daily")
	await _frames(1)
	_ck(main.screen == "game" and main.is_daily and main.daily_date == "2026-12-29", "daily opens 2026-12-29")
	_ck(str(main.level["rows"][0][1]) == "12" and str(main.level["rows"][0][2]) == "25", "daily 12-29 content")
	_solve_with_taps()
	await _frames(2)
	_ck(main.solved_now and main.progress["daily"]["2026-12-29"], "daily solved and marked")
	main._on_button("next")
	_ck(main.screen == "title", "daily done returns to title")

	# leap day daily works too
	main.today_override = "2028-02-29"
	main._on_button("daily")
	await _frames(1)
	_ck(main.is_daily and main.daily_date == "2028-02-29", "leap-day daily opens")
	_ck(main.level["rows"].size() >= 4, "leap-day daily loads")
	main._on_button("back")
	_ck(main.screen == "title", "daily back goes to title")
	main.today_override = "2026-12-29"

	# settings: sound toggle
	main._on_button("settings")
	await _frames(1)
	_ck(main.screen == "settings", "settings screen")
	_ck(not main._sound_on(), "sound starts off in test")
	main._on_button("sound")
	_ck(main._sound_on(), "sound toggles on")
	main._on_button("sound")
	_ck(not main._sound_on(), "sound toggles off")
	_ck(main.progress["solved"].has("0"), "erase requires two taps")

	# erase: first tap arms, second tap clears
	main._on_button("erase")
	_ck(main.reset_armed_t > 0.0 and main.progress["solved"].has("0"), "erase first tap arms only")
	main._on_button("erase")
	_ck(main.progress["solved"].is_empty() and main.progress["daily"].is_empty(), "erase second tap clears progress")
	main._on_button("back")
	_ck(main.screen == "title", "settings back to title")

	# title BEGIN resumes first unsolved (0)
	main._on_button("begin")
	_ck(main.screen == "game" and main.level_index == 0, "begin resumes first unsolved")

	# finish midgame progress: mark chapters I 15, II 6, III 7, IV 3, V 1, VI 0
	for i in range(15):
		main.progress["solved"][str(i)] = true
	for i in range(15, 21):
		main.progress["solved"][str(i)] = true
	for i in range(30, 37):
		main.progress["solved"][str(i)] = true
	for i in range(45, 48):
		main.progress["solved"][str(i)] = true
	main.progress["solved"]["60"] = true
	_ck(main._chapter_solved(0) == 15 and main._chapter_solved(1) == 6 and main._chapter_solved(5) == 0, "chapter counts")
	_ck(main._first_unsolved() == 21, "first unsolved respects completion")

	# clean demo save
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": true}, "current": 0}
	main._write_save()
	await _frames(1)

	print("UI checks: ", checks, " fails: ", fails)
	if fails == 0:
		print("ALL MISSING ZERO UI TESTS PASSED")
	quit(0 if fails == 0 else 1)