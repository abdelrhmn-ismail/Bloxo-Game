# Bloxo — Project Index

Quick reference for developers and AI agents.

## Summary
- **App:** Bloxo: Block Puzzle (`com.abdelrhmnismail.bloxo`), offline 9×9 block puzzle game for Android.
- **Engine:** Godot `4.7.2` (GDScript, Mobile renderer, portrait `1080×1920`).
- **Engine binary:** `../Games Tools/Godot_v4.7.2-stable_linux.x86_64`
- **Current release:** `1.1.0` (`version/code = 5`), live on Google Play Production (`Povami Software`).
- **Theme & Languages:** Single vibrant Cosmic Jewel theme (`gems`); 6 languages (`en`, `fr`, `de`, `es`, `it`, `ar` with RTL).
- **Developer site / AdMob repo:** `../abdelrhmn-ismail.github.io` (`app-ads.txt` + `mob-apps/bloxo/privacy-policy.html`).

## Directory Map
| Path | Purpose |
|---|---|
| `project.godot` | Godot config, autoloads, boot splash (`assets/images/splash_bg.png`), fonts |
| `export_presets.cfg` | Android debug/release presets (`version/code`, `version/name`, package id) |
| `autoload/` | Singletons: `save_data.gd`, `palette.gd`, `lang.gd`, `audio.gd` |
| `logic/` | Pure game rules & data: `board.gd`, `game_state.gd`, `shapes.gd`, `scoring.gd`, `piece_generator.gd`, `hint.gd`, `rewards.gd`, `themes.gd`, `strings.gd` |
| `scenes/` | Screens: `main.gd` (router), `splash_screen.gd`, `menu_screen.gd`, `game_screen.gd`, `background.gd` |
| `ui/` | UI components: `ui_kit.gd`, `neon_logo.gd`, `overlay_panel.gd`, `settings_panel.gd`, `pause_panel.gd`, `game_over_panel.gd`, `gift_panel.gd`, `powerup_button.gd`, `powerup_icon.gd`, `icon_button.gd`, `store_actions.gd` |
| `effects/` | Visual rendering: `cell_painter.gd` (3D faceted jewels), `clear_effect.gd`, `popup_text.gd` |
| `assets/images/` | `splash_bg.png`, `logo.png`, `store_icon.png`, `icon_foreground.png`, `icon_background.png`, `feature_graphic.png` |
| `assets/sounds/` | SFX `.wav` files + `music_gems.wav` |
| `assets/fonts/` | `Audiowide-Regular.ttf`, `RussoOne-Regular.ttf` (numbers), `Tajawal-Bold.ttf` (Arabic) |
| `addons/bloxo_android/` | Export plugin making portrait feature optional on Play |
| `tests/` | `test_runner.gd`, `smoke_test.tscn`, `features_test.tscn`, `click_theme_test.tscn` |
| `tools/` | `export_release.sh`, `make_store_screenshots.sh`, `store_shot.tscn` |
| `store/` | Play Store listing (`listing.md`), `graphics/`, `screenshots/`, `PLAY_CONSOLE_GUIDE.md` |
| `build/` | Git-ignored; always holds latest signed `bloxo-release.aab` & `bloxo-release.apk` |
| `secrets/` | Git-ignored; release keystore & password |
| `docs/` | `PROJECT.md` (this file), `CHANGELOG.md`, `privacy-policy.html` |

## Common Commands
- **Run all tests:**
  ```bash
  GODOT="../Games Tools/Godot_v4.7.2-stable_linux.x86_64"
  "$GODOT" --headless --path . -s res://tests/test_runner.gd
  "$GODOT" --headless --path . res://tests/smoke_test.tscn
  "$GODOT" --headless --path . res://tests/features_test.tscn
  "$GODOT" --headless --path . res://tests/click_theme_test.tscn
  ```
- **Build latest release (replaces old files in `build/`):**
  ```bash
  rm -rf build/* && ./tools/export_release.sh
  ```

## Release Workflow Rule
After completing any feature/visual change:
1. Run all tests and verify.
2. Bump `version/code` (and `version/name` if needed) in `export_presets.cfg`.
3. Clean `build/` and run `./tools/export_release.sh` so `build/` always contains only the latest `bloxo-release.aab` and `bloxo-release.apk`.
4. Update `docs/CHANGELOG.md`, commit, and push to `origin/main`.
