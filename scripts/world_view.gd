extends Node2D
## Desenha o espaço, a estação, os objetos da fase e o jogador.
## Só lê o estado do game.gd (nó pai); nenhuma regra do jogo fica aqui.

const Pal = preload("res://scripts/palette.gd")
const Kit = preload("res://scripts/draw_kit.gd")

const LIGHT_RADIUS: float = 200.0

var g: Node                      # game.gd
var stars: Array = []
var dust: Array = []
var light_tex: GradientTexture2D


func _ready() -> void:
	g = get_parent()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(170):
		stars.append({
			"pos": Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720)),
			"size": rng.randf_range(0.6, 2.0), "phase": rng.randf_range(0, TAU),
			"speed": rng.randf_range(0.6, 2.2),
		})
	for i in range(46):
		dust.append({"u": rng.randf(), "v": rng.randf(), "phase": rng.randf_range(0, TAU), "size": rng.randf_range(1.0, 2.4)})
	# textura da lanterna: transparente no centro, escura na borda
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0.02, 0.0), Color(0, 0, 0.02, 0.35), Color(0, 0, 0.02, 1.0)])
	light_tex = GradientTexture2D.new()
	light_tex.gradient = grad
	light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5)
	light_tex.fill_to = Vector2(1.0, 0.5)
	light_tex.width = 256
	light_tex.height = 256


func _draw() -> void:
	_draw_space()
	if not g.level_loaded:
		if g.state == g.State.STORY and g.story_then == "begin":
			_draw_prologue()
		elif g.state != g.State.STORY and g.state != g.State.ENDING:
			_draw_menu_station(true)
		return
	_draw_station()
	_draw_zero_g()
	_draw_radiation()
	_draw_solids()
	_draw_lasers()
	_draw_gates()
	_draw_devices()
	_draw_exit()
	_draw_items()
	_draw_drones()
	_draw_player()
	_draw_particles()
	_draw_darkness()
	_draw_feedbacks()
	if g.state == g.State.PLAY and g.puzzle.is_empty():
		_draw_objective_marker()
		_draw_interact_prompt()


# ------------------------------------------------------------------ espaço
func _draw_space() -> void:
	var t: float = g.anim_time
	draw_rect(Rect2(-20, -20, 1320, 760), Pal.BG)
	draw_circle(Vector2(260, 160), 300, Color(0.16, 0.10, 0.36, 0.10))
	draw_circle(Vector2(420, 560), 260, Color(0.05, 0.22, 0.36, 0.10))
	draw_circle(Vector2(1000, 620), 340, Color(0.20, 0.08, 0.26, 0.08))
	for s in stars:
		var p: Vector2 = s["pos"]
		var a: float = 0.25 + 0.55 * abs(sin(t * float(s["speed"]) + float(s["phase"])))
		draw_circle(p, float(s["size"]), Color(0.72, 0.88, 1.0, a))
	# planeta com atmosfera
	var pc: Vector2 = Vector2(1130, 70)
	draw_circle(pc, 150, Color(0.10, 0.30, 0.52, 0.14))
	draw_circle(pc, 128, Color("#0f2f55"))
	draw_circle(pc + Vector2(-26, -18), 122, Color("#0a1d38"))
	draw_arc(pc, 128, 0.4, 2.6, 40, Color(0.35, 0.75, 1.0, 0.45), 3)


func _draw_prologue() -> void:
	## Abertura: a estação em paz e, a partir da 3a fala, a chuva de meteoros.
	var t: float = g.anim_time
	_draw_menu_station(false, Vector2(640, 315), 0.8)
	if g.story_index < 2:
		return
	for i in range(9):
		var k: float = fposmod(t * (0.5 + i * 0.07) + i * 0.37, 1.0)
		var from: Vector2 = Vector2(1380 - i * 150, -60) + Vector2(-760, 520) * k
		draw_line(from, from + Vector2(38, -26), Pal.alpha(Pal.ORANGE, 0.75), 3)
		draw_line(from + Vector2(38, -26), from + Vector2(96, -66), Pal.alpha(Pal.ORANGE, 0.22), 2)
		draw_circle(from, 4, Pal.YELLOW)
	draw_rect(Rect2(0, 0, 1280, 720), Color(1.0, 0.1, 0.15, 0.05 + 0.06 * abs(sin(t * 3.0))))


func _draw_menu_station(with_lia: bool, center: Vector2 = Vector2(940, 380), zoom: float = 1.0) -> void:
	## Estação AURORA-7 girando ao fundo dos menus e da abertura.
	var c: Vector2 = Vector2(940, 380)
	draw_set_transform(center - c * zoom, 0.0, Vector2(zoom, zoom))
	var t: float = g.anim_time
	var rot: float = t * 0.12
	Kit.glow(self, c, 250, Pal.CYAN, 0.03)
	for i in range(4):
		var a: float = rot + i * PI / 2.0
		var dir: Vector2 = Vector2(cos(a), sin(a))
		draw_line(c + dir * 40, c + dir * 178, Pal.WALL_SHADE, 9)
		draw_line(c + dir * 40, c + dir * 178, Pal.HULL, 5)
	draw_arc(c, 190, 0, TAU, 96, Pal.WALL_SHADE, 30)
	draw_arc(c, 190, 0, TAU, 96, Pal.HULL, 24)
	draw_arc(c, 176, 0, TAU, 96, Pal.alpha(Pal.CYAN, 0.5), 2)
	for i in range(24):
		var a2: float = rot + i * TAU / 24.0
		var lit: bool = (i * 7 + int(t * 0.7)) % 5 != 0
		draw_circle(c + Vector2(cos(a2), sin(a2)) * 190, 4, Pal.YELLOW if lit else Color("#1c2740"))
	draw_circle(c, 46, Pal.WALL_SHADE)
	draw_circle(c, 40, Pal.HULL)
	draw_arc(c, 28, -rot * 2.0, -rot * 2.0 + PI * 1.5, 30, Pal.CYAN, 3)
	draw_circle(c, 9, Pal.CYAN_SOFT)
	# painéis solares
	for side in [-1.0, 1.0]:
		var base: Vector2 = c + Vector2(side * 255, -130)
		draw_line(c + Vector2(side * 200, -60), base, Pal.WALL_SHADE, 4)
		for k in range(3):
			var r: Rect2 = Rect2(base + Vector2(-34 + (0 if side > 0 else -6), -70 + k * 34), Vector2(74, 30))
			draw_rect(r, Color("#12305c"))
			draw_rect(r, Pal.alpha(Pal.CYAN, 0.6), false, 1.5)
			draw_line(r.position + Vector2(37, 0), r.position + Vector2(37, 30), Pal.alpha(Pal.CYAN, 0.4), 1)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if with_lia:
		var lia: Vector2 = Vector2(690 + sin(t * 0.5) * 16, 520 + cos(t * 0.7) * 12)
		Kit.astronaut(self, lia, t, 1.0, false, false, true, Color.WHITE, 1.5)


# ------------------------------------------------------------------ estação
func _draw_station() -> void:
	var t: float = g.anim_time
	var zones: Array = g.level["zones"]
	for z in zones:
		var r: Rect2 = z
		draw_rect(r.grow(18), Pal.HULL)
	for z in zones:
		var r: Rect2 = z
		draw_rect(r.grow(8), Pal.WALL_SHADE)
	for z in zones:
		var r: Rect2 = z
		draw_rect(r.grow(5), Pal.WALL)
	var alarm: bool = float(g.level["countdown"]) > 0.0
	for z in zones:
		var r: Rect2 = z
		draw_rect(r, Pal.FLOOR)
		var x: float = r.position.x + 40.0
		while x < r.end.x - 1.0:
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Pal.FLOOR_LINE, 1)
			x += 40.0
		var y: float = r.position.y + 40.0
		while y < r.end.y - 1.0:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Pal.FLOOR_LINE, 1)
			y += 40.0
		draw_rect(r.grow(-4), Pal.alpha(Pal.CYAN, 0.10), false, 2)
		if alarm:
			draw_rect(r, Color(1.0, 0.1, 0.15, 0.05 + 0.05 * abs(sin(t * 3.0))))
	for l in g.level["labels"]:
		var text: String = l["text"]
		var pos: Vector2 = l["pos"]
		var w: float = Kit.text_width(text, 12, Kit.font_title) + 16.0
		Kit.rounded(self, Rect2(pos + Vector2(-8, -15), Vector2(w, 20)), Color(0.02, 0.04, 0.09, 0.92), Pal.alpha(Pal.CYAN, 0.5), 4, 1)
		Kit.text(self, pos, text, 12, Pal.CYAN_SOFT, Kit.font_title)


func _draw_zero_g() -> void:
	var t: float = g.anim_time
	var off_flag: String = g.level["zero_g_off_flag"]
	var active: bool = not (off_flag != "" and g.flags.has(off_flag))
	for z in g.level["zero_g"]:
		var r: Rect2 = z
		if not active:
			continue
		draw_rect(r, Color(0.35, 0.55, 1.0, 0.07))
		_dashed_rect(r.grow(-3), Pal.alpha(Pal.ORANGE, 0.75), 14.0)
		for d in dust:
			var p: Vector2 = r.position + Vector2(float(d["u"]) * r.size.x, fposmod(float(d["v"]) * r.size.y - t * 9.0 + sin(t + float(d["phase"])) * 6.0, r.size.y))
			draw_circle(p, float(d["size"]), Color(0.75, 0.9, 1.0, 0.35))
		var label: String = "GRAVIDADE 0"
		var w: float = Kit.text_width(label, 12, Kit.font_title) + 16.0
		Kit.rounded(self, Rect2(r.end.x - w - 8, r.position.y + 8, w, 20), Color(0.1, 0.05, 0.0, 0.9), Pal.ORANGE, 4, 1)
		Kit.text(self, Vector2(r.end.x - w, r.position.y + 23), label, 12, Pal.ORANGE, Kit.font_title)


func _draw_radiation() -> void:
	var t: float = g.anim_time
	for z in g.level["radiation"]:
		var r: Rect2 = z
		draw_rect(r, Color(1.0, 0.16, 0.3, 0.16 + 0.10 * abs(sin(t * 3.5))))
		_dashed_rect(r, Pal.RED, 12.0)
		# símbolo de radiação: três pás em volta de um ponto
		var c: Vector2 = r.get_center()
		var rad: float = min(18.0, min(r.size.x, r.size.y) * 0.3)
		for i in range(3):
			var a: float = -PI / 2.0 + i * TAU / 3.0
			var pts: PackedVector2Array = PackedVector2Array([c])
			for k in range(7):
				var ang: float = a - 0.5 + k * (1.0 / 6.0)
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, Pal.alpha(Pal.YELLOW, 0.85))
		draw_circle(c, rad * 0.28, Pal.BG)
		draw_circle(c, rad * 0.16, Pal.YELLOW)
		Kit.text_center(self, c.x, r.position.y + 16, "RADIAÇÃO", 11, Pal.RED_SOFT, Kit.font_title)


func _dashed_rect(r: Rect2, color: Color, dash: float) -> void:
	## Borda tracejada: perigo e zonas especiais têm forma própria, não só cor.
	var corners: Array = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in range(4):
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		draw_dashed_line(a, b, color, 2.0, dash, true)


# ------------------------------------------------------------------ objetos
func _draw_solids() -> void:
	var t: float = g.anim_time
	for s in g.level["solids"]:
		var r: Rect2 = s["rect"]
		draw_rect(Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, 0.3))
		match s["kind"]:
			"crate":
				Kit.rounded(self, r, Pal.METAL, Pal.METAL_LIGHT, 4, 2)
				draw_line(r.position + Vector2(5, 5), r.end - Vector2(5, 5), Pal.alpha(Pal.METAL_LIGHT, 0.7), 2)
				draw_line(Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), Pal.alpha(Pal.METAL_LIGHT, 0.7), 2)
			"bed":
				Kit.rounded(self, r, Color("#1c2c4a"), Pal.METAL_LIGHT, 6, 2)
				Kit.rounded(self, Rect2(r.position + Vector2(5, 5), Vector2(18, r.size.y - 10)), Pal.TEXT_SOFT, Color(0, 0, 0, 0), 4, 0)
				draw_rect(Rect2(r.position + Vector2(28, 5), Vector2(r.size.x - 34, r.size.y - 10)), Pal.CYAN_DARK)
			"table":
				Kit.rounded(self, r, Color("#1a2742"), Pal.METAL_LIGHT, 10, 2)
				draw_circle(r.get_center() + Vector2(-22, 0), 8, Pal.alpha(Pal.CYAN, 0.5))
				draw_rect(Rect2(r.get_center() + Vector2(8, -10), Vector2(24, 18)), Pal.alpha(Pal.CYAN_SOFT, 0.25))
			"pillar":
				Kit.rounded(self, r, Pal.METAL, Pal.METAL_LIGHT, 10, 3)
				draw_circle(r.get_center(), 12, Pal.METAL_DARK)
				draw_circle(r.get_center(), 5, Pal.alpha(Pal.RED, 0.6 + 0.4 * sin(t * 4.0)))
			"shuttle":
				var c: Vector2 = r.get_center()
				var hull: PackedVector2Array = PackedVector2Array([
					Vector2(r.position.x, c.y - 26), Vector2(r.end.x - 46, r.position.y + 8), Vector2(r.end.x, c.y),
					Vector2(r.end.x - 46, r.end.y - 8), Vector2(r.position.x, c.y + 26)])
				draw_colored_polygon(hull, Color("#d5e3f2"))
				draw_polyline(hull, Pal.WALL_SHADE, 2)
				draw_rect(Rect2(r.position.x + 30, r.position.y, 60, 12), Pal.WALL_SHADE)
				draw_rect(Rect2(r.position.x + 30, r.end.y - 12, 60, 12), Pal.WALL_SHADE)
				Kit.rounded(self, Rect2(r.end.x - 76, c.y - 14, 40, 28), Color("#10243c"), Pal.CYAN, 8, 2)
				draw_rect(Rect2(r.position.x - 4, c.y - 16, 10, 32), Pal.ORANGE)
				Kit.text(self, Vector2(r.position.x + 22, c.y + 6), "A7-03", 14, Pal.METAL, Kit.font_title)
			"reactor":
				var c2: Vector2 = r.get_center()
				var pulse: float = 0.5 + 0.5 * sin(t * 6.0)
				Kit.glow(self, c2, 90, Pal.ORANGE, 0.10 + 0.08 * pulse)
				Kit.rounded(self, r, Pal.METAL_DARK, Pal.ORANGE, 14, 3)
				draw_circle(c2, 30, Color("#3a1606"))
				draw_circle(c2, 20 + 4 * pulse, Pal.ORANGE)
				draw_circle(c2, 10 + 2 * pulse, Pal.YELLOW)
				draw_arc(c2, 36, t * 2.0, t * 2.0 + PI * 1.2, 24, Pal.RED, 3)
				draw_arc(c2, 36, t * 2.0 + PI, t * 2.0 + PI * 1.7, 24, Pal.RED, 3)


func _gate_color(g_data: Dictionary) -> Color:
	match g_data["color"]:
		"yellow": return Pal.YELLOW
		"orange": return Pal.ORANGE
	return Pal.RED


func _draw_gates() -> void:
	var t: float = g.anim_time
	for gd in g.level["gates"]:
		var r: Rect2 = gd["rect"]
		var open: float = float(g.gate_open.get(gd["id"], 0.0))
		var color: Color = _gate_color(gd)
		var vertical: bool = r.size.y >= r.size.x
		var closed: float = 1.0 - open
		# batentes
		if vertical:
			draw_rect(Rect2(r.position.x - 4, r.position.y - 6, r.size.x + 8, 8), Pal.METAL_LIGHT)
			draw_rect(Rect2(r.position.x - 4, r.end.y - 2, r.size.x + 8, 8), Pal.METAL_LIGHT)
		else:
			draw_rect(Rect2(r.position.x - 6, r.position.y - 4, 8, r.size.y + 8), Pal.METAL_LIGHT)
			draw_rect(Rect2(r.end.x - 2, r.position.y - 4, 8, r.size.y + 8), Pal.METAL_LIGHT)
		if closed > 0.02:
			var pulse: float = 0.5 + 0.5 * abs(sin(t * 3.5))
			var fill: Color = Pal.alpha(color, 0.45 + 0.25 * pulse)
			var halves: Array = []
			if vertical:
				var hh: float = r.size.y / 2.0 * closed
				halves = [Rect2(r.position, Vector2(r.size.x, hh)), Rect2(r.position.x, r.end.y - hh, r.size.x, hh)]
			else:
				var hw: float = r.size.x / 2.0 * closed
				halves = [Rect2(r.position, Vector2(hw, r.size.y)), Rect2(r.end.x - hw, r.position.y, hw, r.size.y)]
			for h in halves:
				var half: Rect2 = h
				draw_rect(half.grow(4), Pal.alpha(color, 0.12 * closed))
				draw_rect(half, Pal.METAL_DARK)
				draw_rect(half, fill)
				draw_rect(half, color, false, 2)
		var label: String = gd["label"]
		var lab_color: Color = color if closed > 0.5 else Pal.GREEN
		if closed <= 0.5:
			label = "ABERTO"
		var lp: Vector2 = Vector2(r.get_center().x, r.position.y - 12)
		var w: float = Kit.text_width(label, 11, Kit.font_title)
		Kit.rounded(self, Rect2(lp.x - w / 2.0 - 6, lp.y - 13, w + 12, 18), Color(0.02, 0.04, 0.09, 0.9), Pal.alpha(lab_color, 0.7), 4, 1)
		Kit.text_center(self, lp.x, lp.y, label, 11, lab_color, Kit.font_title)


func _draw_lasers() -> void:
	var t: float = g.anim_time
	for l in g.level["lasers"]:
		var r: Rect2 = l["rect"]
		var st: int = g.laser_state(l)
		var vertical: bool = r.size.y >= r.size.x
		var a: Vector2 = Vector2(r.get_center().x, r.position.y) if vertical else Vector2(r.position.x, r.get_center().y)
		var b: Vector2 = Vector2(r.get_center().x, r.end.y) if vertical else Vector2(r.end.x, r.get_center().y)
		if st == 2:
			draw_line(a, b, Pal.alpha(Pal.RED, 0.18), 22)
			draw_line(a, b, Pal.alpha(Pal.RED, 0.45), 10)
			draw_line(a, b, Pal.RED_SOFT, 3 + sin(t * 40.0))
		elif st == 1:
			if int(t * 14.0) % 2 == 0:
				draw_line(a, b, Pal.alpha(Pal.YELLOW, 0.8), 2)
		else:
			draw_dashed_line(a, b, Pal.alpha(Pal.RED, 0.22), 1.5, 6.0)
		for e in [a, b]:
			var ep: Vector2 = e
			Kit.rounded(self, Rect2(ep - Vector2(9, 9), Vector2(18, 18)), Pal.METAL, Pal.METAL_LIGHT, 4, 2)
			draw_circle(ep, 4, Pal.RED if st == 2 else (Pal.YELLOW if st == 1 else Color("#4a2030")))


func _draw_devices() -> void:
	var t: float = g.anim_time
	for d in g.level["devices"]:
		var pos: Vector2 = d["pos"]
		var solved: bool = g.flags.has(d["sets"])
		var need: String = d["need"]
		var available: bool = need == "" or g.flags.has(need)
		var flash: float = float(g.device_flash.get(d["id"], 0.0))
		var color: Color = Pal.GREEN if solved else (Pal.CYAN if available else Pal.INACTIVE)
		if flash > 0.0:
			Kit.glow(self, pos, 70 * flash + 30, Pal.GREEN, 0.25 * flash)
		draw_circle(pos + Vector2(4, 30), 30, Color(0, 0, 0, 0.25))
		match d["kind"]:
			"terminal":
				Kit.rounded(self, Rect2(pos - Vector2(30, 34), Vector2(60, 66)), Pal.METAL_DARK, color, 8, 3)
				var screen: Rect2 = Rect2(pos - Vector2(22, 26), Vector2(44, 30))
				draw_rect(screen, Color("#03121f"))
				if solved:
					draw_line(screen.position + Vector2(10, 16), screen.position + Vector2(19, 24), Pal.GREEN, 3)
					draw_line(screen.position + Vector2(19, 24), screen.position + Vector2(34, 7), Pal.GREEN, 3)
				elif available:
					Kit.text_center(self, pos.x, pos.y - 5, "x = ?", 15, Pal.CYAN_SOFT, Kit.font_bold)
					if int(t * 2.0) % 2 == 0:
						draw_rect(Rect2(screen.end - Vector2(9, 7), Vector2(5, 3)), Pal.CYAN)
				else:
					Kit.text_center(self, pos.x, pos.y - 5, "- - -", 14, Pal.INACTIVE, Kit.font_bold)
				for k in range(3):
					draw_rect(Rect2(pos.x - 20 + k * 15, pos.y + 12, 10, 6), Pal.alpha(color, 0.7))
			"reader":
				Kit.rounded(self, Rect2(pos - Vector2(18, 28), Vector2(36, 56)), Pal.METAL_DARK, color, 6, 3)
				draw_rect(Rect2(pos.x - 11, pos.y - 4, 22, 5), Color("#03121f"))
				draw_circle(pos + Vector2(0, -15), 5, color)
				draw_rect(Rect2(pos.x - 9, pos.y + 10, 18, 9), Pal.alpha(Pal.CYAN, 0.5 if available else 0.15))
			"generator":
				Kit.rounded(self, Rect2(pos - Vector2(40, 36), Vector2(80, 72)), Pal.METAL_DARK, color, 10, 3)
				draw_circle(pos, 22, Color("#1c2638"))
				var spin: float = t * (5.0 if solved else 0.6)
				for k in range(3):
					var a: float = spin + k * TAU / 3.0
					draw_line(pos, pos + Vector2(cos(a), sin(a)) * 19.0, Pal.YELLOW if solved else Pal.INACTIVE, 4)
				draw_circle(pos, 6, Pal.YELLOW if solved else Color("#39465c"))
				var have: int = int(g.counters.get(d["count_kind"], 0))
				for k in range(int(d["count"])):
					var filled: bool = solved or k < have
					draw_rect(Rect2(pos.x - 30 + k * 14, pos.y + 26, 10, 6), Pal.YELLOW if filled else Color("#39465c"))
			"stabilizer":
				Kit.rounded(self, Rect2(pos - Vector2(40, 36), Vector2(80, 72)), Pal.METAL_DARK, color, 36, 3)
				var spin2: float = t * (3.0 if solved else 0.4)
				draw_arc(pos, 24, spin2, spin2 + PI * 1.3, 24, Pal.ORANGE if solved else Pal.INACTIVE, 4)
				draw_arc(pos, 15, -spin2, -spin2 + PI, 20, Pal.YELLOW if solved else Pal.INACTIVE, 3)
				var have2: int = int(g.counters.get(d["count_kind"], 0))
				for k in range(int(d["count"])):
					var filled2: bool = solved or k < have2
					draw_circle(pos + Vector2(-8 + k * 16, 0), 5, Pal.ORANGE if filled2 else Color("#39465c"))
		var label: String = d["label"]
		Kit.text_center(self, pos.x, pos.y - 44, label, 11, Pal.TEXT if available else Pal.TEXT_DIM, Kit.font_title)


func _draw_exit() -> void:
	var t: float = g.anim_time
	var ex: Dictionary = g.level["exit"]
	var pos: Vector2 = ex["pos"]
	var unlocked: bool = g.flags.has(ex["need"])
	var color: Color = Pal.GREEN if unlocked else Pal.RED
	var r: Rect2 = Rect2(pos - Vector2(38, 30), Vector2(76, 60))
	if unlocked:
		Kit.glow(self, pos, 62 + 6 * sin(t * 4.0), Pal.GREEN, 0.12)
	Kit.rounded(self, r, Color("#0b1c2e"), color, 10, 3)
	if unlocked:
		for k in range(3):
			var off: float = fposmod(t * 30.0 + k * 14.0, 42.0) - 21.0
			var a: float = 1.0 - abs(off) / 21.0
			var cx: float = pos.x + off
			draw_polyline(PackedVector2Array([Vector2(cx - 6, pos.y - 12), Vector2(cx + 4, pos.y), Vector2(cx - 6, pos.y + 12)]), Pal.alpha(Pal.GREEN, a), 3)
	else:
		# cadeado
		draw_arc(pos + Vector2(0, -6), 9, PI, TAU, 14, Pal.RED, 3)
		Kit.rounded(self, Rect2(pos + Vector2(-12, -6), Vector2(24, 18)), Pal.RED, Pal.RED_SOFT, 4, 1)
		draw_circle(pos + Vector2(0, 3), 3, Pal.BG)
	var label: String = ex["label"]
	Kit.text_center(self, pos.x, pos.y - 40, label, 11, Pal.TEXT, Kit.font_title)
	Kit.text_center(self, pos.x, pos.y + 46, "ABERTA" if unlocked else "TRAVADA", 10, color, Kit.font_title)


func _draw_items() -> void:
	var t: float = g.anim_time
	for it in g.level["items"]:
		if g.collected.has(it["id"]):
			continue
		var need: String = it["need"]
		if need != "" and not g.flags.has(need):
			continue
		var pos: Vector2 = it["pos"]
		var bob: Vector2 = Vector2(0, sin(t * 3.0 + pos.x * 0.05) * 4.0)
		draw_circle(pos + Vector2(0, 22), 11, Color(0, 0, 0, 0.25))
		Kit.item_icon(self, it["kind"], pos + bob, t)


func _draw_drones() -> void:
	var t: float = g.anim_time
	for d in g.drones:
		var pos: Vector2 = d["pos"]
		var active: bool = d["active"]
		if d["kind"] == "drone":
			var dir: Vector2 = d["dir"]
			if active:
				draw_arc(pos, g.HIT_RADIUS, 0, TAU, 32, Pal.alpha(Pal.RED, 0.20 + 0.12 * sin(t * 6.0)), 1.5)
				Kit.glow(self, pos, 30, Pal.RED, 0.10)
			draw_circle(pos + Vector2(3, 20), 13, Color(0, 0, 0, 0.3))
			draw_circle(pos, 15, Pal.METAL_DARK)
			draw_arc(pos, 15, 0, TAU, 28, Pal.METAL_LIGHT, 2.5)
			for k in range(4):
				var a: float = t * 9.0 + k * PI / 2.0
				draw_line(pos + Vector2(cos(a), sin(a)) * 15.0, pos + Vector2(cos(a), sin(a)) * 21.0, Pal.METAL_LIGHT, 3)
			draw_circle(pos + dir * 6.0, 5.5, Pal.RED if active else Color("#4a2030"))
			draw_circle(pos + dir * 7.0, 2, Pal.TEXT if active else Pal.INACTIVE)
		else:
			# destroço: pedaço de casco girando
			var rot: float = t * 1.3 + pos.x * 0.01 if active else 0.6
			var pts: PackedVector2Array = PackedVector2Array()
			var radii: Array = [17.0, 11.0, 18.0, 12.0, 16.0, 10.0]
			for k in range(6):
				var a2: float = rot + k * TAU / 6.0
				pts.append(pos + Vector2(cos(a2), sin(a2)) * float(radii[k]))
			if active:
				Kit.glow(self, pos, 26, Pal.ORANGE, 0.08)
			draw_colored_polygon(pts, Color("#55627a") if active else Color("#2c3546"))
			pts.append(pts[0])
			draw_polyline(pts, Pal.ORANGE if active else Pal.INACTIVE, 2)
			draw_line(pts[0], pts[3], Pal.alpha(Pal.BG, 0.6), 2)


func _draw_player() -> void:
	var tint: Color = Color.WHITE
	if g.hurt_timer > 0.0:
		if int(g.hurt_timer * 16.0) % 2 == 0:
			tint = Color(1.0, 0.45, 0.5)
	if g.player_braking:
		var p: Vector2 = g.player_pos + Vector2(0, 24)
		draw_arc(p, 16, 0, TAU, 20, Pal.alpha(Pal.CYAN, 0.8), 2)
		draw_arc(p, 22 + 3 * sin(g.anim_time * 20.0), 0, TAU, 20, Pal.alpha(Pal.CYAN, 0.35), 2)
	Kit.astronaut(self, g.player_pos, g.anim_time, g.player_facing, g.player_moving, g.player_running, g.player_floating, tint)


func _draw_particles() -> void:
	for p in g.particles:
		var a: float = clampf(float(p["life"]) / float(p["max"]), 0.0, 1.0)
		var col: Color = p["color"]
		draw_circle(p["pos"], float(p["size"]) * (0.4 + 0.6 * a), Pal.alpha(col, a))


func _draw_feedbacks() -> void:
	for f in g.feedbacks:
		var a: float = clampf(float(f["life"]) / float(f["max"]), 0.0, 1.0)
		var col: Color = f["color"]
		Kit.text_shadow(self, f["pos"], f["text"], 17, Pal.alpha(col, a), Kit.font_bold)


func _draw_darkness() -> void:
	var dark: float = (1.0 - g.light) * 0.94
	if dark <= 0.01:
		return
	var c: Vector2 = g.player_pos
	var rad: float = LIGHT_RADIUS + sin(g.anim_time * 3.0) * 4.0
	var hole: Rect2 = Rect2(c - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
	var col: Color = Color(0, 0, 0.02, dark)
	draw_rect(Rect2(-40, -40, 1360, hole.position.y + 40), col)
	draw_rect(Rect2(-40, hole.end.y, 1360, 800 - hole.end.y), col)
	draw_rect(Rect2(-40, hole.position.y, hole.position.x + 40, hole.size.y), col)
	draw_rect(Rect2(hole.end.x, hole.position.y, 1320 - hole.end.x, hole.size.y), col)
	draw_texture_rect(light_tex, hole, false, Color(1, 1, 1, dark))
	# itens brilham de leve no escuro: o jogador percebe onde explorar
	for it in g.level["items"]:
		if g.collected.has(it["id"]):
			continue
		var pos: Vector2 = it["pos"]
		if pos.distance_to(c) > rad * 0.8:
			var pulse: float = 0.25 + 0.25 * sin(g.anim_time * 3.0 + pos.x)
			var glint: Color = Pal.YELLOW if it["kind"] == "cell" else (Pal.GREEN if it["kind"] == "o2" else Pal.CYAN_SOFT)
			draw_circle(pos, 4, Pal.alpha(glint, pulse * dark))
			draw_circle(pos, 9, Pal.alpha(glint, pulse * 0.3 * dark))


func _draw_objective_marker() -> void:
	var target: Vector2 = g.objective_target()
	var t: float = g.anim_time
	var y: float = -58.0 + sin(t * 5.0) * 5.0
	var tip: Vector2 = target + Vector2(0, y)
	draw_arc(target, 30 + 3 * sin(t * 5.0), 0, TAU, 32, Pal.alpha(Pal.YELLOW, 0.5), 2)
	Kit.arrow_down(self, tip + Vector2(0, 2), 15, Color(0, 0, 0, 0.5))
	Kit.arrow_down(self, tip, 13, Pal.YELLOW)


func _draw_interact_prompt() -> void:
	var target: Dictionary = g.nearest_interactable()
	if target.is_empty():
		return
	var pos: Vector2 = target["pos"]
	var label: String = target["prompt"]
	var w: float = Kit.text_width(label, 16, Kit.font_bold) + 50.0
	var origin: Vector2 = Vector2(clampf(pos.x - w / 2.0, 8.0, 1272.0 - w), pos.y - 104.0)
	Kit.rounded(self, Rect2(origin, Vector2(w, 34)), Pal.PANEL, Pal.CYAN, 8, 2)
	Kit.keycap(self, origin + Vector2(5, 5), "E", 24.0, int(g.anim_time * 2.5) % 2 == 0)
	Kit.text(self, origin + Vector2(38, 23), label, 16, Pal.TEXT, Kit.font_bold)
