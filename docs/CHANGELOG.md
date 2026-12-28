# Bloxo — Changelog

Concise history of completed releases and milestones.

## 2026-12-28 — v1.1.0 (versionCode 5)
- Removed legacy themes (`neon`, `candy`, `nature`) and their unused music tracks (`music_neon/candy/nature.wav`), keeping a single vibrant Cosmic Jewel theme (`gems`).
- Upgraded `CellPainter` to 3D faceted octagonal jewels with bright highlights, bevels, and star sparkles, paired with a cosmic royal-purple animated background.
- Replaced splash loader and menu logo with new high-res crowned golden jewel artwork (`splash_bg.png`, `logo.png`) and updated all app/store icons.
- Removed theme switcher from Settings and fixed RTL logo centering and button contrast.
- Set up developer site repo (`abdelrhmn-ismail.github.io`) with AdMob `app-ads.txt` and `mob-apps/bloxo/privacy-policy.html`, and linked it in Google Play Store settings.
- Built fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-16 — Google Play Production Launch
- Approved for Google Play Production access after completing the 14-day closed test; published `1.0.1` (code 4) to 100% rollout worldwide.

## 2026-12-12 — v1.0.1 (versionCode 4)
- Added Share and Rate buttons in Settings (`ui/store_actions.gd`).
- Added exit confirmation dialog when pressing Android Back on the main menu.
- Improved ASO store descriptions across all 6 languages (`store/listing.md`).

## 2026-11-20 to 2026-11-25 — v1.0.0 Closed Test (versionCodes 1–3)
- Lowered Android `min_sdk` to 24 (Android 7+) and made portrait hardware feature optional (`addons/bloxo_android/`).
- Added atomic temp-file save swaps (`autoload/save_data.gd`) and Play Store release kit (`store/`, `docs/privacy-policy.html`).

## 2026-11-12 to 2026-11-15 — Core Game Build
- Built 9×9 block puzzle engine, scoring, combos, tutorial, idle hints, power-ups (hammer, bomb, shuffle, undo), daily/hourly gifts, 6-language localization with Arabic RTL, cached cell rendering, and release export script (`tools/export_release.sh`).
