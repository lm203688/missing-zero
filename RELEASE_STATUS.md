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
| Pages (landing / privacy / support) | DONE | index.html, privacy.html, support.html live at https://lm203688.github.io/missing-zero/ (root/privacy/support 200) |
| Metadata + review notes draft | DONE | docs/APP_STORE_METADATA_DRAFT.md |
| GitHub repo + Pages + CI | DONE | lm203688/missing-zero; Pages build 52429882530; CI run 52429884345 success |
| ASC record, metadata, screenshots, build, review | DONE | App 6853414288; metadata/category/FOUR_PLUS/$2.99/174 territories (CHN off)/privacy published; 14 screenshots COMPLETE; build 1 0ef3dcb0-43c4-4feb-a4ae-ebb59b2b6c52 VALID; review detail faf3850c-cf55-4d4d-b757-f05ab625714f (notes 3471) + review recording attachment COMPLETE; submitted 2026-12-29T03:03:22Z submission 8a71ab9d-6fc3-40c1-830e-fed16af9040c — WAITING_FOR_REVIEW |