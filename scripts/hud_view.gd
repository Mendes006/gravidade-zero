extends Node2D
## Interface durante a fase: objetivo, barras, inventário, falas da IRIS,
## tutorial com teclas desenhadas e o painel dos terminais.

const Pal = preload("res://scripts/palette.gd")
const Kit = preload("res://scripts/draw_kit.gd")

var g: Node   # game.gd


func _ready() -> void:
	g = get_parent()


func _draw() -> void:
	if not g.level_loaded:
		return
	var s: int = g.state
	if s != g.State.PLAY and s != g.State.PAUSE and s != g.State.GAME_OVER and s != g.State.LEVEL_DONE:
		return
	_draw_low_oxygen()
	_draw_top_bar()
	if s == g.State.PLAY:
		if g.puzzle.is_empty():
			_draw_message()
			_draw_tutorial()
		else:
			_draw_puzzle()
	if g.screen_flash > 0.0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(1.0, 0.1, 0.2, g.screen_flash * 0.5))


# ------------------------------------------------------------------ barra superior
func _draw_top_bar() -> void:
	var t: float = g.anim_time
	Kit.panel(self, Rect2(16, 10, 760, 78), Pal.CYAN)
	Kit.text(self, Vector2(34, 36), "FASE %d/%d" % [g.level_index + 1, g.levels.size()], 13, Pal.CYAN, Kit.font_title)
	Kit.text(self, Vector2(128, 36), String(g.level["name"]).to_upper(), 15, Pal.TEXT, Kit.font_title)
	var sector: String = g.level["sector"]
	Kit.text_right(self, 758, 36, sector, 14, Pal.TEXT_DIM, Kit.font_body)

	# objetivo atual: destaque amarelo, pisca quando muda
	var list: Array = g.level["objectives"]
	var idx: int = min(g.objective_index, list.size() - 1)
	var flash: float = g.objective_flash
	var obj_rect: Rect2 = Rect2(28, 46, 736, 34)
	Kit.rounded(self, obj_rect, Pal.alpha(Pal.YELLOW, 0.10 + 0.35 * flash), Pal.alpha(Pal.YELLOW, 0.55 + 0.45 * flash), 6, 1)
	Kit.arrow_down(self, Vector2(46, 70), 10, Pal.YELLOW)
	Kit.text(self, Vector2(62, 70), "OBJETIVO %d/%d" % [idx + 1, list.size()], 12, Pal.YELLOW, Kit.font_title)
	Kit.text(self, Vector2(196, 71), g.current_objective_text(), 19, Pal.TEXT, Kit.font_bold)

	# painel de estado
	Kit.panel(self, Rect2(788, 10, 476, 78), Pal.CYAN)
	var low: bool = g.oxygen < g.LOW_OXYGEN
	var o2_color: Color = Pal.GREEN
	if low:
		o2_color = Pal.RED if int(t * 4.0) % 2 == 0 else Pal.RED_SOFT
	Kit.text(self, Vector2(804, 37), "O2", 13, o2_color, Kit.font_title)
	Kit.bar(self, Vector2(838, 24), Vector2(190, 16), g.oxygen / 100.0, o2_color)
	Kit.text(self, Vector2(1034, 38), "%d%%" % int(ceil(g.oxygen)), 16, Pal.TEXT, Kit.font_bold)
	var suit_label: String = "BOTAS" if g.player_floating else "TRAJE"
	Kit.text(self, Vector2(804, 67), suit_label, 10, Pal.YELLOW, Kit.font_title)
	Kit.bar(self, Vector2(858, 56), Vector2(170, 12), g.suit_energy / 100.0, Pal.YELLOW)

	# tempo ou contagem regressiva
	if float(g.level["countdown"]) > 0.0:
		var c: float = g.countdown
		var urgent: bool = c < 30.0
		var cc: Color = Pal.RED if (urgent and int(t * 4.0) % 2 == 0) else Pal.ORANGE
		Kit.text(self, Vector2(1076, 30), "EXPLOSÃO EM", 10, cc, Kit.font_title)
		Kit.text(self, Vector2(1076, 56), "%d:%02d" % [int(c) / 60, int(c) % 60], 25, cc, Kit.font_title)
	else:
		Kit.text(self, Vector2(1076, 30), "TEMPO", 10, Pal.TEXT_DIM, Kit.font_title)
		Kit.text(self, Vector2(1076, 52), "%d:%02d" % [int(g.level_time) / 60, int(g.level_time) % 60], 19, Pal.TEXT, Kit.font_title)
	Kit.text(self, Vector2(1190, 30), "PONTOS", 10, Pal.TEXT_DIM, Kit.font_title)
	Kit.text(self, Vector2(1190, 52), "%d" % g.score, 19, Pal.YELLOW, Kit.font_title)

	_draw_inventory()


func _draw_inventory() -> void:
	## Ícones do que o jogador carrega nesta fase.
	var x: float = 1076.0
	var y: float = 74.0
	var t: float = g.anim_time
	for kind in ["card", "cell", "core", "code", "log"]:
		var total: int = int(g.counter_totals.get(kind, 0))
		if total == 0:
			continue
		var have: int = int(g.counters.get(kind, 0))
		if have > 0:
			Kit.item_icon(self, kind, Vector2(x + 8, y), t, 0.5)
		else:
			draw_circle(Vector2(x + 8, y), 7, Color("#2a3650"))
			draw_arc(Vector2(x + 8, y), 7, 0, TAU, 16, Pal.INACTIVE, 1)
		if total > 1:
			Kit.text(self, Vector2(x + 20, y + 5), "%d/%d" % [have, total], 13, Pal.TEXT_SOFT, Kit.font_bold)
			x += 52.0
		else:
			x += 28.0


func _draw_low_oxygen() -> void:
	if g.state != g.State.PLAY or g.oxygen >= g.LOW_OXYGEN:
		return
	var pulse: float = 0.5 + 0.5 * sin(g.anim_time * 6.0)
	var a: float = 0.10 + 0.14 * pulse
	draw_rect(Rect2(0, 0, 1280, 26), Color(1, 0.1, 0.2, a))
	draw_rect(Rect2(0, 694, 1280, 26), Color(1, 0.1, 0.2, a))
	draw_rect(Rect2(0, 0, 26, 720), Color(1, 0.1, 0.2, a))
	draw_rect(Rect2(1254, 0, 26, 720), Color(1, 0.1, 0.2, a))
	Kit.rounded(self, Rect2(500, 96, 280, 30), Color(0.25, 0.0, 0.04, 0.9), Pal.RED, 6, 2)
	Kit.text_center(self, 640, 117, "OXIGÊNIO BAIXO - PROCURE UM CILINDRO", 12, Pal.RED_SOFT, Kit.font_title)


# ------------------------------------------------------------------ falas
func _draw_message() -> void:
	if g.message_timer <= 0.0 or g.message == "":
		return
	var a: float = clampf(g.message_timer * 3.0, 0.0, 1.0)
	var rect: Rect2 = Rect2(250, 640, 780, 68)
	var is_log: bool = g.message_who == "REGISTRO"
	var accent: Color = Pal.CYAN_SOFT if is_log else Pal.CYAN
	Kit.rounded(self, rect, Pal.alpha(Pal.PANEL, 0.94 * a), Pal.alpha(accent, 0.8 * a), 10, 2)
	if is_log:
		Kit.item_icon(self, "log", rect.position + Vector2(36, 34), g.anim_time, 1.0)
	else:
		Kit.iris_avatar(self, rect.position + Vector2(36, 34), 21, g.anim_time)
	Kit.text(self, rect.position + Vector2(70, 22), g.message_who, 11, Pal.alpha(accent, a), Kit.font_title)
	Kit.text_block(self, rect.position + Vector2(70, 42), g.message, 696, 17, Pal.alpha(Pal.TEXT, a), Kit.font_bold, 2)


func _draw_tutorial() -> void:
	var step: int = g.tutorial_step
	if step < 0 or step > 2:
		return
	# fica entre o HUD e o mapa, sem cobrir o caminho do jogador
	var rect: Rect2 = Rect2(390, 100, 500, 70)
	Kit.panel(self, rect, Pal.YELLOW)
	Kit.text(self, rect.position + Vector2(18, 22), "COMO JOGAR  %d/3" % (step + 1), 11, Pal.YELLOW, Kit.font_title)
	var x: float = rect.position.x + 18
	var y: float = rect.position.y + 32
	var blink: bool = int(g.anim_time * 2.5) % 2 == 0
	match step:
		0:
			for k in ["W", "A", "S", "D"]:
				x += Kit.keycap(self, Vector2(x, y), k, 26.0, blink) + 4
			Kit.text(self, Vector2(x + 6, y + 20), "ou setas: andar pela estação", 18, Pal.TEXT, Kit.font_bold)
		1:
			x += Kit.keycap(self, Vector2(x, y), "SHIFT", 26.0, blink) + 4
			Kit.text(self, Vector2(x + 6, y + 20), "segure para correr (gasta o traje)", 18, Pal.TEXT, Kit.font_bold)
		2:
			x += Kit.keycap(self, Vector2(x, y), "E", 26.0, blink) + 4
			Kit.text(self, Vector2(x + 6, y + 20), "perto de um aparelho: interagir", 18, Pal.TEXT, Kit.font_bold)


# ------------------------------------------------------------------ terminal
func _draw_puzzle() -> void:
	var p: Dictionary = g.puzzle
	var t: float = g.anim_time
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0.02, 0.6))
	var rect: Rect2 = Rect2(330, 150, 620, 420)
	Kit.panel(self, rect, Pal.CYAN)
	Kit.text(self, rect.position + Vector2(30, 40), p["title"], 15, Pal.CYAN, Kit.font_title)
	draw_line(rect.position + Vector2(30, 54), rect.position + Vector2(590, 54), Pal.alpha(Pal.CYAN, 0.4), 1)
	Kit.text(self, rect.position + Vector2(30, 86), "Descubra o valor de x para liberar o sistema:", 18, Pal.TEXT_SOFT)
	Kit.rounded(self, Rect2(rect.position + Vector2(30, 100), Vector2(560, 80)), Color("#03121f"), Pal.alpha(Pal.CYAN, 0.5), 8, 1)
	Kit.text_center(self, 640, rect.position.y + 156, p["eq"], 40, Pal.CYAN_SOFT, Kit.font_title)

	var options: Array = p["options"]
	var disabled: Array = p["disabled"]
	for i in range(3):
		var r: Rect2 = g.puzzle_option_rect(i)
		var off: bool = i in disabled
		var selected: bool = i == g.puzzle_sel and not off
		var border: Color = Pal.INACTIVE if off else (Pal.YELLOW if selected else Pal.CYAN)
		var bg: Color = Color("#0a1424") if not selected else Pal.alpha(Pal.YELLOW, 0.16 + 0.06 * sin(t * 6.0))
		Kit.rounded(self, r, bg, border, 10, 3 if selected else 2)
		Kit.keycap(self, r.position + Vector2(10, 10), str(i + 1), 24.0, selected)
		var label: String = "x = %d" % int(options[i])
		Kit.text_center(self, r.get_center().x + 14, r.position.y + 46, label, 26, Pal.INACTIVE if off else Pal.TEXT, Kit.font_bold)
		if off:
			draw_line(r.position + Vector2(50, 35), r.end - Vector2(20, 35), Pal.RED, 3)

	var fb: String = p["feedback"]
	if fb != "":
		Kit.rounded(self, Rect2(rect.position + Vector2(30, 286), Vector2(560, 50)), Color(0.25, 0.02, 0.06, 0.85), Pal.RED, 8, 1)
		Kit.text_block(self, rect.position + Vector2(44, 317), fb, 536, 18, Pal.RED_SOFT, Kit.font_bold, 1)
	else:
		Kit.text(self, rect.position + Vector2(30, 317), "O tempo fica parado enquanto você pensa. Errar custa oxigênio.", 16, Pal.TEXT_DIM)

	var x: float = rect.position.x + 30
	var y: float = rect.position.y + 366
	for k in ["1", "2", "3"]:
		x += Kit.keycap(self, Vector2(x, y), k, 24.0) + 4
	Kit.text(self, Vector2(x + 4, y + 18), "responder", 16, Pal.TEXT_SOFT)
	x += 86
	x += Kit.keycap(self, Vector2(x, y), "<", 24.0) + 4
	x += Kit.keycap(self, Vector2(x, y), ">", 24.0) + 4
	x += Kit.keycap(self, Vector2(x, y), "ENTER", 24.0) + 4
	Kit.text(self, Vector2(x + 4, y + 18), "escolher", 16, Pal.TEXT_SOFT)
	x += 80
	x += Kit.keycap(self, Vector2(x, y), "ESC", 24.0) + 4
	Kit.text(self, Vector2(x + 4, y + 18), "fechar", 16, Pal.TEXT_SOFT)
