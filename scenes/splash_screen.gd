class_name SplashScreen
extends Control
## Full-screen jewel loader splash shown when the app starts. Tap to skip.

signal finished

const SPLASH_IMAGE := "res://assets/images/splash_bg.webp"
const DURATION := 2.0

var _done := false
var _bar_width := 620.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := TextureRect.new()
	bg.texture = load(SPLASH_IMAGE) as Texture2D
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Tagline + sleek golden jewel loading bar in the open cosmic space
	# between the Bloxo emblem and the bottom jewels.
	var loader_box := VBoxContainer.new()
	loader_box.anchor_left = 0.0
	loader_box.anchor_right = 1.0
	loader_box.anchor_top = 0.65
	loader_box.anchor_bottom = 0.82
	loader_box.alignment = BoxContainer.ALIGNMENT_CENTER
	loader_box.add_theme_constant_override("separation", 26)
	loader_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(loader_box)

	var tagline := UIKit.label(Lang.t("BLOCK_PUZZLE"), 44, Palette.accent)
	tagline.modulate.a = 0.0
	loader_box.add_child(tagline)

	var bar_wrap := CenterContainer.new()
	bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loader_box.add_child(bar_wrap)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(_bar_width, 32)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_style := UIKit.neon_panel_style(Color("#120430E6"), Palette.accent, 16, 0, 3, 14)
	var fill_style := UIKit.panel_style(Palette.accent, 14, 0)
	fill_style.border_width_top = 3
	fill_style.border_color = Color("#FFF4B8")
	bar.add_theme_stylebox_override("background", bg_style)
	bar.add_theme_stylebox_override("fill", fill_style)
	bar_wrap.add_child(bar)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(tagline, "modulate:a", 1.0, 0.45)
	tw.tween_property(bar, "value", 100.0, DURATION - 0.25)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_interval(0.25)
	tw.tween_callback(_finish)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
