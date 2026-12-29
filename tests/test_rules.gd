extends SceneTree
## Headless rule + data integrity tests for The Missing Zero.

const E = preload("res://scripts/engine.gd")


func _check(cond: bool, msg: String, fails_ref: Array, total_ref: Array) -> void:
	total_ref[0] += 1
	if not cond:
		print("FAIL ", msg)
		fails_ref[0] += 1


func _initialize() -> void:
	var fails := [0]
	var total := [0]
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	var chapters: Array = parsed["chapters"]
	var levels: Array = parsed["levels"]
	var daily: Dictionary = parsed["daily"]

	# engine unit checks
	_check(E.is_short("3") and not E.is_short("12"), "is_short", fails, total)
	_check(E.states_for("1", true) == [0, 1, 2], "month 1 cycle", fails, total)
	_check(E.states_for("2", true) == [0, 1], "month 2 cycle", fails, total)
	_check(E.states_for("3", false) == [0, 1, 2], "day 3 cycle", fails, total)
	_check(E.states_for("4", false) == [0, 1], "day 4 cycle", fails, total)
	_check(E.states_for("15", false) == [0], "fixed day cycle", fails, total)
	_check(E.next_state("3", false, 0) == 1, "next 0->1", fails, total)
	_check(E.next_state("3", false, 1) == 2, "next 1->2", fails, total)
	_check(E.next_state("3", false, 2) == 0, "next 2->0", fails, total)
	_check(E.next_state("4", false, 1) == 0, "next no trailing", fails, total)
	_check(E.state_text("3", false, 0) == "3" and E.state_text("3", false, 1) == "03" and E.state_text("3", false, 2) == "30", "state_text", fails, total)
	_check(E.value_of("3", false, 0) == -1 and E.value_of("3", false, 1) == 3 and E.value_of("3", false, 2) == 30, "value_of", fails, total)
	_check(E.full_year(99) == 1999 and E.full_year(0) == 2000, "full_year", fails, total)
	_check(E.is_leap(2000) and E.is_leap(2028) and not E.is_leap(1999) and not E.is_leap(1900), "is_leap", fails, total)
	_check(E.days_in_month(2000, 2) == 29 and E.days_in_month(1999, 2) == 28 and E.days_in_month(1999, 12) == 31, "days_in_month", fails, total)
	_check(E.is_valid_date(2000, 2, 29) and not E.is_valid_date(2000, 2, 30) and not E.is_valid_date(1999, 2, 29), "is_valid_date", fails, total)
	_check(E.day_serial(2000, 1, 1) - E.day_serial(1999, 12, 31) == 1, "rollover serial", fails, total)
	_check(E.day_serial(2000, 3, 1) - E.day_serial(2000, 2, 28) == 2, "leap day serial", fails, total)
	_check(E.truth_state(1, "1", true) == 1 and E.truth_state(10, "1", true) == 2 and E.truth_state(12, "12", true) == 0, "truth_state", fails, total)
	_check(E.date_key("2026-12-29") == "12-29", "date_key", fails, total)
	_check(E.long_date("2026-12-29") == "29 DEC 2026", "long_date", fails, total)

	# structure
	_check(levels.size() == 90, "90 levels", fails, total)
	_check(chapters.size() == 6, "6 chapters", fails, total)
	_check(daily.size() == 366, "366 daily keys", fails, total)
	var ch_counts := {}
	for lv in levels:
		var ci := int(lv["chapter"])
		ch_counts[ci] = int(ch_counts.get(ci, 0)) + 1
	for ci in range(6):
		_check(int(ch_counts.get(ci, 0)) == 15, "chapter %d count" % ci, fails, total)

	# every level
	var tags := {}
	for li in range(levels.size()):
		var lv: Dictionary = levels[li]
		var rows: Array = lv["rows"]
		var n := rows.size()
		_check(n >= 4 and n <= 7, "level %d row count" % li, fails, total)
		_check(int(lv["id"]) == li, "level id order %d" % li, fails, total)
		var sol: Array = E.solution_states(lv)
		var ev: Dictionary = E.evaluate(lv, sol)
		_check(bool(ev["solved"]) and str(ev["reason"]) == "ok", "level %d solution evaluates solved (%s)" % [li, str(ev["reason"])], fails, total)
		_check(E.solution_level(lv, sol), "level %d solution_level" % li, fails, total)
		var init: Array = E.initial_states(lv)
		var ev0: Dictionary = E.evaluate(lv, init)
		_check(not bool(ev0["solved"]) and str(ev0["reason"]) == "missing", "level %d initial not solved" % li, fails, total)
		var missing_expected := 0
		for i in range(n):
			if E.is_short(str(rows[i][1])) or E.is_short(str(rows[i][2])):
				missing_expected += 1
		_check(int(ev0["missing"]) == missing_expected, "level %d missing row count" % li, fails, total)
		# answer dates valid, gaps and sums
		var ans: Array = lv["answer"]
		_check(ans.size() == n, "level %d answer size" % li, fails, total)
		var serials: Array = []
		var ms := 0
		var ds := 0
		for i in range(n):
			var y := E.full_year(int(rows[i][0]))
			var m := int(ans[i][0])
			var d := int(ans[i][1])
			_check(E.is_valid_date(y, m, d), "level %d row %d answer valid" % [li, i], fails, total)
			serials.append(E.day_serial(y, m, d))
			ms += m
			ds += d
		_check(ms == int(lv["msum"]) and ds == int(lv["dsum"]), "level %d sums" % li, fails, total)
		for i in range(1, n):
			_check(int(serials[i]) - int(serials[i - 1]) == int(lv["step"]), "level %d gap %d" % [li, i], fails, total)
		# rows must have at least one short field in the printed form
		var any_short := false
		for i in range(n):
			if E.is_short(str(rows[i][1])) or E.is_short(str(rows[i][2])):
				any_short = true
		_check(any_short, "level %d has short field" % li, fails, total)
		tags[str(lv["tag"])] = int(tags.get(str(lv["tag"]), 0)) + 1
		# hint target walks toward solution
		var cur := E.initial_states(lv)
		var guard := 0
		while true:
			var ht: Dictionary = E.hint_target(lv, cur)
			if ht.is_empty():
				break
			cur[int(ht["row"])][int(ht["field"])] = int(ht["state"])
			guard += 1
			_check(guard < 20, "level %d hint terminates" % li, fails, total)
			if guard >= 20:
				break
		var ev_hint: Dictionary = E.evaluate(lv, cur)
		_check(bool(ev_hint["solved"]), "level %d hints reach solution" % li, fails, total)
		# chapter rolling day numbering 1..15 unique
		_check(int(lv["day"]) >= 1 and int(lv["day"]) <= 15, "level %d day index" % li, fails, total)

	_check(tags.size() == 6, "6 distinct chapter tags", fails, total)

	# daily entries
	var keys := daily.keys()
	keys.sort()
	_check(keys.size() == 366, "daily key count", fails, total)
	_check(daily.has("02-29"), "daily has leap day key", fails, total)
	var seen_rows := {}
	for key in keys:
		var d: Dictionary = daily[key]
		var sol: Array = E.solution_states(d)
		var ev: Dictionary = E.evaluate(d, sol)
		_check(bool(ev["solved"]), "daily %s solution solved" % key, fails, total)
		var init: Array = E.initial_states(d)
		_check(not bool(E.evaluate(d, init)["solved"]), "daily %s initial unsolved" % key, fails, total)
		var rows: Array = d["rows"]
		_check(rows.size() >= 4 and rows.size() <= 7, "daily %s row count" % key, fails, total)
		seen_rows[JSON.stringify(rows)] = true
	_check(seen_rows.size() >= 200, "daily variety (%d distinct)" % seen_rows.size(), fails, total)

	# evaluation feedback branches on level 0
	var lv0: Dictionary = levels[0]
	var st0: Array = E.initial_states(lv0)
	var sol0: Array = E.solution_states(lv0)
	var partial: Array = E.initial_states(lv0)
	partial[0] = sol0[0].duplicate()
	var evp: Dictionary = E.evaluate(lv0, partial)
	_check(str(evp["reason"]) == "missing", "partial state missing", fails, total)
	# spacing branch: all leading zeros may produce wrong gap on some level; search for one
	var found_spacing := false
	var found_invalid := false
	var found_totals := false
	for li in range(mini(levels.size(), 30)):
		var lv: Dictionary = levels[li]
		var s: Array = E.solution_states(lv)
		for i in range(s.size()):
			for f in range(2):
				var disp := str(lv["rows"][i][1 + f])
				if E.is_short(disp):
					var opts := E.states_for(disp, f == 0)
					for opt in opts:
						if int(opt) == int(s[i][f]):
							continue
						var t: Array = []
						for row in s:
							t.append(row.duplicate())
						t[i][f] = int(opt)
						var ev: Dictionary = E.evaluate(lv, t)
						var r := str(ev["reason"])
						if r == "invalid_date":
							found_invalid = true
						elif r == "spacing":
							found_spacing = true
						elif r == "totals":
							found_totals = true
		if found_spacing and found_invalid:
			break
	_check(found_invalid, "invalid_date branch reachable", fails, total)
	_check(found_spacing, "spacing branch reachable", fails, total)
	var ev_tot: Dictionary = E.evaluate(levels[10], [[2, 1], [2, 1], [2, 1], [2, 1]])
	_check(str(ev_tot["reason"]) == "totals", "totals branch reachable", fails, total)

	print("checks: ", total[0], " fails: ", fails[0])
	if fails[0] == 0:
		print("ALL MISSING ZERO RULES TESTS PASSED")
	quit(0 if fails[0] == 0 else 1)