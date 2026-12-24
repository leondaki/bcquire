extends RefCounted
class_name UiStyle
## Shared look for the menu and the game screen. Every colour is derived from
## the active ThemeDef, so a re-skin restyles all controls at once.

const RADIUS := 6
const LOGO_TEXT := "ACQUIRE"

## Secondary text: readable on the background, quieter than color_label.
static func muted(t: ThemeDef) -> Color:
	return t.color_label.lerp(t.color_background, 0.38)

static func panel_color(t: ThemeDef) -> Color:
	return t.color_background.lerp(t.color_empty, 0.55)

static func box(bg: Color, border: Color, width := 1, margin_x := 12, margin_y := 7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(RADIUS)
	s.content_margin_left = margin_x
	s.content_margin_right = margin_x
	s.content_margin_top = margin_y
	s.content_margin_bottom = margin_y
	return s

static func panel_box(t: ThemeDef, margin := 10) -> StyleBoxFlat:
	return box(panel_color(t), t.color_empty.lightened(0.12), 1, margin, margin)

## Godot Theme covering the stock controls, so buttons, fields and panels
## match without per-node overrides.
static func make_theme(t: ThemeDef) -> Theme:
	var th := Theme.new()
	var edge := t.color_empty.lightened(0.25)
	th.set_stylebox("normal", "Button", box(t.color_empty, edge))
	th.set_stylebox("hover", "Button", box(t.color_hover, t.color_label))
	th.set_stylebox("pressed", "Button", box(t.color_empty.darkened(0.2), t.color_label))
	th.set_stylebox("disabled", "Button", box(panel_color(t), t.color_empty))
	th.set_color("font_color", "Button", t.color_label)
	th.set_color("font_hover_color", "Button", t.color_label)
	th.set_color("font_pressed_color", "Button", t.color_label)
	th.set_color("font_disabled_color", "Button", Color(t.color_label, 0.35))

	th.set_stylebox("normal", "LineEdit", box(t.color_background, edge, 1, 10, 6))
	th.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, t.color_placed, 2, 10, 6))
	th.set_color("font_color", "LineEdit", t.color_label)
	th.set_color("font_placeholder_color", "LineEdit", Color(t.color_label, 0.4))
	th.set_color("caret_color", "LineEdit", t.color_label)

	th.set_stylebox("panel", "PanelContainer", panel_box(t))
	th.set_color("font_color", "Label", t.color_label)
	return th

## Fills a button with the accent colour: the main thing to do on a screen.
static func make_primary(b: Button, t: ThemeDef) -> void:
	var c := t.color_placed
	b.add_theme_stylebox_override("normal", box(c, c))
	b.add_theme_stylebox_override("hover", box(c.lightened(0.15), c.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", box(c.darkened(0.15), c.darkened(0.15)))
	var fg := text_on(c, t)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)

## Black or the theme's label colour, whichever reads better on `bg`.
static func text_on(bg: Color, t: ThemeDef) -> Color:
	return Color.BLACK if bg.get_luminance() > 0.5 else t.color_label

static func section_label(text: String, t: ThemeDef) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", muted(t))
	return l

## The title spelled in board tiles, one letter per chain colour.
static func make_logo(t: ThemeDef, tile_px: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", maxi(2, tile_px / 14))
	for i in LOGO_TEXT.length():
		var col := t.chain_color(i % AcqEnums.CHAIN_COUNT)
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(tile_px, tile_px)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile.add_theme_stylebox_override("panel", box(col, col.lightened(0.25), 1, 0, 0))
		var l := Label.new()
		l.text = LOGO_TEXT[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", int(tile_px * 0.55))
		l.add_theme_color_override("font_color", text_on(col, t))
		tile.add_child(l)
		row.add_child(tile)
	return row

## Sizes in this project are in points. Phones and browsers report physical
## pixels, so scale up to match the screen's density (but keep at least 360
## points across). Desktop windows stay 1:1.
static func apply_screen_scale(win: Window) -> void:
	win.min_size = Vector2i(360, 360)
	var density := 1.0
	if OS.has_feature("mobile"):
		density = DisplayServer.screen_get_dpi() / 160.0
	elif OS.has_feature("web"):
		density = DisplayServer.screen_get_scale()
	var short_side := float(mini(win.size.x, win.size.y))
	win.content_scale_factor = maxf(1.0, minf(density, short_side / 360.0))

## Space to leave for notches and rounded corners: position holds the left and
## top insets, size the right and bottom ones. Zero away from phones.
static func safe_insets(win: Window) -> Rect2:
	if not OS.has_feature("mobile"):
		return Rect2()
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var full := Vector2(DisplayServer.screen_get_size())
	return Rect2(safe.position / win.content_scale_factor, (full - safe.end) / win.content_scale_factor)
