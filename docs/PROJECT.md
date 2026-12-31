# Bloxo — Project Architecture & Developer Guide

Complete technical reference for human developers and AI agents working on **Bloxo: Block Puzzle**.

---

## 1. Overview & Identifiers
- **Game Title:** Bloxo: Block Puzzle
- **Android Package Name:** `com.abdelrhmnismail.bloxo`
- **Publisher / Studio:** Povami Software (live on Google Play Production)
- **Current Release:** `v1.5.1` (`version/code = 18`, Android `min_sdk = 24` / Android 7.0+)
- **Monetization:** Google AdMob (`Poing Studios v5.1.0` + UMP privacy consent): bottom adaptive Banner (reserved slot + protective dark divider gap below power-ups), Game Over Interstitial (min 2 games & 120s cooldown), voluntary Rewarded ads (`+1` power-up or gift; never post-loss Continue). Debug builds automatically use Google Test Unit IDs; release builds use live IDs.
- **Product Mode:** **100% Solo Offline** — single-player experience only (no leaderboards, no multiplayer, no other players shown)
- **Engine:** Godot `4.7.2-stable` (GDScript, Mobile renderer, `1080×1920` portrait viewport with `canvas_items` + `expand`)
- **Local Godot Binary:** `../Games Tools/Godot_v4.7.2-stable_linux.x86_64`
- **Developer Site & AdMob Repo:** `../abdelrhmn-ismail.github.io`
  - Hosts `https://abdelrhmn-ismail.github.io/app-ads.txt` (shared for all apps on the AdMob account)
  - Hosts `https://abdelrhmn-ismail.github.io/mob-apps/bloxo/privacy-policy.html`

---

## 2. Visual Identity & Theme System
Bloxo uses a **single unified Cosmic Jewel theme** (`id = "gems"` in `logic/themes.gd`):
- **Palette:** Deep cosmic royal-purple background (`#2D0A6E` → `#0B0224`) with feathered violet/gold nebula halos, subtle golden orbital arcs, and twinkling 4-point star sparkles (`scenes/background.gd`).
- **3D Faceted Jewels (`effects/cell_painter.gd`):** Every placed block and tray piece is rendered as a chamfered octagonal gemstone with 8 directional light/shadow bevel facets, a refracted inner crystal table, glossy sheen band, crisp rim highlights, and a 4-point star sparkle glint. All cells are cached at one base size (`base_size`) and scaled with `draw_set_transform` for smooth mobile performance.
- **Splash Loader (`scenes/splash_screen.gd`):** Full-screen compressed `assets/images/splash_bg.webp` (with lightweight `assets/images/boot_splash.png` for Godot's native PNG boot splash) plus a localized tagline and an animated golden `ProgressBar` (tap anywhere to skip).
- **Menu Logo (`ui/neon_logo.gd`):** Displays the transparent compressed crowned golden jewel emblem (`assets/images/logo.webp`) with a pop-in intro and gentle floating animation, forced LTR so it stays centered under RTL Arabic.
- **Localization & Typography (`autoload/lang.gd` + `logic/strings.gd`):** Default language is **English (`en`)** on first launch; supports 6 switchable languages (`en`, `fr`, `de`, `es`, `it`, `ar`) with full RTL layout mirroring for Arabic. Unified typography uses **`Nunito-ExtraBold.ttf`** for all Latin scripts & numbers and **`Cairo-Bold.ttf`** for Arabic fallback across the entire game.

---

## 3. Gameplay Rules & Power-Up System
- **Core Loop (`logic/board.gd`, `logic/game_state.gd`, `logic/scoring.gd`, `logic/piece_generator.gd`):**
  - 9×9 grid; 3 pieces in the tray, refilled once all 3 are placed.
  - Dragging lifts pieces `0.9` cells above the finger (`GameScreen.LIFT_CELLS`) with ghost preview and line-clear highlight.
  - Filling any full row or column clears it; multi-line clears and consecutive streaks multiply score; clearing the entire board awards a bonus.
  - **Strict Game Over:** When none of the remaining tray pieces fit on the board, the game ends immediately. **There is NO post-loss rescue or "Keep playing" option** — power-ups can only be used proactively while the game is still active.
  - **Game Feel & Feedback:** Escalating clear-chime pitch + harmonic chime on multi-line/combo clears, pulsing golden-to-fiery board border aura during `streak >= 2`, stronger star-burst jewel clear effects (`effects/clear_effect.gd`), live near-best progress bar + motivational nudge (`NEAR_BEST`), and snappy `0.8s` Game Over transition.
  - **Special `x2` Bonus Gems (`logic/board.gd`, `logic/game_state.gd`):** Newly placed blocks occasionally become radiant `x2` Bonus Gems (up to 2 on the board at once, persisted in saves). Clearing any line containing a bonus gem doubles its line-clear points (`×2`) with an `x2 BONUS!` celebration.
  - **Daily Challenge, Missions, Ranks & Stats (`logic/daily.gd`, `ui/daily_panel.gd`, `ui/stats_panel.gd`):**
    - Deterministic offline **Daily Challenge** generated from today's date (`YYYY-MM-DD`) with a symmetric pre-filled jewel board, target score (`700–1100`), monthly completion calendar, **Daily Streak** tracker, and `+1` power-up reward on win.
    - **3 Daily Missions** per day (reset automatically each local day) with live progress and claimable `+1` power-up rewards.
    - **Player Ranks** (`Bronze → Silver → Gold → Diamond → Jewel King`) based on lifetime `total_score`, plus a full **Stats** modal (`StatsPanel`) tracking games played, lines cleared, best combo, total score, daily wins, and streak.
- **Power-Ups (`logic/rewards.gd`, `ui/powerup_button.gd`, `ui/powerup_icon.gd`):**
  - Four collectible power-ups (capped at `MAX_EACH = 9` each; new players start with `1` of each):
    | Power-Up | Key | Action | Color | Play-Time Charge Interval |
    |---|---|---|---|---|
    | Undo | `undo` | Reverts the last piece placement | Sapphire (`#1E88FF`) | **10 min (`600s`)** |
    | Shuffle | `shuffle` | Replaces the current tray with 3 fresh pieces | Amethyst (`#9C3DFF`) | **15 min (`900s`)** |
    | Hammer | `hammer` | Breaks any 1 selected block on the board | Amber (`#FF7A00`) | **20 min (`1200s`)** |
    | Bomb | `bomb` | Clears a 3×3 area around the tapped cell | Ruby (`#FF2352`) | **30 min (`1800s`)** |
  - **Active Play-Time Charging:** Every power-up charges independently and simultaneously *only while actively playing* on `GameScreen` (charging pauses during overlays, Pause, Tutorial, and Game Over). Progress is saved persistently in `SaveData.powerup_charge` (saved immediately on earning `+1` or every 15s of play).
  - **Live Visual Feedback:** Each in-game `PowerupButton` is a **circular jewel orb** containing a high-gloss 3D WebP icon sprite (`power_undo/shuffle/bomb/hammer.webp`), wrapped by a **smooth glowing golden radial progress ring** sweeping clockwise from 12 o'clock, a golden count badge (`0–9`) at top-right, and a clean dark-purple pill countdown timer (`MM:SS` or `MAX`) at the bottom. Earning `+1` plays a chime, flashes the orb gold, and spawns a `+1 <Name>` pop-up.
  - **Menu Gifts:** Daily gift (once per local calendar day) and hourly random free gift (`HOURLY_SECONDS = 3600`) on `MenuScreen`.

---

## 4. Directory & File Map
| Path | Description |
|---|---|
| `project.godot` | Engine config, autoloads, viewport size, boot splash, custom font, Android export plugin |
| `export_presets.cfg` | Android debug (`Android`) and Play release (`Android Release`) export presets |
| `autoload/save_data.gd` | Atomic `user://save.json` persistence: best score, settings, saved game snapshot, `powerups`, `powerup_charge`, daily/hourly gift timestamps |
| `autoload/palette.gd` | Active theme colors & style properties loaded from `Themes.DATA["gems"]` |
| `autoload/lang.gd` | Active language (`Lang.t(key)`), RTL detection, Arabic font fallback |
| `autoload/audio.gd` | Pooled SFX playback, looping `music_gems.wav` background music, haptic vibration |
| `logic/` | Pure testable game rules: `board.gd`, `game_state.gd`, `shapes.gd`, `scoring.gd`, `piece_generator.gd`, `hint.gd`, `rewards.gd`, `themes.gd`, `strings.gd` |
| `scenes/main.gd` | Top-level router (`splash → menu → game`), CLI preview/screenshot flags (`--screen=`, `--lang=`, `--shot=`), Android Back handling |
| `scenes/splash_screen.gd` | Full-screen jewel loader splash with animated golden progress bar |
| `scenes/menu_screen.gd` | Main menu: crowned jewel logo, best score, Play/Continue, jeweled power-up medallions, free gifts, Settings gear, exit confirmation |
| `scenes/game_screen.gd` | Interactive 9×9 board, drag/drop, ghost preview, hints, 3-step tutorial, active play-time power-up charging, HUD, overlays |
| `scenes/background.gd` | Animated cosmic royal-purple galaxy background with soft halos, orbital arcs, and twinkling stars |
| `ui/` | `ui_kit.gd`, `neon_logo.gd`, `overlay_panel.gd`, `settings_panel.gd`, `pause_panel.gd`, `game_over_panel.gd`, `gift_panel.gd`, `powerup_button.gd`, `powerup_icon.gd`, `icon_button.gd`, `store_actions.gd` |
| `effects/` | `cell_painter.gd`, `clear_effect.gd`, `powerup_effect.gd` (3D animations for hammer, bomb, shuffle, undo), `popup_text.gd` |
| `assets/` | `images/` (splash, logo, icons, feature graphic), `sounds/` (SFX + `music_gems.wav`), `fonts/` |
| `addons/bloxo_android/` | Godot export plugin marking `android.hardware.screen.portrait` as `required="false"` |
| `tests/` | `test_runner.gd` (unit + 300 random games), `smoke_test.tscn`, `features_test.tscn`, `click_theme_test.tscn` |
| `tools/` | `export_release.sh` (signed AAB + APK builder), `make_store_screenshots.sh`, `store_shot.tscn` |
| `store/` | Play Store copy in 6 languages (`listing.md`), `graphics/`, `screenshots/`, `PLAY_CONSOLE_GUIDE.md` |
| `build/` | **Git-ignored.** Always holds ONLY the latest signed `bloxo-release.aab` (Google Play) and `bloxo-release.apk` (phone testing) |
| `secrets/` | **Git-ignored.** Release signing keystore (`bloxo-release.keystore`) and password (`bloxo-release.pass`) |
| `docs/` | `PROJECT.md` (this guide), `CHANGELOG.md` (dated change history), `privacy-policy.html` |

---

## 5. Mandatory Development, Testing & Release Workflow
Every completed feature, bug fix, or visual update **must** follow this exact checklist before finishing:

1. **Re-import & Run Full Godot Test Suite:**
   ```bash
   GODOT="../Games Tools/Godot_v4.7.2-stable_linux.x86_64"
   "$GODOT" --headless --path . --import   # whenever images/assets changed
   "$GODOT" --headless --path . -s res://tests/test_runner.gd
   "$GODOT" --headless --path . res://tests/smoke_test.tscn
   "$GODOT" --headless --path . res://tests/features_test.tscn
   "$GODOT" --headless --path . res://tests/click_theme_test.tscn
   ```
   - Also visually verify rendered screens (e.g., `--screen=splash`, `menu`, `game-demo`, `settings`, `gameover` with `--shot=...`) whenever UI or visuals change.
2. **Bump Release Version:**
   - Increment `version/code` (and update `version/name`) in **both** `[preset.0.options]` and `[preset.1.options]` inside `export_presets.cfg`.
3. **Rebuild Clean Release Artifacts in `build/`:**
   - Always delete old builds first so `build/` contains **only** the newest testable APK and Play-ready AAB:
   ```bash
   rm -rf build/* && ./tools/export_release.sh
   ```
   - Verify both `build/bloxo-release.aab` and `build/bloxo-release.apk` are produced and signed cleanly.
4. **Update Docs & Push to GitHub:**
   - Add a dated entry to `docs/CHANGELOG.md` (and update `docs/PROJECT.md` if architecture/rules/version changed).
   - Commit all tracked changes and `git push origin main`.
