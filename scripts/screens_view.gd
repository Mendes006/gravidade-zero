extends Node2D
## Telas fora da ação: menu, seleção de fase, como jogar, opções, créditos,
## história, pausa, fase concluída, derrota e final.

const Pal = preload("res://scripts/palette.gd")
const Kit = preload("res://scripts/draw_kit.gd")
const LevelData = preload("res://scripts/level_data.gd")

var g: Node   # game.gd


func _ready() -> void:
	g = get_parent()


func _draw() -> void:
	match g.state:
		g.State.MENU:
			_draw_menu()
		g.State.LEVEL_SELECT:
			_draw_level_select()
		g.State.HELP:
			_draw_help()
		g.State.OPTIONS:
			_draw_options()
		g.State.CREDITS:
			_draw_credits()
		g.State.STORY:
			_draw_story()
		g.State.PAUSE:
			_draw_pause()
		g.State.LEVEL_DONE:
			_draw_level_done()
		g.State.GAME_OVER:
			_draw_game_over()
		g.State.ENDING:
			_draw_ending()
	if g.fade > 0.0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0.01, g.fade))


func _dim(alpha: float) -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0.02, alpha))


func _footer(text: String) -> void:
	Kit.text_center(self, 640, 700, text, 15, Pal.TEXT_DIM, Kit.font_bold)


func _title(text: String, subtitle: String = "") -> void:
	Kit.text_center(self, 640, 92, text, 34, Pal.TEXT, Kit.font_title)
	draw_line(Vector2(540, 108), Vector2(740, 108), Pal.CYAN, 3)
	if subtitle != "":
		Kit.text_center(self, 640, 140, subtitle, 18, Pal.TEXT_SOFT)


func _menu_list(accent: Color = Pal.CYAN) -> void:
	var rects: Array = g.menu_rects()
	for i in range(rects.size()):
		var r: Rect2 = rects[i]
		var selected: bool = i == g.menu_index
		var id: String = g.menu_items[i]
		if selected:
			Kit.rounded(self, r, Pal.alpha(accent, 0.18), accent, 8, 2)
			var tip: Vector2 = Vector2(r.position.x + 18 + sin(g.anim_time * 6.0) * 3.0, r.get_center().y)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(8, 0), tip + Vector2(-6, -8), tip + Vector2(-6, 8)]), accent)
		else:
			Kit.rounded(self, r, Color(0.02, 0.04, 0.09, 0.55), Pal.alpha(Pal.WALL, 0.12), 8, 1)
		Kit.text(self, Vector2(r.position.x + 40, r.get_center().y + 8), g.menu_label(id), 22, Pal.TEXT if selected else Pal.TEXT_SOFT, Kit.font_bold)


# ------------------------------------------------------------------ menu
func _draw_menu() -> void:
	var t: float = g.anim_time
	draw_rect(Rect2(0, 0, 560, 720), Color(0.01, 0.02, 0.06, 0.55))
	draw_line(Vector2(560, 0), Vector2(560, 720), Pal.alpha(Pal.CYAN, 0.25), 2)
	Kit.text(self, Vector2(110, 120), "ESTAÇÃO AURORA-7  //  ANO 2187", 13, Pal.CYAN, Kit.font_title)
	Kit.text_shadow(self, Vector2(108, 190), "GRAVIDADE", 58, Pal.TEXT, Kit.font_title)
	var glow_a: float = 0.75 + 0.25 * sin(t * 2.0)
	Kit.text(self, Vector2(108, 252), "ZERO", 58, Pal.alpha(Pal.CYAN, glow_a), Kit.font_title)
	draw_circle(Vector2(338, 232), 20 + sin(t * 2.0) * 2.0, Pal.alpha(Pal.ORANGE, 0.25))
	draw_circle(Vector2(338, 232), 11, Pal.ORANGE)
	draw_arc(Vector2(338, 232), 30, t, t + PI * 1.3, 24, Pal.YELLOW, 2)
	Kit.text(self, Vector2(110, 292), "O ar está acabando. A cápsula de fuga fica do outro lado.", 19, Pal.TEXT_SOFT)
	_menu_list()
	var x: float = 110.0
	x += Kit.keycap(self, Vector2(x, 676), "W", 22.0) + 3
	x += Kit.keycap(self, Vector2(x, 676), "S", 22.0) + 6
	Kit.text(self, Vector2(x, 693), "escolher", 15, Pal.TEXT_DIM)
	x += 66
	x += Kit.keycap(self, Vector2(x, 676), "ENTER", 22.0) + 6
	Kit.text(self, Vector2(x, 693), "confirmar  (ou use o mouse)", 15, Pal.TEXT_DIM)
	Kit.text_right(self, 1260, 704, "v%s  -  PAC Jogos Digitais  -  Engenharia de Software" % g.VERSION, 13, Pal.TEXT_DIM)
	if g.save.total_stars() > 0:
		Kit.star(self, Vector2(1020, 40), 11, Pal.YELLOW)
		Kit.text(self, Vector2(1038, 47), "%d/%d estrelas" % [g.save.total_stars(), g.levels.size() * 3], 17, Pal.TEXT_SOFT, Kit.font_bold)


func _draw_level_select() -> void:
	_dim(0.55)
	_title("SELECIONAR FASE", "Fases concluídas ficam liberadas para jogar de novo e melhorar as estrelas.")
	var rects: Array = g.menu_rects()
	for i in range(rects.size()):
		var r: Rect2 = rects[i]
		var lv: Dictionary = g.levels[i]
		var unlocked: bool = i < g.save.unlocked
		var selected: bool = i == g.menu_index
		var accent: Color = Pal.CYAN if unlocked else Pal.INACTIVE
		if selected:
			accent = Pal.YELLOW if unlocked else Pal.RED
			r = r.grow(6)
		Kit.rounded(self, r, Pal.PANEL, accent, 12, 3 if selected else 2)
		Kit.text(self, r.position + Vector2(18, 34), "FASE %d" % (i + 1), 13, accent, Kit.font_title)
		var cx: float = r.get_center().x
		var icon_c: Vector2 = Vector2(cx, r.position.y + 110)
		draw_circle(icon_c, 46, Color("#07101e"))
		draw_arc(icon_c, 46, 0, TAU, 40, Pal.alpha(accent, 0.6), 2)
		if unlocked:
			_level_icon(i, icon_c)
		else:
			draw_arc(icon_c + Vector2(0, -8), 12, PI, TAU, 16, Pal.INACTIVE, 4)
			Kit.rounded(self, Rect2(icon_c + Vector2(-17, -8), Vector2(34, 26)), Pal.INACTIVE, Color(0, 0, 0, 0), 5, 0)
		Kit.text_center(self, cx, r.position.y + 196, String(lv["name"]).to_upper(), 14, Pal.TEXT if unlocked else Pal.TEXT_DIM, Kit.font_title)
		Kit.text_center(self, cx, r.position.y + 220, lv["sector"], 15, Pal.TEXT_DIM)
		if unlocked:
			Kit.stars_row(self, Vector2(cx, r.position.y + 258), int(g.save.best_stars.get(i, 0)), 3, 12)
			var best: int = int(g.save.best_scores.get(i, 0))
			Kit.text_center(self, cx, r.position.y + 300, ("Recorde: %d" % best) if best > 0 else "Ainda não concluída", 15, Pal.TEXT_SOFT, Kit.font_bold)
		else:
			Kit.text_center(self, cx, r.position.y + 268, "Conclua a fase %d" % i, 15, Pal.TEXT_DIM)
	_footer("A/D ou setas: escolher   |   ENTER: jogar   |   ESC: voltar")


func _level_icon(i: int, c: Vector2) -> void:
	var t: float = g.anim_time
	match i:
		0: Kit.item_icon(self, "card", c, t, 1.6)
		1: Kit.item_icon(self, "cell", c, t, 1.5)
		2:
			draw_line(c + Vector2(-26, -22), c + Vector2(-26, 22), Pal.RED, 4)
			draw_line(c + Vector2(26, -22), c + Vector2(26, 22), Pal.RED, 4)
			Kit.item_icon(self, "code", c, t, 1.2)
		3: Kit.item_icon(self, "core", c, t, 1.5)
		4:
			draw_circle(c, 24 + 3 * sin(t * 6.0), Pal.alpha(Pal.ORANGE, 0.4))
			draw_circle(c, 15, Pal.ORANGE)
			draw_circle(c, 7, Pal.YELLOW)
			draw_arc(c, 32, t * 2.0, t * 2.0 + PI * 1.2, 24, Pal.RED, 3)


# ------------------------------------------------------------------ como jogar
func _draw_help() -> void:
	_dim(0.82)
	_title("COMO JOGAR", "Atravesse a estação antes que o oxigênio acabe.")
	var t: float = g.anim_time

	Kit.panel(self, Rect2(70, 170, 550, 470), Pal.CYAN)
	Kit.text(self, Vector2(96, 206), "CONTROLES", 15, Pal.CYAN, Kit.font_title)
	var rows: Array = [
		[["W", "A", "S", "D"], "ou setas: andar (ou dar impulso sem gravidade)"],
		[["SHIFT"], "correr / frear com as botas magnéticas"],
		[["E"], "interagir com terminais, leitores e portas"],
		[["1", "2", "3"], "responder a equação do terminal"],
		[["P"], "ou ESC: pausar (e reiniciar a fase)"],
		[["H"], "abrir esta ajuda durante a fase"],
		[["F11"], "tela cheia"],
	]
	var y: float = 228.0
	for row in rows:
		var x: float = 96.0
		for k in row[0]:
			x += Kit.keycap(self, Vector2(x, y), k, 26.0) + 4
		Kit.text(self, Vector2(max(x + 8, 236.0), y + 20), row[1], 18, Pal.TEXT_SOFT, Kit.font_bold)
		y += 50.0

	Kit.panel(self, Rect2(660, 170, 550, 470), Pal.CYAN)
	Kit.text(self, Vector2(686, 206), "O QUE VOCÊ VAI ENCONTRAR", 15, Pal.CYAN, Kit.font_title)
	var legend: Array = [
		["o2", "Cilindro de O2: recarrega 30% do oxigênio."],
		["card", "Cartão azul: abre o leitor da porta."],
		["cell", "Célula amarela: energia para os geradores."],
		["core", "Núcleo gravitacional: religa a gravidade."],
		["code", "Código roxo: libera o terminal da saída."],
		["log", "Registro: pedaços da história (+40 pontos)."],
	]
	y = 246.0
	for item in legend:
		Kit.item_icon(self, item[0], Vector2(706, y), t, 0.9)
		Kit.text(self, Vector2(742, y + 6), item[1], 18, Pal.TEXT_SOFT, Kit.font_bold)
		y += 46.0
	draw_line(Vector2(686, 512), Vector2(1184, 512), Pal.alpha(Pal.CYAN, 0.3), 1)
	Kit.text(self, Vector2(686, 540), "PERIGOS", 13, Pal.RED, Kit.font_title)
	Kit.text_block(self, Vector2(686, 566), "Radiação, lasers acesos, drones e destroços tiram oxigênio. Os lasers piscam em ritmo e os drones seguem rota fixa: observe antes de passar.", 500, 17, Pal.TEXT_SOFT, Kit.font_body, 3)
	Kit.arrow_down(self, Vector2(96, 624), 11, Pal.YELLOW)
	Kit.text(self, Vector2(114, 624), "A seta amarela sempre aponta para o próximo objetivo.", 17, Pal.YELLOW, Kit.font_bold)
	_footer("ENTER ou ESC: voltar")


# ------------------------------------------------------------------ opções
func _draw_options() -> void:
	_dim(0.82)
	_title("OPÇÕES", "Ajuste o som e a dificuldade do jeito que for melhor para você.")
	var rects: Array = g.menu_rects()
	for i in range(rects.size()):
		var r: Rect2 = rects[i]
		var id: String = g.menu_items[i]
		var selected: bool = i == g.menu_index
		var accent: Color = Pal.RED if id == "reset" else Pal.CYAN
		Kit.rounded(self, r, Pal.alpha(accent, 0.16) if selected else Color(0.02, 0.04, 0.09, 0.7), accent if selected else Pal.alpha(Pal.WALL, 0.15), 8, 2 if selected else 1)
		Kit.text(self, Vector2(r.position.x + 22, r.get_center().y + 7), g.menu_label(id), 21, Pal.TEXT if selected else Pal.TEXT_SOFT, Kit.font_bold)
		var right: float = r.end.x - 22
		match id:
			"music":
				_slider(Vector2(right - 200, r.get_center().y - 7), g.save.music_volume, selected)
			"sfx":
				_slider(Vector2(right - 200, r.get_center().y - 7), g.save.sfx_volume, selected)
			"relaxed":
				_toggle(Vector2(right - 64, r.get_center().y - 13), g.save.relaxed_mode)
			"fullscreen":
				_toggle(Vector2(right - 64, r.get_center().y - 13), g.save.fullscreen)
	_footer("W/S: escolher   |   A/D: ajustar   |   ENTER: alternar   |   ESC: voltar")


func _slider(pos: Vector2, value: float, selected: bool) -> void:
	Kit.bar(self, pos, Vector2(160, 14), value, Pal.CYAN if selected else Pal.TEXT_DIM)
	Kit.text(self, pos + Vector2(168, 13), "%d%%" % int(round(value * 100.0)), 16, Pal.TEXT, Kit.font_bold)


func _toggle(pos: Vector2, on: bool) -> void:
	Kit.rounded(self, Rect2(pos, Vector2(64, 26)), Pal.alpha(Pal.GREEN, 0.3) if on else Color("#141d30"), Pal.GREEN if on else Pal.INACTIVE, 13, 2)
	draw_circle(pos + Vector2(48 if on else 16, 13), 9, Pal.GREEN if on else Pal.INACTIVE)
	Kit.text_right(self, pos.x - 10, pos.y + 19, "LIGADO" if on else "DESLIGADO", 12, Pal.GREEN if on else Pal.TEXT_DIM, Kit.font_title)


# ------------------------------------------------------------------ créditos
func _draw_credits() -> void:
	_dim(0.85)
	_title("CRÉDITOS", "Gravidade Zero - versão final (N3)")
	Kit.panel(self, Rect2(240, 170, 800, 470), Pal.CYAN)
	var lines: Array = [
		["EQUIPE", "Maicon Mendes, Caue Pereire e Matheus Correia de Oliveira"],
		["PROJETO", "PAC - Jogos Digitais | Engenharia de Software"],
		["ENGINE", "Godot Engine 4 (licença MIT) - godotengine.org"],
		["ARTE", "Toda desenhada por código: formas vetoriais 2D em GDScript"],
		["ÁUDIO", "Músicas e efeitos sintetizados pela equipe (tools/gerar_audio.py)"],
		["FONTES", "Orbitron (Matt McInerney) e Rajdhani (Indian Type Foundry) - licença OFL"],
		["HISTÓRIA", "Lia Costa e a IRIS, a bordo da estação AURORA-7"],
		["AGRADECIMENTOS", "Prof.ª Fernanda Correa e à equipe que testou o jogo no Dia do Analista"],
	]
	var y: float = 214.0
	for l in lines:
		Kit.text(self, Vector2(280, y), l[0], 12, Pal.CYAN, Kit.font_title)
		Kit.text(self, Vector2(280, y + 25), l[1], 19, Pal.TEXT_SOFT, Kit.font_bold)
		y += 52.0
	_footer("ENTER ou ESC: voltar")


# ------------------------------------------------------------------ história
func _draw_story() -> void:
	if g.story_lines.is_empty():
		return
	var t: float = g.anim_time
	_dim(0.5 if g.level_loaded else 0.2)
	if g.story_then == "ending":
		_draw_pod(320.0)
	# faixas de cinema
	draw_rect(Rect2(0, 0, 1280, 70), Color(0, 0, 0.01, 0.92))
	draw_rect(Rect2(0, 560, 1280, 160), Color(0, 0, 0.01, 0.92))
	if g.level_loaded:
		Kit.text(self, Vector2(60, 44), "FASE %d  -  %s" % [g.level_index + 1, String(g.level["name"]).to_upper()], 18, Pal.CYAN, Kit.font_title)
		Kit.text(self, Vector2(60, 64), g.level["sector"], 15, Pal.TEXT_DIM)
	else:
		Kit.text(self, Vector2(60, 44), "GRAVIDADE ZERO", 18, Pal.CYAN, Kit.font_title)

	var line: Dictionary = g.story_lines[g.story_index]
	var who: String = line["who"]
	var full: String = line["text"]
	var shown: String = full.substr(0, int(g.story_chars))
	var text_x: float = 210.0
	if who == LevelData.AI:
		Kit.iris_avatar(self, Vector2(120, 630), 44, t)
		Kit.text(self, Vector2(text_x, 596), "IRIS  -  inteligência da estação", 13, Pal.CYAN, Kit.font_title)
	elif who == LevelData.PLAYER:
		Kit.rounded(self, Rect2(72, 584, 96, 96), Color("#06162a"), Pal.YELLOW, 48, 2)
		Kit.astronaut(self, Vector2(120, 640), t, 1.0, false, false, false, Color.WHITE, 1.5)
		Kit.text(self, Vector2(text_x, 596), "LIA COSTA  -  engenheira", 13, Pal.YELLOW, Kit.font_title)
	else:
		text_x = 120.0
		Kit.text(self, Vector2(text_x, 596), "REGISTRO DE BORDO", 13, Pal.TEXT_DIM, Kit.font_title)
	var color: Color = Pal.TEXT if who != "" else Pal.TEXT_SOFT
	Kit.text_block(self, Vector2(text_x, 630), shown, 1160 - text_x, 24, color, Kit.font_bold, 3)

	var done: bool = int(g.story_chars) >= full.length()
	if done and int(t * 2.5) % 2 == 0:
		Kit.arrow_down(self, Vector2(1200, 694), 10, Pal.YELLOW)
	var x: float = 880.0
	x += Kit.keycap(self, Vector2(x, 20), "ENTER", 24.0) + 6
	Kit.text(self, Vector2(x, 39), "continuar", 15, Pal.TEXT_SOFT)
	x += 76
	x += Kit.keycap(self, Vector2(x, 20), "ESC", 24.0) + 6
	Kit.text(self, Vector2(x, 39), "pular", 15, Pal.TEXT_SOFT)
	Kit.text_right(self, 1160, 694, "%d/%d" % [g.story_index + 1, g.story_lines.size()], 14, Pal.TEXT_DIM)


# ------------------------------------------------------------------ pausa
func _draw_pause() -> void:
	_dim(0.7)
	Kit.panel(self, Rect2(420, 150, 440, 400), Pal.CYAN)
	Kit.text_center(self, 640, 204, "JOGO PAUSADO", 26, Pal.TEXT, Kit.font_title)
	Kit.text_center(self, 640, 236, g.current_objective_text(), 17, Pal.YELLOW, Kit.font_bold)
	_menu_list()


# ------------------------------------------------------------------ resultado
func _draw_level_done() -> void:
	_dim(0.72)
	var r: Dictionary = g.result
	var t: float = g.anim_time
	Kit.panel(self, Rect2(340, 120, 600, 500), Pal.GREEN)
	Kit.text_center(self, 640, 172, "FASE %d CONCLUÍDA" % (g.level_index + 1), 28, Pal.GREEN, Kit.font_title)
	Kit.text_center(self, 640, 202, String(g.level["name"]).to_upper() + "  -  " + String(g.level["sector"]), 16, Pal.TEXT_SOFT, Kit.font_bold)
	Kit.stars_row(self, Vector2(640, 256), int(r["stars"]), 3, 26 + sin(t * 4.0) * 1.5)

	var rows: Array = [
		["Tempo", "%d:%02d" % [int(r["time"]) / 60, int(r["time"]) % 60]],
		["Oxigênio restante", "+%d" % int(r["o2_bonus"])],
		["Bônus de tempo", "+%d" % int(r["time_bonus"])],
		["Equações erradas", "%d" % int(r["wrong"])],
		["Danos sofridos", "%d" % int(r["hits"])],
		["Registros encontrados", "%d/%d" % [int(r["logs"]), int(r["logs_total"])]],
	]
	var y: float = 322.0
	for row in rows:
		Kit.text(self, Vector2(400, y), row[0], 19, Pal.TEXT_SOFT, Kit.font_bold)
		Kit.text_right(self, 880, y, row[1], 19, Pal.TEXT, Kit.font_bold)
		draw_line(Vector2(400, y + 8), Vector2(880, y + 8), Pal.alpha(Pal.WALL, 0.10), 1)
		y += 31.0
	Kit.text(self, Vector2(400, 528), "PONTOS DA FASE", 14, Pal.YELLOW, Kit.font_title)
	Kit.text_right(self, 880, 530, "%d" % int(r["level_score"]), 26, Pal.YELLOW, Kit.font_title)
	if r["best"]:
		Kit.text_center(self, 640, 562, "Novo recorde!", 17, Pal.GREEN, Kit.font_bold)
	else:
		Kit.text_center(self, 640, 562, "3 estrelas: 50% de O2, nenhuma equação errada e no máximo 1 dano.", 15, Pal.TEXT_DIM)
	Kit.text_center(self, 640, 600, "ENTER para continuar", 17, Pal.alpha(Pal.TEXT, 0.6 + 0.4 * sin(t * 4.0)), Kit.font_bold)


func _draw_game_over() -> void:
	_dim(0.78)
	Kit.panel(self, Rect2(360, 170, 560, 400), Pal.RED)
	Kit.text_center(self, 640, 232, "MISSÃO FALHOU", 32, Pal.RED, Kit.font_title)
	var why: String = "O oxigênio do traje acabou."
	if g.lose_reason == "reactor":
		why = "O reator explodiu antes de você chegar à cápsula."
	Kit.text_center(self, 640, 276, why, 21, Pal.TEXT, Kit.font_bold)
	var tip: String = "Dica: pegue os cilindros verdes de O2 pelo caminho."
	match g.last_damage:
		"laser": tip = "Dica: espere o laser apagar. A luz amarela avisa que ele vai acender."
		"drone": tip = "Dica: os drones seguem rota fixa. Passe logo depois que eles se afastam."
		"debris": tip = "Dica: sem gravidade, dê impulsos curtos e freie com SHIFT."
		"radiation": tip = "Dica: atravesse a radiação correndo (SHIFT) e sem parar."
	if g.lose_reason == "reactor":
		tip = "Dica: na fase final, corra entre as salas. O Modo tranquilo dá mais tempo."
	Kit.text_block(self, Vector2(410, 322), tip, 460, 18, Pal.YELLOW, Kit.font_bold, 2)
	Kit.text_center(self, 640, 408, "Você volta para o começo desta fase. Nada das fases anteriores é perdido.", 15, Pal.TEXT_DIM)
	_menu_list(Pal.RED)


func _draw_pod(y: float) -> void:
	## Cápsula de fuga se afastando da estação.
	var t: float = g.anim_time
	var pod: Vector2 = Vector2(300 + fposmod(t * 22.0, 760.0), y - sin(t * 0.6) * 12.0)
	for k in range(6):
		draw_circle(pod - Vector2(34 + k * 12, 0), 7.0 - k, Pal.alpha(Pal.ORANGE, 0.5 - k * 0.07))
	Kit.rounded(self, Rect2(pod - Vector2(28, 14), Vector2(56, 28)), Color("#d5e3f2"), Pal.WALL_SHADE, 14, 2)
	draw_circle(pod + Vector2(10, 0), 7, Color("#10243c"))
	draw_arc(pod + Vector2(10, 0), 7, 0, TAU, 14, Pal.CYAN, 1.5)


func _draw_ending() -> void:
	_dim(0.35)
	var t: float = g.anim_time
	_draw_pod(250.0)

	Kit.panel(self, Rect2(340, 330, 600, 300), Pal.GREEN)
	Kit.text_center(self, 640, 384, "VOCÊ ESCAPOU", 34, Pal.GREEN, Kit.font_title)
	Kit.text_center(self, 640, 416, "Lia e a IRIS estão a caminho de casa.", 19, Pal.TEXT_SOFT, Kit.font_bold)
	Kit.text(self, Vector2(410, 470), "PONTUAÇÃO FINAL", 14, Pal.YELLOW, Kit.font_title)
	Kit.text_right(self, 870, 472, "%d" % g.score, 28, Pal.YELLOW, Kit.font_title)
	Kit.text(self, Vector2(410, 514), "Estrelas", 19, Pal.TEXT_SOFT, Kit.font_bold)
	Kit.text_right(self, 870, 514, "%d/%d" % [g.save.total_stars(), g.levels.size() * 3], 19, Pal.TEXT, Kit.font_bold)
	Kit.text(self, Vector2(410, 546), "Registros da estação", 19, Pal.TEXT_SOFT, Kit.font_bold)
	Kit.text_right(self, 870, 546, "%d/%d" % [g.save.logs_found.size(), g.levels.size()], 19, Pal.TEXT, Kit.font_bold)
	Kit.text_center(self, 640, 600, "ENTER para ver os créditos", 17, Pal.alpha(Pal.TEXT, 0.6 + 0.4 * sin(t * 4.0)), Kit.font_bold)
