# Bloxo — Changelog

Chronological log of all completed releases, features, and visual updates.

---

## 2026-12-31 — v1.5.1 (versionCode 18)
- **CRITICAL HOTFIX — Fixed Startup Parse Error in `scenes/game_screen.gd`:**
  - Removed duplicate `_refresh_hud_mode` paste fragments left in `v1.5.0` that caused a GDScript parser error preventing `GameScreen` / `main.gd` from loading on launch.
  - Verified `--check-only` parse across **every** `.gd` file in the game, verified `scenes/main.tscn` renders Splash → Menu → GameScreen cleanly, passed all 4 Godot tests, and rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-30 — v1.5.0 (versionCode 17)
- **Google AdMob Integration (`addons/admob/`, `autoload/ads.gd`):**
  - Installed **Poing Studios Godot AdMob Plugin v5.1.0** with prebuilt Android `ads` binaries matched to Godot `4.7.2.stable`, plus UMP GDPR/UK privacy consent flow (`Privacy` button shown in Settings when required).
  - **Bottom Adaptive Banner (`scenes/game_screen.gd`):** Reserved a dedicated dark-purple slot + `36px` protective gap + divider line under the lifted power-up bar on `GameScreen` (zero board jumping, zero accidental taps on power-ups).
  - **Interstitial Ads (`scenes/game_screen.gd`):** Shown only on natural `Game Over` transitions (`Play Again` / `Home`), gated by `INTERSTITIAL_MIN_GAMES = 2` and `INTERSTITIAL_COOLDOWN_SEC = 120`.
  - **Voluntary Rewarded Ads (`scenes/game_screen.gd`, `scenes/menu_screen.gd`, `ui/powerup_button.gd`):** Optional `+1` power-up when tapping an empty (`0`) orb (with a crisp green play badge when ready) and optional `+1` random gift on the Menu while the hourly gift cools down — **no post-loss Continue**.
  - Automatic Google official **Test Unit IDs** in debug builds and live AdMob IDs in signed release builds; full audio pause/resume around full-screen ads (`autoload/audio.gd`); graceful offline fallback.
- Enabled `INTERNET` and `ACCESS_NETWORK_STATE` permissions in `export_presets.cfg`, excluded unused plugin C#/docs/skills folders from exports, and updated `docs/privacy-policy.html` + `store/listing.md` (removed "No ads" claims in all 6 languages) + `logic/strings.gd`.
- Rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-29 — v1.4.4 (versionCode 16)
- **Full 19-State Visual, RTL & Performance Audit Fixes:**
  - **Aim Highlight Redraw Fix (`scenes/game_screen.gd`):** Added `aim_mode` to `_top_key()` and `state.streak >= 2` to `_board_key()` so cancelling Hammer/Bomb aim immediately clears `top_layer` highlights and streak resets always clear `aura_layer`; made `_draw_aim` pulse minimum alpha clearer (`0.14..0.28`).
  - **Debounced Android Save I/O & Pre-Warmed Audio (`autoload/save_data.gd`, `autoload/audio.gd`):** Added `SaveData.write_soon(0.3)` (with instant flush on `NOTIFICATION_APPLICATION_PAUSED`, `FOCUS_OUT`, and exit) so dropping/clearing blocks never hitches on mobile flash storage, and pre-loaded all short SFX streams at startup.
  - **Menu Per-Frame Throttling & Responsive Corner Layout (`scenes/menu_screen.gd`):** Throttled `_refresh_gift_button()` from 60 FPS string formatting to 1 Hz, and connected `size_changed` for the Gear and Trophy corner buttons.
  - **Arabic RTL Alignment Polish (`scenes/game_screen.gd`, `ui/daily_panel.gd`, `ui/stats_panel.gd`):** Fixed Godot RTL auto-mirroring double-inversion so `best_label`, Daily Mission titles/progress (`1 / 2`, `+1`), and Stats rows align cleanly to the right margin in Arabic.
  - **High-Contrast Button Polish (`scenes/game_screen.gd`, `ui/pause_panel.gd`, `ui/overlay_panel.gd`, `scenes/menu_screen.gd`, `ui/settings_panel.gd`):** Replaced pale `Palette.text_dim` button backgrounds on Tutorial `Skip` and Pause `Gear` with royal purple (`#6C35DE`) and deepened `Free Gift` / `Rate` gold to `#F09800` for crisp white text contrast.
- Added `tools/visual_audit.tscn` + `tools/visual_audit.gd` (19 rendered game/UI states across EN, AR, DE), passed all 4 Godot test suites (`810 passed, 0 failed`), and rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-29 — v1.4.3 (versionCode 15)
- **Fixed Yellow Tint Over Board During Combo Streaks (`scenes/game_screen.gd`):**
  - Moved `aura_layer` behind `board_layer` (with `draw_center = false`) so the golden/fiery combo-streak glow radiates strictly around the outer edge of the board without tinting the jewels inside, while moving `_draw_aim` to `top_layer`.
- Verified all 4 Godot tests and rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-29 — v1.4.2 (versionCode 14)
- **Major Android Performance & Smoothness Optimization:**
  - **Pre-Baked 3D Jewel Textures (`effects/cell_painter.gd`, `assets/images/gems/gem_0..7.webp`):** Baked all 8 faceted 3D jewel colors into crisp `160×160` WebP sprites (~30 KB total), reducing every cell from 18 vector polygons/polylines + 16 heap allocations down to **1 single texture draw call** with zero allocations.
  - **Single-Quad Cosmic Background (`scenes/background.gd`, `assets/images/cosmic_bg.webp`):** Baked the static royal-purple nebula gradient, 20 feathered halos, and orbital rings into one `540×960` WebP texture (9.5 KB) — eliminating 21× full-screen GPU overdraw every frame — and throttled lightweight star twinkles to 20 FPS.
  - **Zero-Redraw Streak Aura & Score HUD (`scenes/game_screen.gd`):** Moved the pulsing combo-streak border aura and aim highlight to a dedicated lightweight `aura_layer` (reusing a single cached `StyleBoxFlat` at 25 FPS) so the 81-cell board no longer redraws every frame during streaks; stopped re-assigning `score_label.text` every frame when the score hasn't changed.
  - **Lighter Clear Effects & Power-Up Buttons (`effects/clear_effect.gd`, `ui/powerup_button.gd`):** Eliminated `CellPainter` cache thrashing during clears and landing pulses via texture brighten modulate; replaced per-spark polygon allocations with fast rects; cached power-up timer pill `StyleBoxFlat` instances.
- Added `tools/bake_assets.tscn` + `tools/bake_assets.gd`, verified all 4 test suites (`810 passed, 0 failed`), and rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.4.1 (versionCode 13)
- **HUD Vertical Spacing Polish (`scenes/game_screen.gd`):**
  - Rebalanced vertical headroom above the 9×9 board (`board_origin.y`, `score_label`, `best_bar`, `near_best_label`, and `tutorial_label`) so the score digits, golden progress bar, motivational near-best message, and power-up banners never overlap or crowd the board border in both English and Arabic.
  - Updated `tools/store_shot.gd` to refresh `best_bar` / `near_best_label` on custom-score screenshots and refreshed `store/screenshots/03-gameplay.png`.
- Documented strict **100% Solo Offline** scope (no leaderboards or social competition) in `docs/PROJECT.md`.
- Rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.4.0 (versionCode 12)
- **Daily Challenge, Calendar, Streak & Daily Missions (`logic/daily.gd`, `ui/daily_panel.gd`):**
  - Added a 100% offline deterministic **Daily Challenge** with a unique pre-filled jewel board and target score every day, monthly completion calendar, **Daily Streak** tracking, and `+1` power-up reward on completion.
  - Added **3 Daily Missions** per day with live progress tracking and claimable `+1` power-up rewards.
- **Special `x2` Bonus Gems (`logic/board.gd`, `logic/game_state.gd`, `scenes/game_screen.gd`):**
  - Placed jewels can become radiant golden `x2` Bonus Gems (persisted across saves); clearing a line containing one doubles clear points (`×2`) with a golden `x2 BONUS!` pop-up.
- **Player Ranks & Lifetime Stats (`ui/stats_panel.gd`, `autoload/save_data.gd`):**
  - Added 5 lifetime ranks (`Bronze`, `Silver`, `Gold`, `Diamond`, `Jewel King`) displayed on the Menu and in a dedicated **Stats** modal (trophy icon button) with progress bar and lifetime counters.
- **Fresh Play Store Screenshots (`store/screenshots/`):**
  - Regenerated all 8 `1080×1920` Google Play screenshots showcasing the new Cosmic Jewel theme, `x2` Bonus Gems, circular power-up orbs, Daily Challenge, Stats, and Settings.
- Added unit tests (`810 passed, 0 failed`) and rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.3.2 (versionCode 11)
- Set **English (`en`)** as the default language on first launch (`autoload/lang.gd`); players can still switch to any of the 6 languages in Settings.
- Improved vertical spacing between the score, near-best progress bar, motivational message, and board top edge (`scenes/game_screen.gd`).
- Rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.3.1 (versionCode 10)
- **Dedicated 3D Power-Up Animations (`effects/powerup_effect.gd`):**
  - **Hammer:** 3D golden jewel hammer flies in, winds back, and smashes down onto the target block with a synchronized golden shockwave, radial star sparks, sound, and camera shake.
  - **Bomb:** 3D ruby bomb arcs onto the 3×3 target zone, swells with a sparking fuse and pulsing danger ring, then detonates into a multi-layered fiery explosion, double shockwaves, heavy shake, and radial block shatter.
  - **Shuffle:** 3D amethyst arrows spin rapidly over the tray inside swirling vortex rings with purple/gold stardust.
  - **Undo:** 3D sapphire arrow sweeps counterclockwise across the board with an icy-blue time-rewind ripple ring.
- Added automated test coverage for all 4 power-up animations in `tests/features_test.gd` and rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.3.0 (versionCode 9)
- **Circular Jewel Power-Up Orbs & Radial Progress Rings:**
  - Replaced rectangular power-up boxes with sleek **circular jewel orbs** (`ui/powerup_button.gd`) wrapped by a smooth glowing golden radial progress ring sweeping clockwise from 12 o'clock, a golden top-right count badge, and a clean pill countdown timer at the bottom.
  - Added 4 cohesive 3D glossy jewel power-up icon sprites (`assets/images/power_undo/shuffle/bomb/hammer.webp`) used across both the in-game power-up bar and the Menu/Gift medallions (`ui/powerup_icon.gd`).
  - Styled the Menu Settings gear button in matching royal jewel purple.
- **Unified Typography (`Nunito` + `Cairo`):**
  - Replaced `Audiowide`, `RussoOne`, and `Tajawal` across the entire game with **`Nunito-ExtraBold.ttf`** (English, French, German, Spanish, Italian, and numbers) and **`Cairo-Bold.ttf`** (Arabic).
  - Removed unused legacy font files and rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.2.2 (versionCode 8)
- Replaced text labels on Settings audio/haptics toggles (`Sound`, `Music`, `Vibration`) with clean vector icon-only buttons (`IconButton` + `PowerupIcon.draw_icon`), showing a dimmed state with a red diagonal slash when muted.
- Rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.2.1 (versionCode 7)
- **Game Feel & Juice:**
  - Escalating clear chime pitch across consecutive combos and multi-line clears, plus a layered celebratory chime on 2+ line clears and 3+ streaks.
  - Pulsing golden-to-fiery outer aura on the board border during active combo streaks (`streak >= 2`).
  - Upgraded `ClearEffect` with star-shaped jewel sparkles, golden shards, and an expanding crystal flash ring on multi-line / combo clears.
  - Added a live near-best progress bar under the score with a localized motivational nudge (`NEAR_BEST` in all 6 languages) when approaching the player's best score.
  - Faster Game Over transition (`0.8s` instead of `1.7s`) for instant replay flow.
- **App Size Optimization:**
  - Converted heavy in-game artwork to WebP (`splash_bg.webp` 2.45 MB → 213 KB, `logo.webp` 603 KB → 98 KB) with a lightweight `boot_splash.png` (161 KB) for Godot's native startup splash.
  - Excluded store-only graphics (`feature_graphic.png`, `store_icon.png`) from Android export presets.
  - Rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.2.0 (versionCode 6)
- **Active Play-Time Power-Up Charging:**
  - Power-ups now charge automatically based on active in-game play time, scaled by importance: **Undo** (`10 min`), **Shuffle** (`15 min`), **Hammer** (`20 min`), **Bomb** (`30 min`).
  - Charge progress persists across sessions in `SaveData.powerup_charge` (`user://save.json`) and pauses automatically during Pause, Tutorial, overlays, and Game Over.
  - Earning `+1` plays a celebratory chime, flashes the power-up button gold, and shows a `+1 <PowerUp>` pop-up.
- **Redesigned Power-Up Visuals:**
  - Upgraded `PowerupButton` with distinct jewel colors per power-up, 3D beveled cards, golden count badges, a live animated charging progress bar, and a real-time `MM:SS` countdown timer (or `MAX` at cap `9`).
  - Upgraded `PowerupIcon` on the Menu and Gift panels with jeweled circular medallions and shaded multi-tone icons.
- **Strict Game Over (No Post-Loss Rescue):**
  - Removed the "Keep playing" / rescue option from `GameOverPanel` and `GameScreen`. Once no moves remain, the game ends immediately and power-ups can no longer be used after losing.
- **Tests & Docs:**
  - Added unit and integration tests for play-time charging intervals, carry-over remainders, `MAX_EACH` cap, live button timers, and no-rescue Game Over (`604 passed, 0 failed` + `smoke_test` + `features_test` + `click_theme_test`).
  - Expanded `docs/PROJECT.md` and `docs/CHANGELOG.md` with full architecture, power-up mechanics, and mandatory build/test/push workflow rules.
  - Rebuilt fresh signed `build/bloxo-release.aab` and `build/bloxo-release.apk`.

## 2026-12-28 — v1.1.0 (versionCode 5)
- Removed legacy themes (`neon`, `candy`, `nature`) and their unused music tracks (`music_neon/candy/nature.wav`), keeping a single vibrant Cosmic Jewel theme (`gems`).
- Upgraded `CellPainter` to 3D faceted octagonal jewels with 8 directional bevel facets, refracted inner crystal tables, and star sparkle glints, paired with an animated cosmic royal-purple galaxy background.
- Replaced splash loader and menu logo with new high-res crowned golden jewel artwork (`splash_bg.png`, `logo.png`) and updated all app/store icons and feature graphics.
- Removed the theme switcher from Settings and fixed RTL logo centering and button contrast.
- Set up developer site repo (`abdelrhmn-ismail.github.io`) with AdMob `app-ads.txt` and `mob-apps/bloxo/privacy-policy.html`, and linked it in Google Play Store settings.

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
- Built 9×9 block puzzle engine, scoring, combos, tutorial, idle hints, power-ups (hammer, bomb, shuffle, undo), daily/hourly gifts, 6-language localization with Arabic RTL, cached cell rendering, and signed release export script (`tools/export_release.sh`).
