extends RefCounted
## Dados das fases do Gravidade Zero.
##
## Cada fase é um Dictionary puro (sem lógica). O game.gd lê esses dados e o
## world_view.gd desenha. Para criar uma fase nova basta adicionar uma função
## aqui e incluí-la em all().
##
## Campos de uma fase:
##   name, sector      -> títulos exibidos no HUD e nas telas
##   intro, outro      -> falas da história ({who, text}) antes e depois da fase
##   start             -> posição inicial do jogador
##   zones             -> Rect2 de piso caminhável (a união forma o mapa)
##   labels            -> nomes das salas ({pos, text})
##   solids            -> obstáculos sólidos ({rect, kind})
##   gates             -> portas ({id, rect, flag, label, color}); abrem quando flag existe
##   items             -> coletáveis ({id, kind, pos, need})
##   devices           -> interativos com a tecla E (terminal, leitor, gerador...)
##   exit              -> saída da fase ({pos, need, need_msg, label})
##   radiation         -> zonas que drenam O2
##   lasers            -> lasers que piscam ({rect, period, on, phase, off_flag})
##   drones            -> inimigos em patrulha ({path, speed, kind, off_flag})
##   zero_g            -> zonas sem gravidade; zero_g_off_flag desliga o efeito
##   dark_until        -> fase escura até esta flag existir
##   countdown         -> segundos até a explosão (0 = sem contagem)
##   o2_drain          -> perda de O2 por segundo
##   objectives        -> passos em ordem ({text, done, targets})
##   hints             -> dicas contextuais ({rect, text})
##   par_time          -> tempo de referência para o bônus

const PLAYER := "LIA"
const AI := "IRIS"

## Equações dos terminais, por nível de dificuldade. Cada terminal sorteia uma.
const PUZZLES := {
	1: [
		{"eq": "x + 2 = 5", "answer": 3, "wrong": [2, 4], "hint": "Que número somado com 2 dá 5?", "explain": "x + 2 = 5, então x = 5 - 2 = 3."},
		{"eq": "x - 4 = 6", "answer": 10, "wrong": [2, 8], "hint": "Some 4 dos dois lados da igualdade.", "explain": "x - 4 = 6, então x = 6 + 4 = 10."},
		{"eq": "x + 7 = 12", "answer": 5, "wrong": [4, 19], "hint": "Tire 7 dos dois lados da igualdade.", "explain": "x + 7 = 12, então x = 12 - 7 = 5."},
	],
	2: [
		{"eq": "3x = 12", "answer": 4, "wrong": [3, 9], "hint": "12 dividido por 3 é quanto?", "explain": "3x = 12, então x = 12 / 3 = 4."},
		{"eq": "5x = 35", "answer": 7, "wrong": [6, 30], "hint": "Divida os dois lados por 5.", "explain": "5x = 35, então x = 35 / 5 = 7."},
		{"eq": "x / 2 = 6", "answer": 12, "wrong": [3, 8], "hint": "Multiplique os dois lados por 2.", "explain": "x / 2 = 6, então x = 6 * 2 = 12."},
	],
	3: [
		{"eq": "2x + 4 = 10", "answer": 3, "wrong": [2, 7], "hint": "Primeiro 10 - 4. Depois divida por 2.", "explain": "2x = 10 - 4 = 6, então x = 3."},
		{"eq": "3x - 5 = 16", "answer": 7, "wrong": [5, 11], "hint": "Primeiro 16 + 5. Depois divida por 3.", "explain": "3x = 16 + 5 = 21, então x = 7."},
		{"eq": "4x + 1 = 21", "answer": 5, "wrong": [4, 6], "hint": "Primeiro 21 - 1. Depois divida por 4.", "explain": "4x = 21 - 1 = 20, então x = 5."},
	],
	4: [
		{"eq": "2(x + 3) = 14", "answer": 4, "wrong": [5, 8], "hint": "Divida por 2 primeiro: x + 3 = 7.", "explain": "x + 3 = 7, então x = 4."},
		{"eq": "x / 3 + 2 = 6", "answer": 12, "wrong": [4, 24], "hint": "Primeiro 6 - 2. Depois multiplique por 3.", "explain": "x / 3 = 4, então x = 12."},
		{"eq": "5x - 8 = 2x + 7", "answer": 5, "wrong": [3, 15], "hint": "Leve os x para um lado: 3x = 15.", "explain": "5x - 2x = 7 + 8, 3x = 15, então x = 5."},
	],
	5: [
		{"eq": "3(x - 2) = 2x + 1", "answer": 7, "wrong": [5, 3], "hint": "Abra o parêntese: 3x - 6 = 2x + 1.", "explain": "3x - 2x = 1 + 6, então x = 7."},
		{"eq": "4x - 6 = 2x + 10", "answer": 8, "wrong": [2, 4], "hint": "Leve os x para um lado: 2x = 16.", "explain": "4x - 2x = 10 + 6, 2x = 16, então x = 8."},
		{"eq": "2(x + 5) = 3x + 4", "answer": 6, "wrong": [14, 1], "hint": "Abra o parêntese: 2x + 10 = 3x + 4.", "explain": "10 - 4 = 3x - 2x, então x = 6."},
	],
}

## História contada na abertura (antes da fase 1) e no final do jogo.
const PROLOGUE := [
	{"who": "", "text": "Ano 2187. A estação orbital AURORA-7 gira em silêncio sobre um planeta sem nome."},
	{"who": "", "text": "Lia Costa, engenheira de manutenção, dorme depois de um turno de 16 horas."},
	{"who": "", "text": "Às 03:42, uma chuva de meteoros atravessa o casco. As luzes apagam. O alarme dispara."},
	{"who": AI, "text": "Lia, acorde. Aqui é a IRIS, a inteligência da estação. Perdemos a energia principal e o ar está vazando."},
	{"who": PLAYER, "text": "Quanto tempo eu tenho?"},
	{"who": AI, "text": "Pouco. A cápsula de fuga fica do outro lado da estação. Eu abro o caminho, você resolve os terminais. Vamos juntas."},
]

const ENDING := [
	{"who": "", "text": "A cápsula se solta da AURORA-7 segundos antes de o reator colapsar."},
	{"who": AI, "text": "Trajetória estável. Sinal de resgate enviado. Você conseguiu, Lia."},
	{"who": PLAYER, "text": "Nós conseguimos. Copiei você para a memória da cápsula antes de sair."},
	{"who": AI, "text": "...Obrigada. Então a próxima estação vai ter uma engenheira e uma amiga."},
	{"who": "", "text": "Pela janela, a estação vira uma estrela a mais. À frente, só o silêncio e o caminho de volta para casa."},
]


static func count() -> int:
	return all().size()


static func all() -> Array:
	return [_level_1(), _level_2(), _level_3(), _level_4(), _level_5()]


# ------------------------------------------------------------------ FASE 1
## Tutorial: mover, correr, coletar, interagir e resolver o primeiro terminal.
static func _level_1() -> Dictionary:
	return {
		"name": "Despertar",
		"sector": "Módulo de Alojamento",
		"tutorial": true,
		"intro": [
			{"who": AI, "text": "Seu traje tem oxigênio para poucos minutos. Fique de olho na barra verde."},
			{"who": AI, "text": "Pegue o cartão azul no seu armário. Sem ele a porta do dormitório não abre."},
		],
		"outro": [
			{"who": AI, "text": "Boa. O elevador ainda tem energia de reserva. Próxima parada: o setor de energia."},
		],
		"start": Vector2(160, 360),
		"zones": [
			Rect2(80, 280, 300, 280),
			Rect2(380, 380, 140, 100),
			Rect2(520, 200, 380, 420),
			Rect2(900, 370, 120, 100),
			Rect2(1020, 290, 190, 260),
		],
		"labels": [
			{"pos": Vector2(96, 272), "text": "DORMITÓRIO"},
			{"pos": Vector2(536, 192), "text": "SALA COMUM"},
			{"pos": Vector2(1036, 282), "text": "ELEVADOR"},
		],
		"solids": [
			{"rect": Rect2(100, 296, 70, 34), "kind": "bed"},
			{"rect": Rect2(660, 380, 100, 60), "kind": "table"},
			{"rect": Rect2(540, 560, 44, 44), "kind": "crate"},
			{"rect": Rect2(836, 220, 44, 44), "kind": "crate"},
		],
		"gates": [
			{"id": "g_door_a", "rect": Rect2(440, 380, 20, 100), "flag": "door_a", "label": "PORTA A", "color": "red"},
			{"id": "g_hatch", "rect": Rect2(950, 370, 20, 100), "flag": "hatch", "label": "ESCOTILHA", "color": "red"},
		],
		"items": [
			{"id": "card", "kind": "card", "pos": Vector2(310, 510), "need": ""},
			{"id": "o2_1", "kind": "o2", "pos": Vector2(600, 260), "need": ""},
			{"id": "log_1", "kind": "log", "pos": Vector2(850, 580), "need": "",
				"text": "Diário de Lia: \"Dia 212. A IRIS aprendeu a contar piadas. Todas ruins. Gosto dela mesmo assim.\""},
		],
		"devices": [
			{"id": "reader_a", "kind": "reader", "pos": Vector2(345, 430), "label": "LEITOR", "need": "card",
				"need_msg": "O leitor pede um cartão. Pegue o cartão azul no dormitório.",
				"sets": "door_a", "ok_msg": "Cartão aceito. Porta A aberta.", "done_msg": "A Porta A já está aberta.", "prompt": "usar cartão"},
			{"id": "term_a", "kind": "terminal", "pos": Vector2(780, 285), "label": "TERMINAL A", "need": "",
				"need_msg": "", "sets": "hatch", "tier": 1, "title": "TERMINAL A - ESCOTILHA DO ELEVADOR",
				"ok_msg": "Escotilha aberta. Siga para o elevador.", "done_msg": "A escotilha já está aberta.", "prompt": "usar terminal"},
		],
		"exit": {"pos": Vector2(1130, 420), "need": "hatch", "need_msg": "", "label": "ELEVADOR"},
		"radiation": [],
		"lasers": [],
		"drones": [],
		"zero_g": [],
		"zero_g_off_flag": "",
		"dark_until": "",
		"countdown": 0.0,
		"o2_drain": 0.35,
		"objectives": [
			{"text": "Pegue o cartão de acesso azul.", "done": "card", "targets": ["card"]},
			{"text": "Use o leitor ao lado da Porta A.", "done": "door_a", "targets": ["reader_a"]},
			{"text": "Resolva o Terminal A para abrir a escotilha.", "done": "hatch", "targets": ["term_a"]},
			{"text": "Entre no elevador.", "done": "exit", "targets": ["exit"]},
		],
		"hints": [
			{"rect": Rect2(520, 200, 380, 140), "text": "Cilindros verdes recarregam o oxigênio do traje."},
		],
		"par_time": 70.0,
	}


# ------------------------------------------------------------------ FASE 2
## Escuridão com lanterna, três células de energia, radiação e gerador.
static func _level_2() -> Dictionary:
	return {
		"name": "Blecaute",
		"sector": "Setor de Energia",
		"intro": [
			{"who": AI, "text": "O setor de energia está às escuras. Só a lanterna do seu capacete funciona."},
			{"who": AI, "text": "O gerador precisa de 3 células amarelas. Cuidado: há vazamento de radiação. Atravesse correndo."},
		],
		"outro": [
			{"who": AI, "text": "Luzes de volta. Mas a energia também acordou o sistema de segurança... e ele não reconhece você."},
		],
		"start": Vector2(640, 470),
		"zones": [
			Rect2(480, 290, 320, 240),
			Rect2(100, 170, 280, 200),
			Rect2(380, 300, 100, 70),
			Rect2(100, 440, 280, 180),
			Rect2(380, 450, 100, 70),
			Rect2(530, 120, 220, 110),
			Rect2(605, 230, 70, 60),
			Rect2(800, 370, 120, 80),
			Rect2(920, 240, 280, 330),
		],
		"labels": [
			{"pos": Vector2(116, 162), "text": "DEPÓSITO"},
			{"pos": Vector2(116, 432), "text": "REFRIGERAÇÃO"},
			{"pos": Vector2(546, 112), "text": "BATERIAS"},
			{"pos": Vector2(496, 282), "text": "CENTRAL"},
			{"pos": Vector2(936, 232), "text": "CONTROLE"},
		],
		"solids": [
			{"rect": Rect2(120, 190, 44, 44), "kind": "crate"},
			{"rect": Rect2(164, 190, 44, 44), "kind": "crate"},
			{"rect": Rect2(120, 310, 44, 44), "kind": "crate"},
			{"rect": Rect2(1130, 500, 44, 44), "kind": "crate"},
		],
		"gates": [
			{"id": "g_power", "rect": Rect2(850, 370, 20, 80), "flag": "power", "label": "SEM ENERGIA", "color": "yellow"},
		],
		"items": [
			{"id": "cell_1", "kind": "cell", "pos": Vector2(250, 215), "need": ""},
			{"id": "cell_2", "kind": "cell", "pos": Vector2(150, 570), "need": ""},
			{"id": "cell_3", "kind": "cell", "pos": Vector2(710, 170), "need": ""},
			{"id": "o2_1", "kind": "o2", "pos": Vector2(760, 500), "need": ""},
			{"id": "o2_2", "kind": "o2", "pos": Vector2(330, 590), "need": ""},
			{"id": "o2_3", "kind": "o2", "pos": Vector2(960, 530), "need": "power"},
			{"id": "log_1", "kind": "log", "pos": Vector2(340, 200), "need": "",
				"text": "Registro técnico: \"Reator instável há semanas. Pedimos peças. A resposta da sede: 'aguardem'.\""},
		],
		"devices": [
			{"id": "gen", "kind": "generator", "pos": Vector2(640, 340), "label": "GERADOR", "need": "",
				"need_msg": "", "sets": "power", "count_kind": "cell", "count": 3,
				"ok_msg": "Energia restaurada! As luzes voltaram e a porta do controle abriu.",
				"done_msg": "O gerador já está ligado.", "prompt": "ligar gerador"},
			{"id": "term_b", "kind": "terminal", "pos": Vector2(1060, 325), "label": "TERMINAL B", "need": "power",
				"need_msg": "Terminal sem energia. Ligue o gerador primeiro.", "sets": "lift", "tier": 2,
				"title": "TERMINAL B - TRAVA DO ELEVADOR DE CARGA",
				"ok_msg": "Elevador de carga liberado.", "done_msg": "O elevador já está liberado.", "prompt": "usar terminal"},
		],
		"exit": {"pos": Vector2(1140, 400), "need": "lift", "need_msg": "", "label": "ELEVADOR"},
		"radiation": [Rect2(220, 440, 80, 180), Rect2(645, 120, 105, 110)],
		"lasers": [],
		"drones": [],
		"zero_g": [],
		"zero_g_off_flag": "",
		"dark_until": "power",
		"countdown": 0.0,
		"o2_drain": 0.5,
		"objectives": [
			{"text": "Colete as 3 células amarelas de energia.", "done": "cell_all", "targets": ["cell_1", "cell_2", "cell_3"]},
			{"text": "Ligue o gerador no centro do setor.", "done": "power", "targets": ["gen"]},
			{"text": "Resolva o Terminal B na sala de controle.", "done": "lift", "targets": ["term_b"]},
			{"text": "Entre no elevador de carga.", "done": "exit", "targets": ["exit"]},
		],
		"hints": [
			{"rect": Rect2(100, 440, 120, 180), "text": "Zonas vermelhas são radiação: drenam O2. Segure SHIFT e atravesse correndo."},
			{"rect": Rect2(300, 440, 180, 180), "text": "Zonas vermelhas são radiação: drenam O2. Segure SHIFT e atravesse correndo."},
		],
		"par_time": 110.0,
	}


# ------------------------------------------------------------------ FASE 3
## Lasers que piscam, drones de patrulha e o código de escape.
static func _level_3() -> Dictionary:
	return {
		"name": "Protocolo Vermelho",
		"sector": "Setor de Segurança",
		"intro": [
			{"who": AI, "text": "O sistema de segurança entrou em Protocolo Vermelho. Lasers e drones tratam qualquer pessoa como intrusa."},
			{"who": AI, "text": "Os lasers piscam em ritmo: espere apagar e passe. Os drones seguem sempre a mesma rota."},
			{"who": PLAYER, "text": "E o código da cápsula de fuga?"},
			{"who": AI, "text": "No cofre, atrás da grade laser. Desligue a grade no Terminal B."},
		],
		"outro": [
			{"who": AI, "text": "Código copiado. Atenção, Lia: o gerador de gravidade do hangar acabou de falhar."},
		],
		"start": Vector2(150, 370),
		"zones": [
			Rect2(60, 260, 200, 220),
			Rect2(260, 320, 360, 100),
			Rect2(620, 160, 300, 460),
			Rect2(920, 320, 120, 100),
			Rect2(1040, 230, 180, 290),
			Rect2(420, 530, 200, 80),
			Rect2(270, 500, 150, 120),
		],
		"labels": [
			{"pos": Vector2(76, 252), "text": "ENTRADA"},
			{"pos": Vector2(636, 152), "text": "SALÃO DE VIGILÂNCIA"},
			{"pos": Vector2(1056, 222), "text": "COFRE"},
			{"pos": Vector2(286, 492), "text": "SAÍDA"},
		],
		"solids": [
			{"rect": Rect2(740, 360, 60, 60), "kind": "pillar"},
			{"rect": Rect2(1160, 460, 44, 44), "kind": "crate"},
		],
		"gates": [
			{"id": "g_grid", "rect": Rect2(970, 320, 20, 100), "flag": "grid_off", "label": "GRADE LASER", "color": "red"},
			{"id": "g_exit", "rect": Rect2(510, 530, 20, 80), "flag": "exit_ok", "label": "SAÍDA", "color": "red"},
		],
		"items": [
			{"id": "code", "kind": "code", "pos": Vector2(1130, 290), "need": ""},
			{"id": "o2_1", "kind": "o2", "pos": Vector2(660, 195), "need": ""},
			{"id": "o2_2", "kind": "o2", "pos": Vector2(1090, 480), "need": ""},
			{"id": "o2_3", "kind": "o2", "pos": Vector2(90, 450), "need": ""},
			{"id": "log_1", "kind": "log", "pos": Vector2(660, 590), "need": "",
				"text": "Aviso da segurança: \"Drones recalibrados. Rotas fixas, sensores de proximidade. Não corra perto deles.\""},
		],
		"devices": [
			{"id": "term_b", "kind": "terminal", "pos": Vector2(770, 245), "label": "TERMINAL B", "need": "",
				"need_msg": "", "sets": "grid_off", "tier": 3, "title": "TERMINAL B - GRADE LASER DO COFRE",
				"ok_msg": "Grade laser desligada. O cofre está aberto.", "done_msg": "A grade já está desligada.", "prompt": "usar terminal"},
			{"id": "term_c", "kind": "terminal", "pos": Vector2(770, 570), "label": "TERMINAL C", "need": "code",
				"need_msg": "O Terminal C pede o código roxo guardado no cofre.", "sets": "exit_ok", "tier": 3,
				"title": "TERMINAL C - PORTA DE SAÍDA",
				"ok_msg": "Porta de saída liberada.", "done_msg": "A saída já está liberada.", "prompt": "usar terminal"},
		],
		"exit": {"pos": Vector2(340, 560), "need": "exit_ok", "need_msg": "", "label": "HANGAR"},
		"radiation": [],
		"lasers": [
			{"rect": Rect2(336, 320, 12, 100), "period": 2.6, "on": 1.3, "phase": 0.0, "off_flag": ""},
			{"rect": Rect2(436, 320, 12, 100), "period": 2.6, "on": 1.3, "phase": 2.1, "off_flag": ""},
			{"rect": Rect2(536, 320, 12, 100), "period": 2.6, "on": 1.3, "phase": 1.6, "off_flag": ""},
		],
		"drones": [
			{"path": [Vector2(680, 230), Vector2(680, 560)], "speed": 110.0, "kind": "drone", "off_flag": ""},
			{"path": [Vector2(860, 500), Vector2(860, 240)], "speed": 95.0, "kind": "drone", "off_flag": ""},
		],
		"zero_g": [],
		"zero_g_off_flag": "",
		"dark_until": "",
		"countdown": 0.0,
		"o2_drain": 0.5,
		"objectives": [
			{"text": "Passe pelos lasers e use o Terminal B.", "done": "grid_off", "targets": ["term_b"]},
			{"text": "Pegue o código roxo no cofre.", "done": "code", "targets": ["code"]},
			{"text": "Use o Terminal C para liberar a saída.", "done": "exit_ok", "targets": ["term_c"]},
			{"text": "Vá até a saída para o hangar.", "done": "exit", "targets": ["exit"]},
		],
		"hints": [
			{"rect": Rect2(200, 320, 110, 100), "text": "Laser aceso machuca. Espere a luz apagar e atravesse."},
			{"rect": Rect2(620, 300, 60, 140), "text": "Drones seguem rota fixa. Observe o caminho e passe por trás."},
		],
		"par_time": 120.0,
	}


# ------------------------------------------------------------------ FASE 4
## A mecânica que dá nome ao jogo: sem gravidade o jogador desliza com inércia.
static func _level_4() -> Dictionary:
	return {
		"name": "Gravidade Zero",
		"sector": "Hangar Principal",
		"intro": [
			{"who": AI, "text": "O hangar está sem gravidade. Lá dentro você não anda: você flutua, e continua indo até algo parar você."},
			{"who": AI, "text": "Dê impulsos curtos e use SHIFT para ligar as botas magnéticas e frear."},
			{"who": AI, "text": "Recupere os 2 núcleos gravitacionais e instale no estabilizador. Desvie dos destroços."},
		],
		"outro": [
			{"who": AI, "text": "Gravidade estável. Falta só o reator... Lia, a temperatura do núcleo está subindo rápido demais."},
		],
		"start": Vector2(140, 390),
		"zones": [
			Rect2(60, 300, 180, 180),
			Rect2(240, 345, 70, 90),
			Rect2(310, 140, 690, 490),
			Rect2(1000, 345, 70, 90),
			Rect2(1070, 260, 150, 260),
		],
		"labels": [
			{"pos": Vector2(76, 292), "text": "ECLUSA"},
			{"pos": Vector2(326, 132), "text": "HANGAR PRINCIPAL"},
			{"pos": Vector2(1086, 252), "text": "DOCA"},
		],
		"solids": [
			{"rect": Rect2(560, 330, 190, 110), "kind": "shuttle"},
			{"rect": Rect2(330, 560, 50, 50), "kind": "crate"},
			{"rect": Rect2(760, 545, 50, 50), "kind": "crate"},
		],
		"gates": [
			{"id": "g_mag", "rect": Rect2(1025, 345, 20, 90), "flag": "gravity", "label": "TRAVA MAGNÉTICA", "color": "orange"},
		],
		"items": [
			{"id": "core_1", "kind": "core", "pos": Vector2(380, 200), "need": ""},
			{"id": "core_2", "kind": "core", "pos": Vector2(930, 570), "need": ""},
			{"id": "o2_1", "kind": "o2", "pos": Vector2(660, 580), "need": ""},
			{"id": "o2_2", "kind": "o2", "pos": Vector2(800, 190), "need": ""},
			{"id": "o2_3", "kind": "o2", "pos": Vector2(200, 330), "need": ""},
			{"id": "log_1", "kind": "log", "pos": Vector2(960, 250), "need": "",
				"text": "Bilhete preso na nave: \"Se alguém ler isto: a cápsula 3 ainda funciona. Não esperem por nós. - Equipe B\""},
		],
		"devices": [
			{"id": "stab", "kind": "stabilizer", "pos": Vector2(655, 200), "label": "ESTABILIZADOR", "need": "",
				"need_msg": "", "sets": "gravity", "count_kind": "core", "count": 2,
				"ok_msg": "Gravidade restaurada! Os destroços caíram e a trava da doca abriu.",
				"done_msg": "A gravidade já está estável.", "prompt": "instalar núcleos"},
			{"id": "term_d", "kind": "terminal", "pos": Vector2(1145, 335), "label": "TERMINAL D", "need": "gravity",
				"need_msg": "O Terminal D só responde com a gravidade estável.", "sets": "dock", "tier": 4,
				"title": "TERMINAL D - PASSAGEM PARA O REATOR",
				"ok_msg": "Passagem para o reator liberada.", "done_msg": "A passagem já está liberada.", "prompt": "usar terminal"},
		],
		"exit": {"pos": Vector2(1145, 460), "need": "dock", "need_msg": "", "label": "REATOR"},
		"radiation": [],
		"lasers": [],
		"drones": [
			{"path": [Vector2(470, 180), Vector2(470, 590)], "speed": 80.0, "kind": "debris", "off_flag": "gravity"},
			{"path": [Vector2(850, 590), Vector2(850, 200)], "speed": 95.0, "kind": "debris", "off_flag": "gravity"},
			{"path": [Vector2(360, 490), Vector2(960, 490)], "speed": 70.0, "kind": "debris", "off_flag": "gravity"},
		],
		"zero_g": [Rect2(310, 140, 690, 490)],
		"zero_g_off_flag": "gravity",
		"dark_until": "",
		"countdown": 0.0,
		"o2_drain": 0.5,
		"objectives": [
			{"text": "Recupere os 2 núcleos gravitacionais.", "done": "core_all", "targets": ["core_1", "core_2"]},
			{"text": "Instale os núcleos no estabilizador.", "done": "gravity", "targets": ["stab"]},
			{"text": "Resolva o Terminal D na doca.", "done": "dock", "targets": ["term_d"]},
			{"text": "Siga pela passagem do reator.", "done": "exit", "targets": ["exit"]},
		],
		"hints": [
			{"rect": Rect2(240, 345, 110, 90), "text": "Sem gravidade você desliza. Toque as teclas de leve e segure SHIFT para frear."},
		],
		"par_time": 130.0,
	}


# ------------------------------------------------------------------ FASE 5
## Final: contagem regressiva e todas as mecânicas juntas.
static func _level_5() -> Dictionary:
	return {
		"name": "Contagem Final",
		"sector": "Núcleo do Reator",
		"intro": [
			{"who": AI, "text": "O reator entrou em colapso. Temos pouco mais de três minutos até a explosão."},
			{"who": AI, "text": "Ligue o gerador auxiliar, pegue a chave no túnel sem gravidade e chegue à cápsula."},
			{"who": PLAYER, "text": "E você, IRIS?"},
			{"who": AI, "text": "Eu sou a estação, Lia. Corra. Depois a gente conversa."},
		],
		"outro": [],
		"start": Vector2(150, 530),
		"zones": [
			Rect2(60, 440, 220, 180),
			Rect2(280, 490, 140, 90),
			Rect2(420, 300, 360, 320),
			Rect2(560, 220, 80, 80),
			Rect2(300, 110, 700, 110),
			Rect2(920, 220, 80, 120),
			Rect2(840, 340, 360, 280),
		],
		"labels": [
			{"pos": Vector2(76, 432), "text": "ACESSO"},
			{"pos": Vector2(436, 292), "text": "CÂMARA DO REATOR"},
			{"pos": Vector2(316, 102), "text": "TÚNEL DE MANUTENÇÃO"},
			{"pos": Vector2(1010, 332), "text": "CÁPSULAS DE FUGA"},
		],
		"solids": [
			{"rect": Rect2(555, 420, 90, 90), "kind": "reactor"},
			{"rect": Rect2(860, 560, 44, 44), "kind": "crate"},
		],
		"gates": [
			{"id": "g_aux", "rect": Rect2(560, 250, 80, 20), "flag": "aux_power", "label": "SEM ENERGIA", "color": "yellow"},
		],
		"items": [
			{"id": "cell_1", "kind": "cell", "pos": Vector2(740, 580), "need": ""},
			{"id": "cell_2", "kind": "cell", "pos": Vector2(740, 340), "need": ""},
			{"id": "code", "kind": "code", "pos": Vector2(340, 165), "need": ""},
			{"id": "o2_1", "kind": "o2", "pos": Vector2(460, 580), "need": ""},
			{"id": "o2_2", "kind": "o2", "pos": Vector2(880, 380), "need": ""},
			{"id": "o2_3", "kind": "o2", "pos": Vector2(100, 470), "need": ""},
			{"id": "log_1", "kind": "log", "pos": Vector2(1160, 590), "need": "",
				"text": "Última nota da comandante: \"A cápsula 3 é para quem ficou por último. Leve a IRIS, se puder.\""},
		],
		"devices": [
			{"id": "gen", "kind": "generator", "pos": Vector2(470, 385), "label": "GERADOR AUX.", "need": "",
				"need_msg": "", "sets": "aux_power", "count_kind": "cell", "count": 2,
				"ok_msg": "Gerador auxiliar ligado. O túnel de manutenção abriu.",
				"done_msg": "O gerador auxiliar já está ligado.", "prompt": "ligar gerador"},
			{"id": "term_f", "kind": "terminal", "pos": Vector2(1020, 425), "label": "TERMINAL F", "need": "code",
				"need_msg": "O Terminal F pede a chave roxa. Ela ficou no fim do túnel de manutenção.", "sets": "pod", "tier": 5,
				"title": "TERMINAL F - LANÇAMENTO DA CÁPSULA 3",
				"ok_msg": "Cápsula 3 pronta para o lançamento!", "done_msg": "A cápsula já está liberada.", "prompt": "usar terminal"},
		],
		"exit": {"pos": Vector2(1130, 480), "need": "pod", "need_msg": "", "label": "CÁPSULA 3"},
		"radiation": [Rect2(505, 370, 190, 190)],
		"lasers": [
			{"rect": Rect2(306, 490, 12, 90), "period": 2.2, "on": 1.1, "phase": 0.0, "off_flag": ""},
			{"rect": Rect2(386, 490, 12, 90), "period": 2.2, "on": 1.1, "phase": 1.9, "off_flag": ""},
			{"rect": Rect2(920, 274, 80, 12), "period": 2.4, "on": 1.2, "phase": 0.6, "off_flag": ""},
		],
		"drones": [
			{"path": [Vector2(455, 595), Vector2(745, 595), Vector2(745, 335), Vector2(455, 335)], "speed": 115.0, "kind": "drone", "off_flag": "", "loop": true},
			{"path": [Vector2(470, 132), Vector2(470, 198)], "speed": 42.0, "kind": "debris", "off_flag": ""},
			{"path": [Vector2(790, 198), Vector2(790, 132)], "speed": 42.0, "kind": "debris", "off_flag": ""},
		],
		"zero_g": [Rect2(300, 110, 700, 110)],
		"zero_g_off_flag": "",
		"dark_until": "",
		"countdown": 200.0,
		"o2_drain": 0.5,
		"objectives": [
			{"text": "Colete as 2 células na câmara do reator.", "done": "cell_all", "targets": ["cell_1", "cell_2"]},
			{"text": "Ligue o gerador auxiliar.", "done": "aux_power", "targets": ["gen"]},
			{"text": "Pegue a chave roxa no túnel sem gravidade.", "done": "code", "targets": ["code"]},
			{"text": "Resolva o Terminal F nas cápsulas de fuga.", "done": "pod", "targets": ["term_f"]},
			{"text": "Embarque na Cápsula 3!", "done": "exit", "targets": ["exit"]},
		],
		"hints": [],
		"par_time": 150.0,
	}
