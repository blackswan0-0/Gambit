class_name UI
extends RefCounted

const FONT = preload("res://art/ui.ttf")
const TITLE = preload("res://art/title.ttf")
const PIECES = preload("res://art/pieces.svg")
const GOLD = Color("efc681")
const TEXT = Color("f5f0df")
const DIM = Color("a7b8b8")
const PANEL = Color("1b292f")
const SOFT = Color("26373d")
const LINE = Color("37484c")
const DARK = Color("142328")

static func box(color: Color, r := 10, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(r)
	if border.a:
		style.border_color = border
		style.set_border_width_all(1)
	return style

static func place(parent: Node, child: Control, x, y, w, h):
	parent.add_child(child)
	child.position = Vector2(x,y)
	child.size = Vector2(w,h)
	if not child is BaseButton and not child is ScrollContainer:
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func panel(parent, x,y,w,h, color := PANEL, r := 12, border := Color.TRANSPARENT) -> Panel:
	var item := Panel.new()
	item.add_theme_stylebox_override("panel",box(color,r,border))
	place(parent,item,x,y,w,h)
	return item

static func label(parent, value: String, x,y,w,h, fs := 18, color := TEXT, centered := false, heading := false) -> Label:
	var item := Label.new()
	item.text = value
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered: item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_theme_font_override("font",TITLE if heading else FONT)
	item.add_theme_font_size_override("font_size",fs)
	item.add_theme_color_override("font_color",color)
	place(parent,item,x,y,w,h)
	return item

static func image(parent, texture: Texture2D, x,y,w,h, tint := Color.WHITE) -> TextureRect:
	var item := TextureRect.new()
	item.texture = texture
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.modulate = tint
	place(parent,item,x,y,w,h)
	return item

static func icon(id: String) -> Texture2D:
	return load("res://art/"+id+".svg")

static func piece(id: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = PIECES
	texture.region = Rect2(240*(absi(id)-1),0 if id > 0 else 240,240,240)
	return texture

static func paint(b: Button, accented: bool):
	var bg := GOLD if accented else SOFT
	var fg := DARK if accented else TEXT
	b.add_theme_stylebox_override("normal",box(bg,10))
	b.add_theme_stylebox_override("hover",box(bg.lightened(.1),10))
	b.add_theme_stylebox_override("pressed",box(bg.darkened(.11),10))
	b.add_theme_stylebox_override("disabled",box(SOFT.darkened(.21),10))
	if b.icon and not b.text.is_empty():
		var text_width := FONT.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
		var pad := maxf(0,(b.size.x-text_width-33)/2)
		for state in ["normal","hover","pressed","disabled"]:
			var style := b.get_theme_stylebox(state)
			style.content_margin_left = pad
			style.content_margin_right = pad
	for key in ["font_color","font_pressed_color","font_hover_color","icon_normal_color","icon_hover_color","icon_pressed_color"]:
		b.add_theme_color_override(key,fg)
	for key in ["font_disabled_color","icon_disabled_color"]:
		b.add_theme_color_override(key,Color("849291"))

static func button(parent, value, x,y,w,h, action: Callable, symbol := "", accent := false, fs := 17) -> Button:
	var item := Button.new()
	item.text = value
	item.focus_mode = Control.FOCUS_NONE
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_override("font",FONT)
	item.add_theme_font_size_override("font_size",fs)
	item.add_theme_constant_override("h_separation",9)
	item.add_theme_constant_override("icon_max_width",22)
	if symbol: item.icon = icon(symbol)
	if not value: item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(parent,item,x,y,w,h)
	paint(item,accent)
	item.pressed.connect(action)
	return item

static func clear(parent: Node):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
