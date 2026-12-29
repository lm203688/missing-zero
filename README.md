# Compile Errors: The Missing Zero

A premium, offline, English-only millennium-ledger date puzzle for iPhone and iPad, built with **Godot 4.8**.

Every short month and day dropped one zero. Tap an amber field to cycle its zero into place until every row is a real date, every gap matches the printed step and both column totals agree. Ninety batches in six ledgers, a pre-printed daily telex for every calendar date, no timer, no fail state, no ads, no IAP, no network.

## Run

```
godot --path .            # play
godot --headless --path . --script tests/test_rules.gd   # 3,499 rule + daily checks
godot --headless --path . --script tests/smoke_ui.gd     # 49 UI flow checks
```

## Capture and store frames

```
# 360x640, 360x780 and 480x640 raw captures
MZ_SHOT_DIR=$PWD/shots MZ_SHOT_TAG=std xvfb-run -a -s "-screen 0 360x640x24" \
  godot --path . --resolution 360x640 --audio-driver Dummy --script scripts/capture_shots.gd
# same command with shots_tall / 360x780 and shots_wide / 480x640
python3 tools/make_store_shots.py      # store/iphone-01..08.png (1320x2868), store/ipad-01..06.png (2064x2752)
python3 tools/make_web_shots.py        # web/shots/shot-01..08.jpg (360x640)
python3 tools/make_contact_sheet.py    # docs/contact_sheet.png
```

## Release assets

```
python3 tools/make_icon.py           # assets/icon.png 1024x1024 RGB (also copied to web/icon.png)
python3 tools/check_pages.py         # validates index.html, privacy.html, support.html, web/ bundle, store frames, export preset
```

- App icon: `assets/icon.png` — CRT monitor reading `23:59:5` with the final zero in an amber missing-zero slot.
- Pages: `index.html`, `privacy.html`, `support.html` + `web/` (Lato subset, icon, 8 gallery shots), published from `main` at https://lm203688.github.io/missing-zero/
- iOS export preset: `export_presets.cfg` — bundle `com.lixing.compileerrorsmissingzero`, team 98KA35Y747, min iOS 16.0, project-only export into `build/ios`.
- CI: `.github/workflows/ci.yml` — Godot 4.8 import, main-scene boot, rules checks, UI checks, icon, 12 captures, store frames, web shots, contact sheet, Pages validation.
- Store metadata and the Guideline 2.1 review-note draft: `docs/APP_STORE_METADATA_DRAFT.md`; stage tracker: `RELEASE_STATUS.md`.

## Layout

- `scripts/engine.gd` — zero-state rules, date arithmetic, date validity, evaluation feedback, hint target, 366-day date keys and long dates
- `scripts/main.gd` — the only scene: custom-drawn screens (title, ledgers, game for campaign/daily, settings), responsive 360×640 design column, pointer hit-testing, save, synthesized audio
- `data/levels.json` — 90 batches + 366 daily telexes; `tools/gen_levels.py` is the generator + uniqueness verifier
- `docs/GDD.md` — design document; `docs/contact_sheet.png` — 12-capture sheet; `docs/APP_STORE_METADATA_DRAFT.md` — store copy and review notes
- `shots/` — 360×640 captures; `shots_tall/` — 360×780; `shots_wide/` — 480×640; `store/` — App Store frames; `web/` — Pages fonts, icon, gallery shots; `index.html` / `privacy.html` / `support.html` — GitHub Pages site

Save file: `user://missing_zero_save.json` — restored batches, per-date daily marks, sound setting, current batch. No data leaves the device.

Bundled fonts: VT323 and Share Tech Mono under the SIL Open Font License (license texts in `assets/fonts/`). Based on the *Compile Errors* series; original code, art, level data and audio.