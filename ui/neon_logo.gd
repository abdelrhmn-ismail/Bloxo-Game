class_name NeonLogo
extends Control
## The Bloxo crowned jewel emblem logo (assets/images/logo.png),
## with a smooth pop-in intro and gentle floating animation.

const LOGO_PATH := "res://assets/images/logo.webp"

var _tex_rect: TextureRect
var _base_y := 0.0
var _t := 0.0


func _init(width: float = 680.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	var tex := load(LOGO_PATH) as Texture2D
	var aspect := 0.6375
	if tex != null and tex.get_width() > 0:
		aspect = float(tex.get_height()) / float(tex.get_width())
	var target_size := Vector2(width, roundf(width * aspect))
	custom_minimum_size = target_size
	size = target_size

	_tex_rect = TextureRect.new()
	_tex_rect.texture = tex
	_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_rect.pivot_offset = target_size * 0.5
	_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tex_rect)


func play_intro(duration: float = 0.7) -> void:
	_tex_rect.scale = Vector2(0.7, 0.7)
	_tex_rect.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_tex_rect, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_tex_rect, "modulate:a", 1.0, duration * 0.6)


func _process(delta: float) -> void:
	_t += delta
	if _tex_rect != null:
		_tex_rect.position.y = _base_y + sin(_t * 2.2) * 6.0
