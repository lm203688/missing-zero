# The Missing Zero — Release Status

Updated: 2026-12-29 (Asia/Shanghai)

Series: Compile Errors · Volume II (second of twelve). Bundle `com.lixing.compileerrorsmissingzero`.

| Stage | Status | Evidence |
|---|---|---|
| Design + GDD | DONE | docs/GDD.md (v0.2) |
| Engine, batches, daily telexes | DONE | scripts/engine.gd, data/levels.json (90 + 366), tools/gen_levels.py |
| Rules + 366-day daily tests | DONE | tests/test_rules.gd — 3,499 checks, 0 fails |
| UI smoke (flows, feedback, ledgers, daily, settings) | DONE | tests/smoke_ui.gd — 49 checks, 0 fails |
| Captures + store frames | DONE | shots/ 12 (360×640), shots_tall/ 12 (360×780), shots_wide/ 12 (480×640); store/ 8 iPhone + 6 iPad; docs/contact_sheet.png |
| App icon | DONE | assets/icon.png 1024×1024 RGB via tools/make_icon.py; web/icon.png |
| iOS export preset | DONE | export_presets.cfg, bundle com.lixing.compileerrorsmissingzero, min iOS 16.0, project-only export |
| Pages (landing / privacy / support) | LOCAL READY | index.html, privacy.html, support.html; awaiting GitHub repo + Pages |
| Metadata + review notes draft | DONE | docs/APP_STORE_METADATA_DRAFT.md |
| GitHub repo + Pages + CI | PENDING | target repo lm203688/missing-zero |
| ASC record, metadata, screenshots, build, review | PENDING | target bundle id com.lixing.compileerrorsmissingzero |