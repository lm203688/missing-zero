extends RefCounted
## The Missing Zero — rules engine (pure functions, no scene dependencies).
##
## A puzzle is a printed list of short-written dates (YY-M-D) around the
## 1999 -> 2000 rollover. Every single-digit month or day has lost exactly one
## zero. Tapping a short field cycles its zero:
##   state 0 = still missing   (1)
##   state 1 = leading zero    (01)
##   state 2 = trailing zero   (10)  — only offered where it can be a date
## A tablet is restored when every field is two digits, every row is a real
## calendar date, consecutive rows are exactly `step` days apart and the two
## printed column totals (sum of months, sum of days) match.

const CHAPTER_COUNT := 6
const MONTH_ABBR := ["", "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]


static func is_short(disp: String) -> bool:
	return disp.length() == 1


static func states_for(disp: String, is_month: bool) -> Array:
	## Ordered cycle of states offered by one printed field.
	if not is_short(disp):
		return [0]
	var arr: Array = [0, 1]
	if is_month:
		if disp == "1":
			arr.append(2)
	else:
		if disp == "1" or disp == "2" or disp == "3":
			arr.append(2)
	return arr


static func next_state(disp: String, is_month: bool, current: int) -> int:
	var arr := states_for(disp, is_month)
	var idx := arr.find(current)
	if idx < 0:
		return int(arr[0])
	return int(arr[(idx + 1) % arr.size()])


static func state_text(disp: String, _is_month: bool, state: int) -> String:
	if not is_short(disp):
		return disp
	if state == 1:
		return "0" + disp
	if state == 2:
		return disp + "0"
	return disp


static func value_of(disp: String, is_month: bool, state: int) -> int:
	if not is_short(disp):
		return int(disp)
	if state == 0:
		return -1
	return int(state_text(disp, is_month, state))


static func full_year(yy: int) -> int:
	return 1900 + yy if yy >= 80 else 2000 + yy


static func is_leap(y: int) -> bool:
	return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


static func days_in_month(y: int, m: int) -> int:
	match m:
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			return 29 if is_leap(y) else 28
	return 0


static func is_valid_date(y: int, m: int, d: int) -> bool:
	if m < 1 or m > 12:
		return false
	if d < 1 or d > days_in_month(y, m):
		return false
	return true


static func day_serial(y: int, m: int, d: int) -> int:
	## Days since 1900-01-01 (simple, exact for the puzzle's 1998–2000 range).
	var days := 0
	for yr in range(1900, y):
		days += 366 if is_leap(yr) else 365
	for mm in range(1, m):
		days += days_in_month(y, mm)
	return days + d


static func truth_state(value: int, disp: String, is_month: bool) -> int:
	if not is_short(disp):
		return 0
	if value == int("0" + disp):
		return 1
	if value == int(disp + "0"):
		return 2
	return 0


static func initial_states(level: Dictionary) -> Array:
	var out: Array = []
	for _row in level["rows"]:
		out.append([0, 0])
	return out


static func solution_states(level: Dictionary) -> Array:
	var out: Array = []
	var rows: Array = level["rows"]
	var ans: Array = level["answer"]
	for i in range(rows.size()):
		var ms := str(rows[i][1])
		var ds := str(rows[i][2])
		var am := int(ans[i][0])
		var ad := int(ans[i][1])
		out.append([truth_state(am, ms, true), truth_state(ad, ds, false)])
	return out


static func solution_level(level: Dictionary, state: Array) -> bool:
	## True when this state equals the stored unique answer.
	var sol := solution_states(level)
	for i in range(sol.size()):
		for f in range(2):
			var disp := str(level["rows"][i][1 + f])
			if is_short(disp) and int(state[i][f]) != int(sol[i][f]):
				return false
	return true


static func hint_target(level: Dictionary, state: Array) -> Dictionary:
	## First short field whose zero is not yet in its true position.
	var sol := solution_states(level)
	var rows: Array = level["rows"]
	for i in range(rows.size()):
		for f in range(2):
			var disp := str(rows[i][1 + f])
			if is_short(disp) and int(state[i][f]) != int(sol[i][f]):
				return {"row": i, "field": f, "state": int(sol[i][f])}
	return {}


static func evaluate(level: Dictionary, state: Array) -> Dictionary:
	var rows: Array = level["rows"]
	var step := int(level["step"])
	var target_m := int(level["msum"])
	var target_d := int(level["dsum"])
	var n := rows.size()
	var missing := 0
	var invalid_row := -1
	var month_now := 0
	var day_now := 0
	var serials: Array = []
	var dates_text: Array = []
	for i in range(n):
		var yy := int(rows[i][0])
		var ms := str(rows[i][1])
		var ds := str(rows[i][2])
		var y := full_year(yy)
		var mv := value_of(ms, true, int(state[i][0]))
		var dv := value_of(ds, false, int(state[i][1]))
		if mv > 0:
			month_now += mv
		if dv > 0:
			day_now += dv
		if mv < 0 or dv < 0:
			missing += 1
			serials.append(null)
			dates_text.append("")
			continue
		if not is_valid_date(y, mv, dv):
			if invalid_row < 0:
				invalid_row = i
			serials.append(null)
			dates_text.append("%02d-%02d-%02d" % [yy, mv, dv])
			continue
		serials.append(day_serial(y, mv, dv))
		dates_text.append("%02d-%02d-%02d" % [yy, mv, dv])
	var res := {
		"solved": false, "reason": "", "missing": missing, "invalid_row": invalid_row,
		"bad_gap": -1, "bad_diff": 0, "month_sum": month_now, "day_sum": day_now,
		"target_month": target_m, "target_day": target_d, "dates": dates_text,
	}
	if missing > 0:
		res["reason"] = "missing"
		return res
	if invalid_row >= 0:
		res["reason"] = "invalid_date"
		return res
	for i in range(1, n):
		var diff: int = int(serials[i]) - int(serials[i - 1])
		if diff != step:
			res["bad_gap"] = i
			res["bad_diff"] = diff
			break
	if int(res["bad_gap"]) >= 0:
		res["reason"] = "spacing"
		return res
	if month_now != target_m or day_now != target_d:
		res["reason"] = "totals"
		return res
	res["solved"] = true
	res["reason"] = "ok"
	return res


static func date_key(date_str: String) -> String:
	## "2026-12-29" -> "12-29"
	var parts := date_str.split("-")
	if parts.size() < 3:
		return ""
	return "%02d-%02d" % [int(parts[1]), int(parts[2])]


static func long_date(date_str: String) -> String:
	## "2026-12-29" -> "29 DEC 2026"
	var p := date_str.split("-")
	if p.size() < 3:
		return date_str
	var m := clampi(int(p[1]), 1, 12)
	return "%02d %s %d" % [int(p[2]), MONTH_ABBR[m], int(p[0])]