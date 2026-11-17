extends RefCounted
## Ferramentas de desenho compartilhadas por todas as telas.
##
## Todo o visual do jogo é desenhado por código (formas 2D vetoriais).
## Este arquivo concentra fontes, painéis, barras, teclas e ícones para que
## HUD, cenário e menus tenham a mesma identidade.

const Pal = preload("res://scripts/palette.gd")

static var font_title: Font   # Orbitron: títulos e rótulos
static var font_body: Font    # Rajdhani Medium: textos corridos
static var font_bold: Font    # Rajdhani SemiBold: destaques
static var _boxes: Dictionary = {}


static func setup() -> void:
	if font_title != null:
		return
	font_title = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/Orbitron.ttf"):
		var variation: FontVariation = FontVariation.new()
		variation.base_font = load("res://assets/fonts/Orbitron.ttf")
		var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
		variation.variation_opentype = {tag: 700}
		font_title = variation
	if ResourceLoader.exists("res://assets/fonts/Rajdhani-Medium.ttf"):
		font_body = load("res://assets/fonts/Rajdhani-Medium.ttf")
	if ResourceLoader.exists("res://assets/fonts/Rajdhani-SemiBold.ttf"):
		font_bold = load("res://assets/fonts/Rajdhani-SemiBold.ttf")


static func release() -> void:
	## Solta fontes e estilos ao fechar o jogo.
	font_title = null
	font_body = null
	font_bold = null
	_boxes.clear()


# ------------------------------------------------------------------ texto
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, color: Color, font: Font = null) -> void:
	var f: Font = font if font != null else font_body
	if f == font_title and (s.contains("Ã") or s.contains("Õ")):
		_title_with_tilde(ci, pos, s, size, color)
		return
	ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## O til da Orbitron parece um acento grave. Nos títulos, desenhamos a letra
## sem acento e um til ondulado por cima, para o português ficar correto.
static func _title_with_tilde(ci: CanvasItem, pos: Vector2, s: String, size: int, color: Color) -> void:
	var plain: String = s.replace("Ã", "A").replace("Õ", "O")
	ci.draw_string(font_title, pos, plain, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	for i in range(s.length()):
		var ch: String = s[i]
		if ch != "Ã" and ch != "Õ":
			continue
		var x0: float = font_title.get_string_size(plain.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var w: float = font_title.get_string_size(plain[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var c: Vector2 = Vector2(pos.x + x0 + w * 0.5, pos.y - size * 0.88)
		var a: float = size * 0.055
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(-w * 0.30, a), c + Vector2(-w * 0.14, -a), c + Vector2(w * 0.14, a), c + Vector2(w * 0.30, -a)])
		ci.draw_polyline(pts, color, max(1.5, size * 0.085), true)


static func text_width(s: String, size: int, font: Font = null) -> float:
	var f: Font = font if font != null else font_body
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func text_center(ci: CanvasItem, center_x: float, y: float, s: String, size: int, color: Color, font: Font = null) -> void:
	var w: float = text_width(s, size, font)
	text(ci, Vector2(center_x - w / 2.0, y), s, size, color, font)


static func text_right(ci: CanvasItem, right_x: float, y: float, s: String, size: int, color: Color, font: Font = null) -> void:
	var w: float = text_width(s, size, font)
	text(ci, Vector2(right_x - w, y), s, size, color, font)


static func text_block(ci: CanvasItem, pos: Vector2, s: String, width: float, size: int, color: Color, font: Font = null, max_lines: int = -1) -> void:
	var f: Font = font if font != null else font_body
	ci.draw_multiline_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, width, size, max_lines, color)


static func text_shadow(ci: CanvasItem, pos: Vector2, s: String, size: int, color: Color, font: Font = null) -> void:
	text(ci, pos + Vector2(0, 2), s, size, Color(0, 0, 0, 0.6 * color.a), font)
	text(ci, pos, s, size, color, font)


# ----------------------------------------------------------------- painéis
static func _box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var key: String = "%s|%s|%d|%d" % [bg.to_html(), border.to_html(), radius, border_w]
	if _boxes.has(key):
		return _boxes[key]
	if _boxes.size() > 400:
		_boxes.clear()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	_boxes[key] = sb
	return sb


static func rounded(ci: CanvasItem, rect: Rect2, bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 8, border_w: int = 2) -> void:
	ci.draw_style_box(_box(bg, border, radius, border_w), rect)


static func panel(ci: CanvasItem, rect: Rect2, accent: Color, soft: bool = false) -> void:
	rounded(ci, rect, Pal.PANEL_SOFT if soft else Pal.PANEL, Pal.alpha(accent, 0.75), 10, 2)
	# cantos técnicos, marca visual da interface da estação
	var c: Color = accent
	var p: Vector2 = rect.position
	var e: Vector2 = rect.position + rect.size
	ci.draw_line(p + Vector2(10, 0), p + Vector2(46, 0), c, 3)
	ci.draw_line(e - Vector2(46, 0), e - Vector2(10, 0), c, 3)


static func bar(ci: CanvasItem, pos: Vector2, size: Vector2, pct: float, color: Color) -> void:
	rounded(ci, Rect2(pos, size), Color("#141d30"), Pal.alpha(Pal.WALL, 0.35), 5, 1)
	var w: float = (size.x - 4.0) * clampf(pct, 0.0, 1.0)
	if w > 2.0:
		rounded(ci, Rect2(pos + Vector2(2, 2), Vector2(w, size.y - 4.0)), color, Color(0, 0, 0, 0), 4, 0)
		ci.draw_rect(Rect2(pos + Vector2(4, 3), Vector2(max(0.0, w - 4.0), 2)), Color(1, 1, 1, 0.25))


static func keycap(ci: CanvasItem, pos: Vector2, label: String, h: float = 26.0, active: bool = false) -> float:
	## Desenha uma tecla e devolve a largura usada.
	var size: int = int(h * 0.58)
	var w: float = max(h, text_width(label, size, font_bold) + 14.0)
	var bg: Color = Pal.CYAN if active else Color("#101a2e")
	var fg: Color = Pal.BG if active else Pal.TEXT
	rounded(ci, Rect2(pos + Vector2(0, 3), Vector2(w, h)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 6, 0)
	rounded(ci, Rect2(pos, Vector2(w, h)), bg, Pal.CYAN_SOFT, 6, 2)
	text_center(ci, pos.x + w / 2.0, pos.y + h * 0.72, label, size, fg, font_bold)
	return w


static func glow(ci: CanvasItem, pos: Vector2, radius: float, color: Color, strength: float = 0.18) -> void:
	for i in range(4):
		ci.draw_circle(pos, radius * (1.0 - i * 0.2), Pal.alpha(color, strength * (0.4 + i * 0.25)))


static func arrow_down(ci: CanvasItem, tip: Vector2, size: float, color: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		tip, tip + Vector2(-size * 0.7, -size), tip + Vector2(size * 0.7, -size)])
	ci.draw_colored_polygon(pts, color)


static func stars_row(ci: CanvasItem, center: Vector2, count: int, total: int, radius: float) -> void:
	var gap: float = radius * 2.6
	var x0: float = center.x - gap * (total - 1) / 2.0
	for i in range(total):
		star(ci, Vector2(x0 + gap * i, center.y), radius, Pal.YELLOW if i < count else Color("#2a3650"))


static func star(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(10):
		var ang: float = -PI / 2.0 + i * PI / 5.0
		var rad: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	ci.draw_colored_polygon(pts, color)


# ------------------------------------------------------------------ ícones
## Ícone de item coletável. Usado no cenário, no HUD e na tela "Como jogar".
static func item_icon(ci: CanvasItem, kind: String, pos: Vector2, t: float, scale: float = 1.0) -> void:
	var s: float = scale
	match kind:
		"card":
			glow(ci, pos, 24 * s, Pal.CYAN)
			rounded(ci, Rect2(pos - Vector2(15, 10) * s, Vector2(30, 20) * s), Pal.CYAN, Pal.TEXT, 4, 1)
			ci.draw_rect(Rect2(pos + Vector2(-11, -6) * s, Vector2(8, 6) * s), Pal.YELLOW)
			ci.draw_line(pos + Vector2(-11, 5) * s, pos + Vector2(11, 5) * s, Pal.BG, 2 * s)
		"cell":
			glow(ci, pos, 24 * s, Pal.YELLOW)
			rounded(ci, Rect2(pos - Vector2(9, 14) * s, Vector2(18, 28) * s), Color("#3a3210"), Pal.YELLOW, 4, 2)
			ci.draw_rect(Rect2(pos + Vector2(-4, -18) * s, Vector2(8, 4) * s), Pal.YELLOW)
			var lvl: float = 0.5 + 0.5 * sin(t * 4.0)
			ci.draw_rect(Rect2(pos + Vector2(-5, 10 - 18 * lvl) * s, Vector2(10, 18 * lvl) * s), Pal.YELLOW)
		"o2":
			glow(ci, pos, 24 * s, Pal.GREEN)
			rounded(ci, Rect2(pos - Vector2(8, 13) * s, Vector2(16, 28) * s), Pal.GREEN, Pal.TEXT, 7, 1)
			ci.draw_rect(Rect2(pos + Vector2(-3, -18) * s, Vector2(6, 5) * s), Pal.METAL_LIGHT)
			text_center(ci, pos.x, pos.y + 7 * s, "O2", int(11 * s), Pal.BG, font_bold)
		"code":
			glow(ci, pos, 26 * s, Pal.PURPLE, 0.22)
			var pts: PackedVector2Array = PackedVector2Array()
			for i in range(6):
				var ang: float = t * 0.8 + i * TAU / 6.0
				pts.append(pos + Vector2(cos(ang), sin(ang)) * 14.0 * s)
			ci.draw_colored_polygon(pts, Pal.PURPLE)
			ci.draw_circle(pos, 5 * s, Pal.TEXT)
		"core":
			glow(ci, pos, 28 * s, Pal.ORANGE, 0.22)
			ci.draw_circle(pos, 12 * s, Pal.ORANGE)
			ci.draw_circle(pos, 6 * s, Pal.TEXT)
			ci.draw_arc(pos, 17 * s, t * 2.0, t * 2.0 + PI * 1.3, 20, Pal.YELLOW, 2 * s)
			ci.draw_arc(pos, 21 * s, -t * 1.5, -t * 1.5 + PI, 20, Pal.alpha(Pal.ORANGE, 0.7), 2 * s)
		"log":
			glow(ci, pos, 20 * s, Pal.CYAN_SOFT, 0.12)
			rounded(ci, Rect2(pos - Vector2(10, 13) * s, Vector2(20, 26) * s), Color("#0d2238"), Pal.CYAN_SOFT, 3, 2)
			for i in range(3):
				ci.draw_line(pos + Vector2(-6, -6 + i * 6) * s, pos + Vector2(6, -6 + i * 6) * s, Pal.CYAN_SOFT, 1.5 * s)


## Astronauta (Lia). facing: -1 esquerda, 1 direita.
static func astronaut(ci: CanvasItem, p: Vector2, t: float, facing: float, moving: bool, running: bool, floating: bool, tint: Color = Color.WHITE, scale: float = 1.0) -> void:
	var s: float = scale
	var bob: float = sin(t * 2.2) * 1.5
	var leg: float = 0.0
	if floating:
		bob = sin(t * 1.6) * 4.0
		leg = sin(t * 1.6) * 3.0
	elif moving:
		bob = sin(t * (12.0 if running else 8.0)) * 2.5
		leg = sin(t * (14.0 if running else 9.0)) * 7.0
	var suit: Color = Color("#eaf4ff") * tint
	var shade: Color = Color("#a9c3de") * tint
	var by: float = p.y + bob * s
	# sombra no piso (some quando flutua)
	if not floating:
		ci.draw_circle(Vector2(p.x, p.y + 24 * s), 15 * s, Color(0, 0, 0, 0.28))
	# mochila de oxigênio
	rounded(ci, Rect2(Vector2(p.x - facing * 15 * s - 6 * s, by - 6 * s), Vector2(12, 24) * s), shade, Color("#5d7896"), 4, 1)
	# pernas
	ci.draw_line(Vector2(p.x - 6 * s, by + 12 * s), Vector2(p.x - 8 * s, by + (24 + leg * 0.5) * s), suit, 7 * s)
	ci.draw_line(Vector2(p.x + 6 * s, by + 12 * s), Vector2(p.x + 8 * s, by + (24 - leg * 0.5) * s), suit, 7 * s)
	ci.draw_rect(Rect2(Vector2(p.x - 12 * s, by + (22 + leg * 0.5) * s), Vector2(9, 5) * s), Color("#3a4c66"))
	ci.draw_rect(Rect2(Vector2(p.x + 3 * s, by + (22 - leg * 0.5) * s), Vector2(9, 5) * s), Color("#3a4c66"))
	# tronco
	rounded(ci, Rect2(Vector2(p.x - 11 * s, by - 6 * s), Vector2(22, 22) * s), suit, shade, 6, 1)
	ci.draw_rect(Rect2(Vector2(p.x - 11 * s, by + 4 * s), Vector2(22, 5) * s), Pal.CYAN * tint)
	ci.draw_rect(Rect2(Vector2(p.x - 4 * s + facing * 3 * s, by - 2 * s), Vector2(8, 5) * s), Color("#11233a"))
	# braços
	ci.draw_line(Vector2(p.x - 11 * s, by - 1 * s), Vector2(p.x - 17 * s, by + (9 - leg * 0.4) * s), suit, 6 * s)
	ci.draw_line(Vector2(p.x + 11 * s, by - 1 * s), Vector2(p.x + 17 * s, by + (9 + leg * 0.4) * s), suit, 6 * s)
	# capacete e visor
	var head: Vector2 = Vector2(p.x, by - 16 * s)
	ci.draw_circle(head, 14 * s, suit)
	ci.draw_arc(head, 14 * s, 0, TAU, 28, shade, 1.5 * s)
	var visor: Vector2 = head + Vector2(facing * 3 * s, 0)
	rounded(ci, Rect2(visor - Vector2(9, 7) * s, Vector2(18, 14) * s), Color("#10243c"), Pal.CYAN * tint, 6, 1)
	ci.draw_circle(visor + Vector2(-4 * s, -3 * s), 2.5 * s, Pal.alpha(Pal.CYAN_SOFT, 0.9))


## Retrato da IRIS: um olho de luz que pulsa quando ela fala.
static func iris_avatar(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	var pulse: float = 0.5 + 0.5 * sin(t * 3.0)
	glow(ci, c, r * 1.25, Pal.CYAN, 0.12 + 0.06 * pulse)
	ci.draw_circle(c, r, Color("#06162a"))
	ci.draw_arc(c, r, 0, TAU, 40, Pal.CYAN, 2.5)
	ci.draw_arc(c, r * 0.72, t, t + PI * 1.4, 28, Pal.alpha(Pal.CYAN_SOFT, 0.8), 2)
	ci.draw_arc(c, r * 0.5, -t * 1.4, -t * 1.4 + PI, 24, Pal.alpha(Pal.CYAN, 0.7), 2)
	ci.draw_circle(c, r * (0.2 + 0.07 * pulse), Pal.CYAN_SOFT)
