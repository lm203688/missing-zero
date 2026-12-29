extends Control
## The Missing Zero — a millennium ledger date puzzle.
## Restore the dropped zeros in a printed telex schedule so every row is a real
## date, every gap equals the printed step and both column totals agree.
## Screens: title · chapters · game (batch or daily telex) · settings.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://missing_zero_save.json"

const W := 360.0
const H := 640.0

const BG := Color("071013")
const BG2 := Color("0b181b")
const CRT := Color("6ff2b3")
const CRT_DIM := Color("3d987c")
const CRT_DARK := Color("12302b")
const PAPER := Color("e9e3ce")
const PAPER_EDGE := Color("c9c1a4")
const INK := Color("17231d")
const INK_SOFT := Color("4d5b52")
const AMBER := Color("f0b84a")
const RED := Color("e2645a")
const PANEL := Color("0f1d20")
const PANEL_HI := Color("142a2c")
const MUTED := Color("759187")

var data: Dictionary = {}
var chapters: Array = []
var levels: Array = []
var daily_map: Dictionary = {}

var font_display: Font = null
var font_mono: Font = null

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var state: Array = []
var is_daily := false
var daily_date := ""
var solved_now := false
var eval_now: Dictionary = {}
var hints_used := 0
var hint_cell: Array = [-1, -1]
var pulse_t := 0.0
var shake_t := 0.0
var hint_pulse_t := 0.0

var progress: Dictionary = {}
var today_override := ""
var reset_armed_t := 0.0
var clock_t := 0.0

var buttons: Dictionary = {}
var field_layout: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	resized.connect(queue_redraw)
	set_process(true)
	_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var d = load("res://assets/fonts/VT323-Regular.ttf")
	if d is Font:
		font_display = d
	var m = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if m is Font:
		font_mono = m


func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		chapters = data.get("chapters", [])
		levels = data.get("levels", [])
		daily_map = data.get("daily", {})


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	if typeof(progress.get("solved")) != TYPE_DICTIONARY:
		progress["solved"] = {}
	if typeof(progress.get("daily")) != TYPE_DICTIONARY:
		progress["daily"] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	if typeof(st.get("sound")) != TYPE_BOOL:
		st["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


# ------------------------------------------------------------------ navigation

func _go_title() -> void:
	screen = "title"
	solved_now = false
	reset_armed_t = 0.0
	queue_redraw()


func _go_chapters() -> void:
	screen = "chapters"
	solved_now = false
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	solved_now = false
	reset_armed_t = 0.0
	queue_redraw()


func _start_at(idx: int) -> void:
	if levels.is_empty():
		return
	is_daily = false
	level_index = clampi(idx, 0, levels.size() - 1)
	progress["current"] = level_index
	_write_save()
	level = levels[level_index]
	state = E.initial_states(level)
	_after_load()


func _start_daily() -> void:
	daily_date = _today()
	var key := E.date_key(daily_date)
	var d = daily_map.get(key, null)
	if typeof(d) != TYPE_DICTIONARY:
		# Fallback: first daily entry (never expected; all 366 keys are shipped).
		var keys := daily_map.keys()
		keys.sort()
		d = daily_map[keys[0]]
	is_daily = true
	level = d
	state = E.initial_states(level)
	_after_load()


func _after_load() -> void:
	solved_now = false
	hints_used = 0
	hint_cell = [-1, -1]
	pulse_t = 0.0
	shake_t = 0.0
	hint_pulse_t = 0.0
	eval_now = E.evaluate(level, state)
	screen = "game"
	queue_redraw()


func _process(delta: float) -> void:
	clock_t += delta
	var animating := false
	if pulse_t > 0.0:
		pulse_t = maxf(0.0, pulse_t - delta)
		animating = true
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - delta)
		animating = true
	if hint_pulse_t > 0.0:
		hint_pulse_t = maxf(0.0, hint_pulse_t - delta)
		animating = true
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
		animating = true
	if animating or screen == "title" or screen == "settings":
		queue_redraw()


# ---------------------------------------------------------------- interactions

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	pos -= _offsets()
	var hit_button := ""
	for id in buttons.keys():
		if (buttons[id] as Rect2).has_point(pos):
			hit_button = str(id)
			break
	if hit_button != "":
		_on_button(hit_button)
		return
	if screen != "game" or solved_now:
		return
	for fl in field_layout:
		if (fl["rect"] as Rect2).has_point(pos):
			_tap_field(int(fl["row"]), int(fl["field"]))
			return


func _tap_field(row: int, field: int) -> void:
	if screen != "game" or solved_now:
		return
	var rows: Array = level["rows"]
	if row < 0 or row >= rows.size():
		return
	var disp := str(rows[row][1 + field])
	if not E.is_short(disp):
		return
	var is_month := field == 0
	var cur := int(state[row][field])
	state[row][field] = E.next_state(disp, is_month, cur)
	hint_cell = [-1, -1]
	hint_pulse_t = 0.0
	pulse_t = 0.28
	eval_now = E.evaluate(level, state)
	if bool(eval_now.get("solved", false)):
		_win_level()
	else:
		_play_tone(392.0, 0.035, 0.08)
		if str(eval_now.get("reason", "")) == "invalid_date" or str(eval_now.get("reason", "")) == "spacing":
			shake_t = 0.18
	queue_redraw()


func _win_level() -> void:
	solved_now = true
	if is_daily:
		progress["daily"][daily_date] = true
	else:
		progress["solved"][str(level_index)] = true
	_write_save()
	_play_chime()
	queue_redraw()


func _on_button(id: String) -> void:
	match id:
		"begin":
			_start_at(_first_unsolved())
		"chapters":
			_go_chapters()
		"daily":
			_start_daily()
		"settings":
			_go_settings()
		"back":
			if screen == "game":
				if is_daily:
					_go_title()
				else:
					_go_chapters()
			else:
				_go_title()
		"reset":
			if screen == "game" and not solved_now:
				state = E.initial_states(level)
				hints_used = 0
				hint_cell = [-1, -1]
				hint_pulse_t = 0.0
				eval_now = E.evaluate(level, state)
				_play_tone(240.0, 0.035, 0.07)
				queue_redraw()
		"hint":
			if screen == "game" and not solved_now:
				var target := E.hint_target(level, state)
				if not target.is_empty():
					var hr := int(target["row"])
					var hf := int(target["field"])
					state[hr][hf] = int(target["state"])
					hints_used += 1
					hint_cell = [hr, hf]
					hint_pulse_t = 1.2
					eval_now = E.evaluate(level, state)
					_play_tone(660.0, 0.05, 0.09)
					if bool(eval_now.get("solved", false)):
						_win_level()
					else:
						queue_redraw()
		"next":
			if is_daily:
				_go_title()
			elif level_index + 1 < levels.size():
				_start_at(level_index + 1)
			else:
				_go_chapters()
		"sound":
			var st: Dictionary = progress["settings"]
			st["sound"] = not bool(st.get("sound", true))
			_write_save()
			if bool(st["sound"]):
				_play_tone(520.0, 0.04, 0.08)
			queue_redraw()
		"erase":
			if reset_armed_t > 0.0:
				progress["solved"] = {}
				progress["daily"] = {}
				progress["current"] = 0
				reset_armed_t = 0.0
				_write_save()
				_play_tone(180.0, 0.07, 0.09)
			else:
				reset_armed_t = 4.0
			queue_redraw()
		_:
			if id.begins_with("chapter:"):
				var ci := int(id.substr(8))
				_start_at(_first_unsolved_in_chapter(ci))


func _play_tone(freq: float, dur: float, vol: float) -> void:
	if not _sound_on():
		return
	var p := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.10
	p.stream = gen
	p.volume_db = -8.0
	add_child(p)
	p.play()
	var pb = p.get_stream_playback()
	if pb is AudioStreamGeneratorPlayback:
		var n := int(22050.0 * dur)
		for i in range(n):
			var env := 1.0 - float(i) / float(maxi(n - 1, 1))
			var v := sin(TAU * freq * float(i) / 22050.0) * vol * env
			pb.push_frame(Vector2(v, v))
	get_tree().create_timer(dur + 0.2).timeout.connect(p.queue_free)


func _play_chime() -> void:
	_play_tone(523.25, 0.10, 0.10)
	get_tree().create_timer(0.10).timeout.connect(func(): _play_tone(659.25, 0.10, 0.10))
	get_tree().create_timer(0.20).timeout.connect(func(): _play_tone(783.99, 0.16, 0.11))


func _first_unsolved() -> int:
	for i in range(levels.size()):
		if not progress["solved"].has(str(i)):
			return i
	return 0


func _chapter_levels(ci: int) -> Array:
	var out: Array = []
	for i in range(levels.size()):
		if int(levels[i].get("chapter", -1)) == ci:
			out.append(i)
	return out


func _chapter_solved(ci: int) -> int:
	var n := 0
	for i in _chapter_levels(ci):
		if progress["solved"].has(str(i)):
			n += 1
	return n


func _first_unsolved_in_chapter(ci: int) -> int:
	var idxs := _chapter_levels(ci)
	for i in idxs:
		if not progress["solved"].has(str(i)):
			return i
	if idxs.size() > 0:
		return int(idxs[0])
	return 0


# ---------------------------------------------------------------------- drawing

func _offsets() -> Vector2:
	var vw := size.x
	var vh := size.y
	if vw <= 0.0:
		vw = W
	if vh <= 0.0:
		vh = H
	return Vector2((vw - W) * 0.5, (vh - H) * 0.5)


func _draw() -> void:
	buttons.clear()
	field_layout.clear()
	var o := _offsets()
	draw_set_transform(o, 0.0, Vector2.ONE)
	_draw_crt_backdrop(o)
	match screen:
		"title":
			_draw_title()
		"chapters":
			_draw_chapters()
		"settings":
			_draw_settings()
		_:
			_draw_game()
	_draw_scanlines(o)


func _draw_crt_backdrop(o: Vector2) -> void:
	var cw := maxf(size.x, W)
	var chh := maxf(size.y, H)
	draw_rect(Rect2(-o.x, -o.y, cw, chh), BG)
	# soft phosphor glow behind the design column
	draw_circle(Vector2(180, 150), 260.0, Color(CRT, 0.035))
	draw_circle(Vector2(60, 560), 170.0, Color(CRT, 0.025))
	# faint terminal grid
	for i in range(0, 12):
		var y := 18.0 + i * 56.0
		draw_line(Vector2(-o.x, y), Vector2(cw - o.x, y), Color(CRT, 0.030), 1.0)
	for i in range(0, 9):
		var x := 20.0 + i * 40.0
		draw_line(Vector2(x, -o.y), Vector2(x, chh - o.y), Color(CRT, 0.025), 1.0)
	if o.x > 4.0:
		draw_circle(Vector2(-o.x + 10, 620), 150.0, Color(CRT, 0.028))
		draw_circle(Vector2(cw - o.x - 10, 100), 130.0, Color(CRT, 0.022))


func _draw_scanlines(o: Vector2) -> void:
	var cw := maxf(size.x, W)
	var chh := maxf(size.y, H)
	var y := -o.y
	while y < chh - o.y:
		draw_line(Vector2(-o.x, y), Vector2(cw - o.x, y), Color(0, 0, 0, 0.085), 1.0)
		y += 3.0


func _rr(r: Rect2, col: Color, radius: int = 10) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


func _ro(r: Rect2, col: Color, width: int = 2, radius: int = 10, bg: Color = Color(0, 0, 0, 0)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = col
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


func _text(font: Font, text: String, pos: Vector2, fsize: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(font, pos, text, align, width, fsize, col)


func _text_center(font: Font, text: String, cx: float, cy: float, fsize: int, col: Color) -> void:
	## Draw text centered on (cx, cy) using the font's visual box.
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var asc := font.get_ascent(fsize)
	var desc := font.get_descent(fsize)
	var baseline := cy + (asc - desc) * 0.5
	draw_string(font, Vector2(cx - tw * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


func _text_center_w(font: Font, text: String, y: float, fsize: int, col: Color, width: float = W, x: float = 0.0) -> void:
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, col)


func _text_mid(font: Font, text: String, cy: float, fsize: int, col: Color) -> void:
	_text_center(font, text, W * 0.5, cy, fsize, col)


func _text_mid_fit(font: Font, text: String, cy: float, start_size: int, col: Color, max_w: float = 340.0, min_size: int = 14) -> void:
	var fs := start_size
	while fs > min_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
		fs -= 1
	_text_mid(font, text, cy, fs, col)


func _register(id: String, r: Rect2) -> void:
	buttons[id] = r


func _draw_paper(r: Rect2, holes: bool = true) -> void:
	# drop shadow + sheet
	_rr(Rect2(r.position.x + 3, r.position.y + 4, r.size.x, r.size.y), Color(0, 0, 0, 0.38), 6)
	draw_rect(r, PAPER)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), Color(1, 1, 1, 0.35))
	_ro(r, PAPER_EDGE, 1, 4)
	if holes:
		var y := r.position.y + 16.0
		while y < r.position.y + r.size.y - 10.0:
			draw_circle(Vector2(r.position.x + 7.0, y), 2.1, BG)
			draw_circle(Vector2(r.position.x + r.size.x - 7.0, y), 2.1, BG)
			y += 18.0


func _draw_terminal_header(title: String, right_label: String, back_id: String = "back") -> void:
	# top status strip
	draw_rect(Rect2(0, 0, W, 48), Color(0, 0, 0, 0.28))
	draw_line(Vector2(0, 48), Vector2(W, 48), Color(CRT, 0.20), 1.0)
	if back_id != "":
		var br := Rect2(10, 4, 84, 44)
		_ro(br, Color(CRT, 0.55), 1, 6, Color(CRT_DARK, 0.55))
		_text_center(font_mono, "< BACK", br.position.x + br.size.x * 0.5, br.position.y + 22, 13, CRT)
		_register(back_id, br)
		_text(font_mono, title, Vector2(96, 30), 11, Color(CRT, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 164)
		if right_label != "":
			_text(font_mono, right_label, Vector2(260, 30), 9, Color(CRT_DIM, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 86)
	else:
		_text(font_mono, title, Vector2(14, 30), 12, Color(CRT, 0.92))
		if right_label != "":
			_text(font_mono, right_label, Vector2(0, 30), 11, Color(CRT_DIM, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, W - 14)


# ---------------------------------------------------------------------- title

func _draw_title() -> void:
	_draw_terminal_header("COMPILE ERRORS  ·  VOL II", "DESK 00", "")
	# title block
	_text_center_w(font_display, "THE MISSING", 104, 58, Color(CRT, 0.96))
	_text_center_w(font_display, "ZERO", 184, 118, AMBER)
	# blinking caret after the title
	if int(clock_t * 2.0) % 2 == 0:
		draw_rect(Rect2(256, 134, 10, 48), Color(AMBER, 0.9))

	# sample telex printout on tractor-feed paper
	var pr := Rect2(44, 220, 272, 164)
	_draw_paper(pr)
	_text(font_mono, "TELLER'S LEDGER  ·  TEST TELEX", Vector2(pr.position.x + 16, pr.position.y + 19), 9, INK_SOFT)
	draw_line(Vector2(pr.position.x + 16, pr.position.y + 25), Vector2(pr.position.x + pr.size.x - 16, pr.position.y + 25), Color(INK, 0.35), 1.0)
	var sample := ["99-12-3", "99-12-31", "00-1-1", "00-1-2"]
	var short_idx := [[7], [], [3, 5], [3, 5]]
	var cw20: float = font_mono.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	for i in range(sample.size()):
		var y := pr.position.y + 47 + i * 24
		var tw20: float = font_mono.get_string_size(sample[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var sx := pr.position.x + (pr.size.x - tw20) * 0.5
		_text(font_mono, sample[i], Vector2(sx, y), 20, INK)
		for idx in short_idx[i]:
			draw_line(Vector2(sx + float(idx) * cw20 + 1.0, y + 3.0), Vector2(sx + float(idx + 1) * cw20 - 1.0, y + 3.0), Color(AMBER, 0.98), 2.0)
	_text(font_mono, "EVERY STEP  +1 DAY     RESTORE THE ZEROS", Vector2(pr.position.x + 16, pr.position.y + 155), 8, INK_SOFT)

	# primary action
	var solved_count: int = progress["solved"].size()
	var begin_label := "BEGIN THE WATCH"
	if solved_count >= levels.size() and levels.size() > 0:
		begin_label = "ALL RESTORED  ·  START OVER"
	elif solved_count > 0:
		begin_label = "CONTINUE  ·  BATCH %02d" % (_first_unsolved() + 1)
	_rr(Rect2(48, 404, 264, 54), Color(CRT, 0.92), 8)
	_rr(Rect2(52, 408, 256, 6), Color(1, 1, 1, 0.16), 3)
	_text_center(font_mono, begin_label, 180, 431, 18, Color("061410"))
	_register("begin", Rect2(48, 404, 264, 54))

	# secondary terminal keys
	var tw := 92.0
	var gap := 8.0
	var sx := 38.0
	_ro(Rect2(sx, 474, tw, 44), Color(CRT, 0.42), 1, 6, Color(PANEL, 0.85))
	_text_center(font_mono, "CHAPTERS", sx + tw * 0.5, 496, 12, Color(CRT, 0.88))
	_register("chapters", Rect2(sx, 474, tw, 44))
	var dx := sx + tw + gap
	var daily_done: bool = progress["daily"].has(_today())
	_ro(Rect2(dx, 474, tw, 44), Color(AMBER, 0.75) if daily_done else Color(AMBER, 0.48), 1, 6, Color(PANEL, 0.85))
	_text_center(font_mono, "DAILY", dx + tw * 0.5, 496, 12, AMBER if not daily_done else Color(CRT, 0.92))
	if daily_done:
		draw_circle(Vector2(dx + tw - 10, 486), 3.0, CRT)
	_register("daily", Rect2(dx, 474, tw, 44))
	var ex := dx + tw + gap
	_ro(Rect2(ex, 474, tw, 44), Color(CRT, 0.32), 1, 6, Color(PANEL, 0.85))
	_text_center(font_mono, "SETTINGS", ex + tw * 0.5, 496, 12, Color(CRT, 0.76))
	_register("settings", Rect2(ex, 474, tw, 44))

	# footer strip
	draw_line(Vector2(40, 544), Vector2(320, 544), Color(CRT, 0.16), 1.0)
	_text_mid(font_mono, "90 BATCHES  ·  6 DESKS  ·  ONE DAILY TELEX", 560, 9, Color(CRT_DIM, 0.95))
	_text_mid(font_mono, "NO TIMER  ·  NO FAIL  ·  OFFLINE", 576, 9, Color(CRT_DIM, 0.80))
	var sec := 58 - (int(clock_t) % 2)
	_text_mid(font_display, "T-MINUS 00:00:%02d" % sec, 615, 26, Color(CRT, 0.55))


# ------------------------------------------------------------------- chapters

func _draw_chapters() -> void:
	_draw_terminal_header("THE SIX DESKS", "CHOOSE A LEDGER")
	_text_center_w(font_display, "SIX LEDGERS", 86, 34, Color(CRT, 0.92))
	_text_mid(font_mono, "EACH LEDGER HOLDS 15 BATCHES", 102, 10, Color(CRT_DIM, 0.95))

	for ci in range(chapters.size()):
		var ch: Dictionary = chapters[ci]
		var r := Rect2(18, 112 + ci * 82, 324, 74)
		var done := _chapter_solved(ci)
		var complete := done >= 15
		_rr(Rect2(r.position.x + 2, r.position.y + 2, r.size.x, r.size.y), Color(0, 0, 0, 0.30), 6)
		_ro(r, Color(CRT, 0.86) if complete else Color(CRT, 0.26), 1, 6, PANEL if not complete else PANEL_HI)
		# numeral block
		draw_rect(Rect2(r.position.x + 1, r.position.y + 1, 46, r.size.y - 2), Color(CRT, 0.08))
		_text_center(font_display, str(ch.get("numeral", "")), r.position.x + 24, r.position.y + 37, 36, AMBER if not complete else CRT)
		draw_line(Vector2(r.position.x + 47, r.position.y + 10), Vector2(r.position.x + 47, r.position.y + r.size.y - 10), Color(CRT, 0.20), 1.0)
		var nm := str(ch.get("name", "")).to_upper()
		_text(font_mono, nm, Vector2(r.position.x + 58, r.position.y + 25), 15, Color("d9f7e8") if not complete else CRT)
		_text(font_mono, str(ch.get("family", "")), Vector2(r.position.x + 58, r.position.y + 42), 9, Color(CRT_DIM, 0.95))
		# progress bar + count
		var bx := r.position.x + 58.0
		var by := r.position.y + 56.0
		var bw := 196.0
		draw_rect(Rect2(bx, by, bw, 4), Color(CRT, 0.14))
		if done > 0:
			draw_rect(Rect2(bx, by, bw * float(done) / 15.0, 4), Color(CRT, 0.88) if not complete else AMBER)
		_text(font_mono, "%02d/15" % done, Vector2(r.position.x + 262, r.position.y + 61), 11, Color(CRT, 0.90) if complete else Color(CRT_DIM, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 50)
		_register("chapter:%d" % ci, r)

	_text_mid(font_mono, "TAP A LEDGER TO OPEN ITS FIRST UNSOLVED BATCH", 617, 9, Color(CRT_DIM, 0.85))


# ---------------------------------------------------------------------- game

func _draw_game() -> void:
	var ch_name := ""
	var tag := ""
	if is_daily:
		ch_name = "DAILY  ·  " + E.long_date(daily_date)
		tag = "DAILY"
	else:
		var ci := int(level.get("chapter", 0))
		if ci >= 0 and ci < chapters.size():
			ch_name = "%s  ·  %s" % [str(chapters[ci].get("numeral", "")), str(chapters[ci].get("name", "")).to_upper()]
		tag = "BATCH %02d / 90" % (level_index + 1)
	_draw_terminal_header(ch_name, tag)

	# paper sheet
	var pr := Rect2(18, 54, 324, 466)
	_draw_paper(pr)
	var inner_x := pr.position.x + 18.0
	var inner_w := pr.size.x - 36.0

	# paper heading
	_text(font_mono, ("DAILY TELEX  ·  " + E.long_date(daily_date)) if is_daily else ("LEDGER %d / 15" % int(level.get("day", 0))), Vector2(inner_x, pr.position.y + 20), 10, INK_SOFT)
	var step := int(level.get("step", 1))
	_text_center(font_mono, "EVERY STEP  +%d DAY%s" % [step, "" if step == 1 else "S"], pr.position.x + pr.size.x * 0.5, pr.position.y + 44, 17, Color("0e3b2e"))
	_text_center(font_mono, "TAP AN AMBER NUMBER TO PLACE ITS ZERO", pr.position.x + pr.size.x * 0.5, pr.position.y + 62, 9, INK_SOFT)

	var rows: Array = level["rows"]
	var n := rows.size()
	var rows_top := pr.position.y + 78.0
	var areas_h := 316.0
	var row_h := minf(68.0, areas_h / float(n))
	var used_h := row_h * float(n)
	var y0 := rows_top + (areas_h - used_h) * 0.5

	var fs := 34 if n <= 5 else (30 if n == 6 else 27)
	var cw := font_mono.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pill_w := 2.0 * cw + 14.0
	var pill_h := float(fs) + 14.0
	var total_w := 4.0 * cw + 2.0 * pill_w
	# pieces: yy (2cw) | '-' cw | month pill_w | '-' cw | day pill_w
	var x_start := pr.position.x + (pr.size.x - total_w) * 0.5
	var shake_x := 0.0
	if shake_t > 0.0:
		shake_x = sin(shake_t * 72.0) * 2.4
	x_start += shake_x

	var ev := eval_now
	var bad_gap := int(ev.get("bad_gap", -1))
	var invalid_row := int(ev.get("invalid_row", -1))

	for i in range(n):
		var cy := y0 + i * row_h + row_h * 0.5
		# wireframe row number in margin
		_text(font_mono, "%02d" % (i + 1), Vector2(pr.position.x + 10, cy + 4), 9, Color(INK, 0.40))
		# row error markers
		if i == invalid_row:
			draw_circle(Vector2(pr.position.x + pr.size.x - 12, cy), 3.2, RED)
		elif bad_gap >= 0 and (i == bad_gap or i == bad_gap - 1):
			draw_circle(Vector2(pr.position.x + pr.size.x - 12, cy), 2.4, Color(AMBER, 0.9))
		# faint row separator
		if i > 0:
			var sep_y := y0 + i * row_h
			draw_line(Vector2(inner_x + 4, sep_y), Vector2(pr.position.x + pr.size.x - 16, sep_y), Color(INK, 0.10), 1.0)

		var x := x_start
		# year
		_text_center(font_mono, str(rows[i][0]), x + cw, cy, fs, INK)
		x += 2.0 * cw
		_text_center(font_mono, "-", x + cw * 0.5, cy, fs, Color(INK, 0.55))
		x += cw
		# month slot
		_draw_date_field(i, 0, Rect2(x, cy - pill_h * 0.5, pill_w, pill_h), str(rows[i][1]), fs, cy, invalid_row == i)
		x += pill_w
		_text_center(font_mono, "-", x + cw * 0.5, cy, fs, Color(INK, 0.55))
		x += cw
		# day slot
		_draw_date_field(i, 1, Rect2(x, cy - pill_h * 0.5, pill_w, pill_h), str(rows[i][2]), fs, cy, invalid_row == i)

	# footer: two column totals
	var fy := pr.position.y + 400.0
	_draw_total_box(Rect2(inner_x, fy, inner_w * 0.5 - 5, 48), "MONTH TOTAL", int(ev.get("month_sum", 0)), int(ev.get("target_month", 0)), int(ev.get("missing", 0)) == 0)
	_draw_total_box(Rect2(pr.position.x + pr.size.x - inner_w * 0.5 + 5, fy, inner_w * 0.5 - 5, 48), "DAY TOTAL", int(ev.get("day_sum", 0)), int(ev.get("target_day", 0)), int(ev.get("missing", 0)) == 0)

	# bottom console area (outside paper)
	if solved_now:
		_text_mid(font_display, "RUN RESTORED.", 548, 38, CRT)
		_text_mid(font_mono, "THE COUNTDOWN HOLDS — EVERY GAP AND TOTAL AGREES.", 568, 9, Color(CRT_DIM, 0.95))
		var label := "DONE  ·  BACK TO TITLE" if is_daily else ("NEXT BATCH  >" if level_index + 1 < levels.size() else "ALL DONE  ·  LEDGERS")
		_rr(Rect2(48, 584, 264, 44), Color(CRT, 0.92), 8)
		_text_center(font_mono, label, 180, 606, 15, Color("061410"))
		_register("next", Rect2(48, 584, 264, 44))
	else:
		var pair := _status_lines(ev)
		var s1: String = pair[0]
		var s2: String = pair[1]
		_text_mid_fit(font_display, s1, 557, 26, CRT if str(ev.get("reason", "")) == "missing" else AMBER)
		_text_mid(font_mono, s2, 575, 9, Color(CRT_DIM, 0.95))
		# terminal buttons
		_ro(Rect2(32, 584, 140, 44), Color(AMBER, 0.55), 1, 6, Color(PANEL, 0.9))
		_text_center(font_mono, "RESET", 102, 606, 14, Color(AMBER, 0.95))
		_register("reset", Rect2(32, 584, 140, 44))
		_ro(Rect2(188, 584, 140, 44), Color(CRT, 0.55), 1, 6, Color(PANEL, 0.9))
		_text_center(font_mono, "HINT  ·  PLACE ONE ZERO", 258, 606, 11, Color(CRT, 0.92))
		_register("hint", Rect2(188, 584, 140, 44))


func _draw_date_field(row: int, field: int, r: Rect2, disp: String, fs: int, cy: float, row_invalid: bool) -> void:
	var is_month := field == 0
	var st := int(state[row][field])
	if not E.is_short(disp):
		# fixed two-digit field, plain ink
		_text_center(font_mono, disp, r.position.x + r.size.x * 0.5, cy, fs, INK)
		return
	var pulsed := pulse_t > 0.0 and pulse_target_matches(row, field)
	var hinted := hint_pulse_t > 0.0 and int(hint_cell[0]) == row and int(hint_cell[1]) == field
	var outline := AMBER if st == 0 else Color(CRT_DIM, 0.9)
	var fill := Color(AMBER, 0.10) if st == 0 else Color("1f8f65")
	fill.a = 0.14 if st == 0 else 0.16
	if row_invalid and st != 0:
		outline = Color(RED, 0.9)
	if pulsed:
		outline = Color("fff0c0")
	if hinted:
		outline = Color(CRT, 0.98)
		fill = Color(CRT, 0.24)
	# subtle glow behind hinted field
	if hinted:
		_rr(Rect2(r.position.x - 4, r.position.y - 4, r.size.x + 8, r.size.y + 8), Color(CRT, 0.16), 9)
	_rr(r, fill, 6)
	_ro(r, outline, 2 if st == 0 or hinted else 1, 6)
	var txt := E.state_text(disp, is_month, st)
	_text_center(font_mono, txt, r.position.x + r.size.x * 0.5, cy, fs, Color("2b1c05") if st == 0 else Color("06251b"))
	if st == 0:
		# tiny zero-slot dots: left = leading zero, right = trailing zero when legal
		var dc := Color(AMBER, 0.95)
		draw_circle(Vector2(r.position.x + 5.0, cy), 1.7, dc)
		var opts := E.states_for(disp, is_month)
		if opts.has(2):
			draw_circle(Vector2(r.position.x + r.size.x - 5.0, cy), 1.7, dc)
	field_layout.append({"row": row, "field": field, "rect": r})


func pulse_target_matches(row: int, field: int) -> bool:
	if pulse_t <= 0.0:
		return false
	# the pulse marks whichever cell was just changed: both are acceptable if no stored target
	return true


func _draw_total_box(r: Rect2, label: String, now: int, target: int, complete: bool) -> void:
	var ok := complete and now == target
	var wrong := complete and now != target
	var col := Color("0e3b2e") if ok else (RED if wrong else INK_SOFT)
	var border := Color("2f8a66") if ok else (Color(RED, 0.75) if wrong else Color(INK, 0.25))
	_rr(r, Color(1, 1, 1, 0.20), 5)
	_ro(r, border, 1, 5)
	_text(font_mono, label, Vector2(r.position.x + 8, r.position.y + 14), 8, INK_SOFT)
	var val_txt := "%d / %d" % [now, target]
	_text(font_mono, val_txt, Vector2(r.position.x + 8, r.position.y + 39), 22, col)
	if ok:
		# tiny check mark in the corner
		draw_line(Vector2(r.position.x + r.size.x - 18, r.position.y + 30), Vector2(r.position.x + r.size.x - 13, r.position.y + 36), Color("1c8a5e"), 2.0)
		draw_line(Vector2(r.position.x + r.size.x - 13, r.position.y + 36), Vector2(r.position.x + r.size.x - 5, r.position.y + 24), Color("1c8a5e"), 2.0)


func _status_lines(ev: Dictionary) -> Array:
	var reason := str(ev.get("reason", "missing"))
	var step := int(level.get("step", 1))
	match reason:
		"missing":
			var m := int(ev.get("missing", 0))
			return ["%d ZERO%s STILL MISSING." % [m, "" if m == 1 else "S"], "TAP AN AMBER FIELD TO PLACE ITS ZERO."]
		"invalid_date":
			var ir := int(ev.get("invalid_row", 0)) + 1
			return ["ROW %d IS NOT A REAL DATE." % ir, "CHECK THE ZERO ON THAT ROW."]
		"spacing":
			var bg := int(ev.get("bad_gap", 1))
			var bd := int(ev.get("bad_diff", 0))
			if bd < 0:
				return ["ROW %d FALLS %d DAYS BEFORE ROW %d." % [bg + 1, absi(bd), bg], "EVERY GAP MUST BE +%d DAYS." % step]
			return ["GAP AFTER ROW %d IS %d DAYS." % [bg, bd], "EVERY GAP MUST BE +%d DAYS." % step]
		"totals":
			return ["COLUMN TOTALS DO NOT MATCH.", "MONTH %d/%d  ·  DAY %d/%d" % [int(ev.get("month_sum", 0)), int(ev.get("target_month", 0)), int(ev.get("day_sum", 0)), int(ev.get("target_day", 0))]]
	return ["READY.", ""]


# -------------------------------------------------------------------- settings

func _draw_settings() -> void:
	_draw_terminal_header("DESK SETTINGS", "SYSTEM")
	_text_center_w(font_display, "DESK SETTINGS", 108, 42, Color(CRT, 0.92))

	# sound row
	var sr := Rect2(24, 124, 312, 64)
	_ro(sr, Color(CRT, 0.35), 1, 6, PANEL)
	_text(font_mono, "SOUND", Vector2(40, 150), 15, Color("d9f7e8"))
	_text(font_mono, "SYNTHESIZED CRT CLICKS", Vector2(40, 169), 9, CRT_DIM)
	var on := _sound_on()
	_rr(Rect2(248, 140, 72, 32), Color(CRT, 0.90) if on else Color(CRT, 0.15), 5)
	_ro(Rect2(248, 140, 72, 32), Color(CRT, 0.75) if on else Color(CRT, 0.35), 1, 5)
	_text_center(font_mono, "ON" if on else "OFF", 284, 156, 13, Color("061410") if on else Color(CRT, 0.85))
	_register("sound", sr)

	# erase row
	var er := Rect2(24, 198, 312, 64)
	var armed := reset_armed_t > 0.0
	_ro(er, Color(RED, 0.88) if armed else Color(AMBER, 0.35), 1, 6, PANEL)
	_text(font_mono, "ERASE ALL MARKS" if not armed else "TAP AGAIN TO ERASE", Vector2(40, 224), 15, RED if armed else Color("d9f7e8"))
	_text(font_mono, "CLEARS 90 BATCHES AND DAILY MARKS", Vector2(40, 243), 9, CRT_DIM)
	_text(font_mono, "< 4s" if armed else "RESET", Vector2(248, 232), 12, RED if armed else AMBER, HORIZONTAL_ALIGNMENT_CENTER, 72)
	_register("erase", er)

	# privacy card
	var pr := Rect2(24, 278, 312, 220)
	_draw_paper(pr, false)
	_text(font_mono, "PRINTER STATEMENT  ·  PRIVACY", Vector2(pr.position.x + 16, pr.position.y + 24), 10, INK_SOFT)
	draw_line(Vector2(pr.position.x + 16, pr.position.y + 32), Vector2(pr.position.x + pr.size.x - 16, pr.position.y + 32), Color(INK, 0.30), 1.0)
	var lines := [
		"THIS TELEX STAYS ON YOUR DEVICE.",
		"OFFLINE  ·  NO ACCOUNT  ·  NO ADS",
		"NO IAP  ·  NO TRACKING  ·  NO NETWORK",
		"",
		"SAVED LOCALLY: RESTORED BATCHES,",
		"DAILY MARKS, SOUND SETTING.",
		"NO DATA IS COLLECTED OR SHARED.",
	]
	for i in range(lines.size()):
		_text(font_mono, lines[i], Vector2(pr.position.x + 16, pr.position.y + 58 + i * 19), 11, INK)
	_text(font_mono, "THE MISSING ZERO  ·  VERSION 1.0.0", Vector2(pr.position.x + 16, pr.position.y + 204), 9, INK_SOFT)
	_text_mid(font_mono, "ONE LEDGER A DAY KEEPS THE NEW YEAR AT BAY.", 620, 9, Color(CRT_DIM, 0.85))