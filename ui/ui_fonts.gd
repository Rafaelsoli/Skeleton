class_name UIFonts
## Fontes do menu (licença OFL, arquivos em ui/fonts/):
##   Cinzel             -> títulos, números, abas (no espírito da tipografia do Hollow Knight)
##   Cormorant Garamond -> textos e descrições

static var _cache := {}


static func title(spacing: int = 2) -> Font:
	return _font("title_%d" % spacing, "res://ui/fonts/Cinzel.ttf", 500, spacing)


static func title_bold(spacing: int = 3) -> Font:
	return _font("title_b_%d" % spacing, "res://ui/fonts/Cinzel.ttf", 700, spacing)


static func body() -> Font:
	return _font("body", "res://ui/fonts/CormorantGaramond.ttf", 600, 0)


static func italic() -> Font:
	return _font("italic", "res://ui/fonts/CormorantGaramond-Italic.ttf", 500, 0)


static func _font(key: String, path: String, weight: int, spacing: int) -> Font:
	if not _cache.has(key):
		var f := FontVariation.new()
		f.base_font = load(path)
		f.variation_opentype = {"wght": weight}
		f.spacing_glyph = spacing
		_cache[key] = f
	return _cache[key]


## Label pronto (sem contorno: o menu tem fundo escuro).
static func label(font: Font, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", -1)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
