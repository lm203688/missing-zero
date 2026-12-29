# Compile Errors: The Missing Zero — Game Design Document (M2)

Version: 0.2 · 2026-12-29 · Godot 4.8 · iPhone / iPad portrait · English only
Series: Compile Errors (Volume II), adapted from v17 *The Printer's Misplaced Zero*

## 1. One-line pitch

A millennium telex dropped one zero from every short month and day — restore the zeros so every date is real, every gap matches the printed step and both column totals agree.

## 2. Hook (30 seconds)

Batch 01 prints four dates: `00-1-15`, `00-1-17`, `00-1-19`, `00-1-21`, with `EVERY STEP +2 DAYS`. Each month is an amber `1`. Tap each one once and it becomes `01`; the sheet turns green: **RUN RESTORED.**

## 3. Core rule

- Each puzzle is a stack of dates printed short as `YY-M-D`, around the 1999 → 2000 rollover. Years `00`–`99` read as 2000–2099; years from `80` upward would read as 1900–1999.
- Every single-digit month or day has lost exactly one zero. Tapping a short field cycles its zero state:
  - `0` = still missing (`1`)
  - `1` = leading zero (`01`)
  - `2` = trailing zero (`10`) — only offered where it can form a legal month/day: months only for `1` (October); days for `1`, `2`, `3` (10, 20, 30).
- A batch is restored when every field is two digits, every row is a valid Gregorian date (leap years included; 2000 is a leap year), every neighboring gap is exactly the printed `step` days, and the sum of restored months equals `msum` while the sum of restored days equals `dsum`.
- No timer, no fail state, no lives. RESET restores the starting bare digits; HINT places one still-wrong zero in its true position and glows the field.

## 4. Content

| Ledger | Tag | Rows | Step pool (days) | Characters |
|---|---|---:|---|---|
| I · The Teller's Ledger | ledger | 4 | 1, 2, 3, 5, 7 | four rows around the year end |
| II · The Dispatch Slips | dispatch | 4 | 1, 3, 7 | four rows, weekly and short runs |
| III · The Grid Log | grid | 5 | 1, 2, 3 | five rows across month ends |
| IV · The Wire Copy | wire | 5 | 1, 3, 7, 10 | five rows with longer steps |
| V · The Prophecy | prophecy | 6 | 3, 7, 10, 11, 13 | six rows in 1999 ending on 31 December |
| VI · Midnight | midnight | 6 or 7 | 1, 3, 7, 10, 11, 13 | six or seven rows crossing 99-12-31 → 00-01-01 |

Each ledger holds fifteen batches (90 total), plus 366 daily telexes keyed by `MM-DD` (including `02-29`). `tools/gen_levels.py` (seed `20261229`) builds each puzzle and verifies that the stored answer is the unique assignment satisfying real dates, gaps and both totals. `tests/test_rules.gd` re-verifies all 90 + 366 puzzles and the rule branches.

## 5. Depth layers (M2)

- **In-run**: locate each short field among 4–7 printed rows and determine whether its zero goes before or after; later ledgers lengthen the stack, widen the step pool and cross the century rollover, where the arithmetic gap spans the leap year 2000.
- **Ledger select**: the title's CHAPTERS button opens six ledger cards. Each card shows its Roman numeral, name, rule flavour, restored count and progress bar; a completed ledger is outlined in bright green. Tapping a card opens that ledger's first un-restored batch (or its first batch once all fifteen are restored). BACK from a campaign batch returns to the ledger list.
- **Daily telex**: the title's DAILY button opens the pre-printed telex for the device's local `MM-DD` across all 366 calendar dates, identical everywhere, fully offline. A solved daily gets a green mark on the title button and is stored per date. DONE returns to the title.
- **Settings**: SOUND toggles synthesized CRT click/chime tones (saved); ERASE ALL MARKS requires a second confirming tap within four seconds and clears every restored batch and daily mark while keeping sound. The screen states the privacy posture: offline, no ads, no IAP, no tracking, no data collected.
- **Meta**: 90 batches, save of every restored batch and daily mark, "continue" resumes at the first un-restored batch.
- **Mastery**: reading dates backwards from column totals, spotting leap-year boundaries (Feb 29, 2000) and solving coupled constraints without brute force.

## 6. Visual & audio

Machine-room teal backdrop with faint terminal grid and phosphor glow; tractor-feed paper sheets with punch holes and scanlines; cream paper and dark green ink; CRT green for actions and restored states; amber for fields whose zero is still missing. Display font VT323 and terminal/body font Share Tech Mono, both bundled under the SIL Open Font License. Audio is synthesized on device (no samples): a short click for a field tap, a rising three-note chime for a restored batch; silent when SOUND is OFF.

## 7. Accessibility & layout

Every state is conveyed by words and shape as well as colour: the status line spells out how many zeros are missing or which rule failed (`ROW 2 FALLS 22 DAYS BEFORE ROW 1.`, `COLUMN TOTALS DO NOT MATCH.`); amber fields carry outlines and zero-slot dots; totals boxes carry check marks and turn red when wrong. No timing pressure. Touch targets for BACK, tabs, reset, hint, next and settings rows are at least 44 pt tall.

The 360×640 design column is centred on the device canvas: `window/stretch/aspect = expand` widens the logical viewport on iPad (4:3 → 480×640) and lengthens it on tall phones (19.5:9 → 360×780). The backdrop extends into the margins, pointer input is translated by the same offset, and the whole interface is reachable at every tested size.

## 8. Compliance posture

- Fully offline, no accounts, no analytics, no ads, no IAP. App Privacy: Data Not Collected.
- All text is English; bundled fonts are VT323 and Share Tech Mono under the SIL OFL; all other code, art, data and audio are original. Store frames use Lato (OFL) offline on the website only, not shipped in the binary.
- No violence, no real persons, no trademarks; the year-2000 telex setting is fictional flavour.
- Supply: all regions except mainland China.

## 9. M2 verification

- `tests/test_rules.gd` — 3,499 checks, 0 fails: engine unit rules (zero cycles, leap years, serials, long dates); 90 ledger batches (unique stored solution evaluates solved, initial state missing rows count, answer dates/gaps/sums, hint walk reaches solution) and 6×15 composition; 366 daily keys including 02-29 with unique solutions and ≥200 distinct row patterns; feedback branches invalid_date, spacing and totals reachable.
- `tests/smoke_ui.gd` — 49 checks, 0 fails: boot to title, data/fonts load, begin, hint counter/state, reset, fixed-field tap ignored, month 1 cycle 0→1→2→0, spacing feedback, solve batch 1 through real taps, save file contents, solved lock, next batch, invalid/totals status text, chapter select and chapter VI start, back chain, daily 2026-12-29 and leap-day daily 2028-02-29, settings sound toggle, two-tap erase, resume first unsolved, mid-game chapter counts.
- Captures: `shots/` 12 PNG at 360×640, `shots_tall/` 12 at 360×780, `shots_wide/` 12 at 480×640; `docs/contact_sheet.png`; pointer hit-mapping verified in all three layouts (`POINTER ... ok=true`).
- Store frames (`tools/make_store_shots.py`): `store/iphone-01..08.png` at 1320×2868 and `store/ipad-01..06.png` at 2064×2752.

## 10. Publishing checklist

- [x] Rules engine, generator + uniqueness verifier, 90 batches + 366 daily telexes
- [x] UI: title, ledgers, game (campaign + daily), feedback, hint glow, settings, local save, synthesized audio
- [x] Tests: rules 3,499 checks; UI 49 checks; pointer hit-test in 360×640, 360×780 and 480×640
- [x] Three capture tiers (12 each), 8 iPhone + 6 iPad store frames, contact sheet, web gallery shots
- [x] App icon (`assets/icon.png` via `tools/make_icon.py`), iOS export preset, GitHub Pages (landing / privacy / support), metadata + review-note draft
- [ ] GitHub repository `lm203688/missing-zero`, Pages live, CI workflow green
- [ ] App Store Connect record, metadata, screenshots, build 1, review submission with 2.1 notes and a review recording