extends SceneTree
## Deterministic screenshot + pointer-hit driver for The Missing Zero.
## Run with a real window, e.g.
##   MZ_SHOT_DIR=shots godot --path . --resolution 360x640 --script scripts/capture_shots.gd
## Window sizes 360x640 (portrait), 360x780 (tall) and 480x640 (tablet/wide)
## are supported; the design column centers itself on larger canvases.

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""
var pointer_ok := false


func _initialize() -> void:
	out_dir = OS.get_environment("MZ_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("MZ_SHOT_TAG")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _solve_current() -> void:
	var sol: Array = E.solution_states(main.level)
	main.state = sol
	main.eval_now = E.evaluate(main.level, sol)
	main._win_level()
	main.pulse_t = 0.0
	main.hint_pulse_t = 0.0


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2026-12-29"
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": false}, "current": 0}
	main._normalize_progress()
	main._go_title()
	main.clock_t = 1.0
	await _frames(2)
	await _shot("01_title.png")

	# first batch, fresh
	main._start_at(0)
	await _frames(2)
	await _shot("02_batch_01.png")

	# pointer path: tap the first short field through the real hit map
	await _frames(2)
	if not main.buttons.has("hint") or main.field_layout.is_empty():
		print("POINTER FAIL no layout (buttons=", main.buttons.size(), " fields=", main.field_layout.size(), ")")
	else:
		var o: Vector2 = main._offsets()
		var fr: Rect2 = main.field_layout[0]["rect"]
		var target := o + fr.position + fr.size * 0.5
		main._pointer_down(target)
		main.pulse_t = 0.0
		pointer_ok = int(main.state[int(main.field_layout[0]["row"])][int(main.field_layout[0]["field"])]) != 0
		var br: Rect2 = main.buttons["reset"]
		main._pointer_down(o + br.position + br.size * 0.5)
		print("POINTER ", tag, " ok=", pointer_ok, " state=", main.state)
	main._on_button("reset")
	await _frames(1)

	# one hint placed (keep the glow visible for the screenshot)
	main._on_button("hint")
	main.hint_pulse_t = 0.9
	main.pulse_t = 0.0
	await _frames(2)
	await _shot("03_hint_placed.png")
	main._on_button("reset")

	# restored batch 1
	_solve_current()
	await _frames(2)
	await _shot("04_batch_01_restored.png")

	# chapter III (5 rows)
	main._start_at(40)
	await _frames(2)
	await _shot("05_chapter_III.png")

	# chapter V (6 rows)
	main._start_at(67)
	await _frames(2)
	await _shot("06_chapter_V.png")

	# chapter VI midnight (7 rows)
	main._start_at(86)
	await _frames(2)
	await _shot("07_midnight_7rows.png")

	# feedback: bad zero placement breaks the printed spacing
	main._start_at(3)
	for r in range(4):
		main._tap_field(r, 0)
	main._tap_field(0, 1)
	main._tap_field(0, 1)
	main._tap_field(1, 1)
	main.pulse_t = 0.0
	main.shake_t = 0.0
	await _frames(2)
	await _shot("08_feedback_spacing.png")

	# chapters with believable mid-game marks: I 15/15, II 6/15, III 7/15, IV 3/15, V 1/15
	main.progress["solved"] = {}
	for i in range(15):
		main.progress["solved"][str(i)] = true
	for i in range(15, 21):
		main.progress["solved"][str(i)] = true
	for i in range(30, 37):
		main.progress["solved"][str(i)] = true
	for i in range(45, 48):
		main.progress["solved"][str(i)] = true
	main.progress["solved"]["60"] = true
	main._go_chapters()
	await _frames(2)
	await _shot("09_chapters.png")

	# daily telex for 29 Dec 2026
	main._start_daily()
	await _frames(2)
	await _shot("10_daily.png")
	_solve_current()
	await _frames(2)
	await _shot("11_daily_restored.png")

	# settings
	main._go_settings()
	await _frames(2)
	await _shot("12_settings.png")

	# clean demo save so the local user profile has no demo marks
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": true}, "current": 0}
	main._write_save()
	await _frames(1)
	print("CAPTURE DONE ", tag, " pointer_ok=", pointer_ok)
	quit(0 if pointer_ok else 2)