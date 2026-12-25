class_name UiFactory
extends RefCounted

## Typography, colours and reusable controls for Son Vapur.

const FONT_DISPLAY = preload("res://assets/fonts/Marcellus-Regular.ttf")
const FONT_BODY = preload("res://assets/fonts/Barlow-Regular.ttf")
const FONT_MEDIUM = preload("res://assets/fonts/Barlow-Medium.ttf")
const FONT_SEMIBOLD = preload("res://assets/fonts/Barlow-SemiBold.ttf")
const FONT_BOLD = preload("res://assets/fonts/Barlow-Bold.ttf")
const FONT_SERIF = preload("res://assets/fonts/CrimsonText-Regular.ttf")
const FONT_SERIF_SEMIBOLD = preload("res://assets/fonts/CrimsonText-SemiBold.ttf")
const FONT_SERIF_ITALIC = preload("res://assets/fonts/CrimsonText-Italic.ttf")

const COL_BG := Color("#071321")
const COL_BG_DEEP := Color("#040b15")
const COL_PANEL := Color("#0b1b2e")
const COL_PANEL_LIGHT := Color("#10263f")
const COL_BORDER := Color("#3a4c63")
const COL_GOLD := Color("#e4b86a")
const COL_GOLD_SOFT := Color("#d4b07e")
const COL_GOLD_DIM := Color("#8b6b3f")
const COL_CREAM := Color("#f0e6d2")
const COL_MUTED := Color("#9eb0c5")
const COL_DIM := Color("#667b93")
const COL_WARM := Color("#ffb96a")
const COL_TEAL := Color("#78c8bf")
const COL_ROSE := Color("#df9878")
const COL_INK := Color("#081524")


static func rgb(hex: String, alpha: float = 1.0) -> Color:
	var c := Color(hex)
	c.a = alpha
	return c


static func stylebox(bg: Color, border: Color = Color.TRANSPARENT, width: int = 1, radius: int = 18,
		pad_h: float = 0.0, pad_v: float = 0.0, shadow: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = width
	sb.border_width_right = width
	sb.border_width_top = width
	sb.border_width_bottom = width
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 18
		sb.shadow_offset = Vector2(0, 8)
	return sb


static func panel(bg: Color = COL_PANEL, border: Color = COL_BORDER, width: int = 1, radius: int = 18,
		pad_h: float = 24.0, pad_v: float = 24.0, shadow: bool = false) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", stylebox(bg, border, width, radius, pad_h, pad_v, shadow))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func label(text: String, font: Font = FONT_BODY, size: int = 20, color: Color = COL_CREAM,
		shadow: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 1)
	return l


static func wrapped_label(text: String, font: Font = FONT_BODY, size: int = 20, color: Color = COL_CREAM,
		width: float = 400.0, line_spacing: int = 6) -> Label:
	var l := label(text, font, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	l.add_theme_constant_override("line_spacing", line_spacing)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func button(text: String, kind: String = "secondary", font_size: int = 20,
		min_size: Vector2 = Vector2(0, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", FONT_SEMIBOLD)
	b.add_theme_font_size_override("font_size", font_size)

	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	var disabled: StyleBoxFlat
	var f_normal: Color
	var f_hover: Color
	var f_pressed: Color
	var f_disabled: Color

	if kind == "primary":
		normal = stylebox(COL_GOLD, Color("#f3d596"), 1, 12, 26, 12, true)
		hover = stylebox(Color("#f3cb86"), Color("#fff0c9"), 1, 12, 26, 12, true)
		pressed = stylebox(Color("#bf914a"), Color("#f3d596"), 1, 12, 26, 12, false)
		disabled = stylebox(Color("#5c513c"), Color("#6b5d44"), 1, 12, 26, 12, false)
		f_normal = COL_INK
		f_hover = COL_INK
		f_pressed = COL_INK
		f_disabled = Color("#b7aa92")
	elif kind == "ghost":
		normal = stylebox(Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), 0, 10, 16, 8)
		hover = stylebox(Color(1, 1, 1, 0.07), Color(COL_GOLD, 0.35), 1, 10, 16, 8)
		pressed = stylebox(Color(1, 1, 1, 0.03), Color(COL_GOLD, 0.25), 1, 10, 16, 8)
		disabled = stylebox(Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), 0, 10, 16, 8)
		f_normal = COL_CREAM
		f_hover = COL_GOLD
		f_pressed = COL_GOLD_SOFT
		f_disabled = COL_DIM
	elif kind == "choice":
		normal = stylebox(Color("#10263f"), Color("#45536a"), 1, 14, 22, 16, false)
		hover = stylebox(Color("#183654"), Color(COL_GOLD), 1, 14, 22, 16, false)
		pressed = stylebox(Color("#0c2137"), Color(COL_GOLD_SOFT), 1, 14, 22, 16, false)
		disabled = stylebox(Color("#0a1727"), Color("#2a3442"), 1, 14, 22, 16, false)
		f_normal = COL_CREAM
		f_hover = Color("#fff3dc")
		f_pressed = COL_GOLD_SOFT
		f_disabled = COL_DIM
	else:
		normal = stylebox(Color("#0e2238"), Color("#5b523f"), 1, 12, 24, 12, false)
		hover = stylebox(Color("#193653"), Color(COL_GOLD), 1, 12, 24, 12, false)
		pressed = stylebox(Color("#0a1b2e"), Color(COL_GOLD_SOFT), 1, 12, 24, 12, false)
		disabled = stylebox(Color("#0a1523"), Color("#28384a"), 1, 12, 24, 12, false)
		f_normal = COL_CREAM
		f_hover = Color("#fff4df")
		f_pressed = COL_GOLD_SOFT
		f_disabled = COL_DIM

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", stylebox(Color.TRANSPARENT, Color.TRANSPARENT, 0, 12))
	b.add_theme_color_override("font_color", f_normal)
	b.add_theme_color_override("font_hover_color", f_hover)
	b.add_theme_color_override("font_pressed_color", f_pressed)
	b.add_theme_color_override("font_focus_color", f_hover)
	b.add_theme_color_override("font_disabled_color", f_disabled)
	return b


static func textured(path: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func separator(color: Color = Color(COL_GOLD, 0.32), thickness: int = 1) -> ColorRect:
	var cr := ColorRect.new()
	cr.color = color
	cr.custom_minimum_size = Vector2(1, thickness)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cr


static func hbox(separation: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func vbox(separation: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v


static func rich_text(text: String = "", font: Font = FONT_BODY, size: int = 20, color: Color = COL_CREAM,
		width: float = 400.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size.x = width
	r.add_theme_font_override("normal_font", font)
	r.add_theme_font_override("bold_font", FONT_SEMIBOLD)
	r.add_theme_font_override("italics_font", FONT_SERIF_ITALIC)
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_size_override("italics_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.add_theme_constant_override("line_separation", 6)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.text = text
	return r


static func style_flat(c: Control, bg: Color, border: Color = Color.TRANSPARENT, width: int = 1, radius: int = 14,
		pad_h: float = 16.0, pad_v: float = 12.0) -> void:
	c.add_theme_stylebox_override("panel", stylebox(bg, border, width, radius, pad_h, pad_v))
