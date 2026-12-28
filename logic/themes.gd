class_name Themes
extends RefCounted
## Visual theme definition for Bloxo (single vibrant Cosmic Jewel theme).
## Colors are hex strings ("#RRGGBB" or "#RRGGBBAA"). Keep 8 piece colors.

const ORDER := ["gems"]

const DATA := {
	"gems": {
		"name": "Gems",
		"block_style": "gems",
		"background_style": "gems",
		"glow_ui": true,
		"solid_buttons": true,
		"cell_radius": 0.14,
		"ghost_alpha": 0.48,
		"background_top": "#2D0A6E",
		"background_bottom": "#0B0224",
		"decor": "#FFD859E6",
		"board_bg": "#140636",
		"board_edge": "#FFB81C",
		"cell_empty": "#220E54",
		"cell_empty_edge": "#4A2694",
		"panel": "#1A0842",
		"panel_edge": "#FFC629",
		"button": "#1E7BFF",
		"button_primary": "#00D65B",
		"text": "#FFFFFF",
		"text_dim": "#E0D0FF",
		"accent": "#FFD700",
		"outline": "#12032E",
		"piece_colors": [
			"#FF1E4B", # Ruby Red
			"#1E7BFF", # Sapphire Blue
			"#00E05A", # Emerald Green
			"#FFB800", # Golden Topaz
			"#D91EFF", # Amethyst Magenta
			"#00D8FF", # Aquamarine Cyan
			"#FF6A00", # Fire Opal Orange
			"#FF3D9A", # Rose Tourmaline Pink
		],
	},
}

## Color fields every theme must define (used by Palette and the tests).
const COLOR_KEYS := ["background_top", "background_bottom", "decor", "board_bg",
	"board_edge", "cell_empty", "cell_empty_edge", "panel", "panel_edge", "button",
	"button_primary", "text", "text_dim", "accent", "outline"]


static func next(id: String) -> String:
	var i := ORDER.find(id)
	return ORDER[(i + 1) % ORDER.size()]
