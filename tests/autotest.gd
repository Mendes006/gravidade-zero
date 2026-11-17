extends Node
## Teste automático do Gravidade Zero.
##
## Rodar (na pasta do projeto):
##   godot --path . -- --autotest                 (só verifica)
##   godot --path . -- --autotest --shots=PASTA   (também salva capturas de tela)
##   godot --path . -- --autotest --bot           (um robô joga as 5 fases de verdade)
##
## O que ele confere em cada fase:
##   1. todo objetivo é alcançável a pé a partir do anterior (busca no mapa);
##   2. itens são coletados por proximidade e a tecla E acha o aparelho certo;
##   3. os terminais abrem, aceitam a resposta certa e punem a errada;
##   4. a fase termina na saída e o resultado é calculado;
##   5. todos os itens opcionais (O2 e registros) também são alcançáveis.
## Também percorre todas as telas para pegar erros de desenho.

const STEP: float = 6.0

var g: Node
var errors: Array = []
var shots_dir: String = ""
var shot_count: int = 0


func _ready() -> void:
	g = get_parent()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots_dir)
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	await _test_screens()
	for i in range(g.levels.size()):
		await _test_level(i)
	await _test_failure_and_ending()
	if "--bot" in OS.get_cmdline_user_args():
		print("")
		for i in range(g.levels.size()):
			await _bot_level(i)
	print("")
	if errors.is_empty():
		print("AUTOTESTE OK - %d fases verificadas, %d capturas." % [g.levels.size(), shot_count])
	else:
		print("AUTOTESTE FALHOU - %d problema(s):" % errors.size())
		for e in errors:
			print("  - ", e)
	get_tree().quit(0 if errors.is_empty() else 1)


func _fail(text: String) -> void:
	errors.append(text)
	push_error(text)


func _check(cond: bool, text: String) -> void:
	if not cond:
		_fail(text)


func _shot(shot_name: String) -> void:
	g.fade = 0.0
	g.world.queue_redraw()
	g.hud.queue_redraw()
	g.screens.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		shot_count += 1
		img.save_png("%s/%02d_%s.png" % [shots_dir, shot_count, shot_name])


# ------------------------------------------------------------------ telas
func _test_screens() -> void:
	g.save.unlocked = g.levels.size()
	g.save.best_stars = {0: 3, 1: 2}
	g.save.best_scores = {0: 520, 1: 410}
	g.go_to_menu()
	_check(g.state == g.State.MENU, "menu não abriu")
	await _shot("menu")
	g.on_key(KEY_DOWN)
	g.on_key(KEY_DOWN)
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.LEVEL_SELECT, "seleção de fase não abriu")
	await _shot("selecao_de_fase")
	g.on_key(KEY_ESCAPE)
	g.menu_index = g.menu_items.find("help")
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.HELP, "tela Como jogar não abriu")
	await _shot("como_jogar")
	g.on_key(KEY_ESCAPE)
	g.menu_index = g.menu_items.find("options")
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.OPTIONS, "opções não abriram")
	g.on_key(KEY_RIGHT)
	g.on_key(KEY_LEFT)
	await _shot("opcoes")
	g.on_key(KEY_ESCAPE)
	g.menu_index = g.menu_items.find("credits")
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.CREDITS, "créditos não abriram")
	await _shot("creditos")
	g.on_key(KEY_ESCAPE)
	_check(g.state == g.State.MENU, "não voltou ao menu")
	# nova missão: prólogo
	g.menu_index = g.menu_items.find("new")
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.STORY, "prólogo não começou")
	g.on_key(KEY_ENTER)
	await _shot("historia_prologo")
	g.on_key(KEY_ENTER)
	g.on_key(KEY_ENTER)
	g.on_key(KEY_ENTER)
	g.on_key(KEY_ENTER)
	g.on_key(KEY_ENTER)
	g.on_key(KEY_ENTER)
	await _shot("historia_iris")
	g.on_key(KEY_ESCAPE)
	_check(g.level_loaded and g.level_index == 0, "prólogo não levou à fase 1")
	if g.state == g.State.STORY:
		await _shot("historia_fase")
		g.on_key(KEY_ESCAPE)
	_check(g.state == g.State.PLAY, "fase 1 não começou depois da história")


# ------------------------------------------------------------------ fases
func _test_level(index: int) -> void:
	var tag: String = "Fase %d" % (index + 1)
	g.score_at_level_start = 0
	g.load_level(index)
	g.state = g.State.PLAY
	g.set_process(false)   # o teste controla o tempo

	# alguns segundos de jogo parado no início não podem causar dano
	for i in range(180):
		g._update_play(1.0 / 60.0)
	_check(g.hits == 0, "%s: o jogador sofre dano parado no ponto inicial" % tag)
	_check(g.state == g.State.PLAY, "%s: a fase terminou sozinha no início" % tag)
	g.say(g.current_objective_text(), 4.0)
	await _shot("fase%d_inicio" % (index + 1))

	# movimento real em todas as direções (anda, corre e desliza sem erro)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		for i in range(20):
			g.move_player(dir, i % 2 == 0, 1.0 / 60.0)
	g.player_pos = g.level["start"]
	g.player_vel = Vector2.ZERO

	var shot_puzzle: bool = false
	var guard: int = 0
	var list: Array = g.level["objectives"]
	while g.objective_index < list.size() and guard < 40:
		guard += 1
		var obj: Dictionary = list[g.objective_index]
		var id: String = _pending_target(obj)
		if id == "":
			_fail("%s: objetivo '%s' sem alvo pendente" % [tag, obj["text"]])
			break
		if id == "exit":
			await _check_optional_items(tag)
			if index == 1 or index == 3:
				g.say(g.level["devices"][0]["ok_msg"], 4.0)
				g.screen_flash = 0.0
				g.light = 1.0
				await _shot("fase%d_resolvida" % (index + 1))
		var target: Vector2 = g.entity_pos[id]
		var reach: float = g.PICKUP_RANGE - 8.0
		if _device(id) != null or id == "exit":
			reach = g.INTERACT_RANGE - 10.0
		var spot: Vector2 = _walk_to(target, reach)
		if spot == Vector2.INF:
			_fail("%s: não há caminho até '%s' (objetivo: %s)" % [tag, id, obj["text"]])
			break
		g.player_pos = spot
		if _device(id) != null:
			var near: Dictionary = g.nearest_interactable()
			_check(not near.is_empty() and near["type"] == "device" and near["ref"]["id"] == id,
				"%s: a tecla E perto de '%s' escolhe outro alvo" % [tag, id])
			g.interact()
			if not g.puzzle.is_empty():
				if not shot_puzzle:
					shot_puzzle = true
					await _shot("fase%d_terminal" % (index + 1))
				# erra uma vez de propósito: precisa custar O2 e bloquear a opção
				var o2_before: float = g.oxygen
				var wrong: int = (int(g.puzzle["correct"]) + 1) % 3
				g.answer_puzzle(wrong)
				_check(not g.puzzle.is_empty() and g.oxygen < o2_before, "%s: resposta errada não foi punida" % tag)
				if index == 0:
					await _shot("fase1_terminal_erro")
				g.answer_puzzle(int(g.puzzle["correct"]))
				_check(g.puzzle.is_empty(), "%s: resposta certa não fechou o terminal" % tag)
			_check(g.flags.has(_device(id)["sets"]), "%s: aparelho '%s' não ativou" % [tag, id])
		elif id == "exit":
			g.interact()
			_check(g.state == g.State.LEVEL_DONE, "%s: a saída não concluiu a fase" % tag)
			break
		else:
			g._collect_items()
			_check(g.collected.has(id), "%s: item '%s' não foi coletado ao chegar perto" % [tag, id])
		g._update_objective()
		g._update_doors(1.0)

	_check(g.state == g.State.LEVEL_DONE, "%s: não foi possível concluir" % tag)
	if g.state == g.State.LEVEL_DONE:
		_check(int(g.result["stars"]) >= 1, "%s: resultado sem estrelas" % tag)
		await _shot("fase%d_concluida" % (index + 1))
	print("%s (%s): %s" % [tag, g.level["name"], "ok" if g.state == g.State.LEVEL_DONE else "FALHOU"])
	g.set_process(true)


func _check_optional_items(tag: String) -> void:
	## Com tudo aberto, cada item que sobrou precisa ser alcançável.
	var back: Vector2 = g.player_pos
	for it in g.level["items"]:
		if g.collected.has(it["id"]):
			continue
		var spot: Vector2 = _walk_to(it["pos"], g.PICKUP_RANGE - 8.0)
		if spot == Vector2.INF:
			_fail("%s: item opcional '%s' é inalcançável" % [tag, it["id"]])
			continue
		g.player_pos = spot
		g._collect_items()
		_check(g.collected.has(it["id"]), "%s: item opcional '%s' não coletou" % [tag, it["id"]])
	g.player_pos = back
	if _walk_to(back, 4.0) == Vector2.INF:
		_fail("%s: posição de retorno inválida" % tag)


func _pending_target(obj: Dictionary) -> String:
	var best: String = ""
	var best_d: float = INF
	for id in obj["targets"]:
		if g.collected.has(id):
			continue
		var d: float = g.player_pos.distance_to(g.entity_pos[id])
		if d < best_d:
			best_d = d
			best = id
	return best


func _device(id: String) -> Variant:
	for d in g.level["devices"]:
		if d["id"] == id:
			return d
	return null


## Busca em largura no mapa: devolve um ponto caminhável a até `reach` do alvo,
## partindo da posição atual do jogador, ou Vector2.INF se não houver caminho.
func _walk_to(target: Vector2, reach: float) -> Vector2:
	var start: Vector2i = Vector2i(int(round(g.player_pos.x / STEP)), int(round(g.player_pos.y / STEP)))
	var seen: Dictionary = {start: true}
	var queue: Array = [start]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		var pos: Vector2 = Vector2(cell.x * STEP, cell.y * STEP)
		if pos.distance_to(target) <= reach:
			return pos
		for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + off
			if seen.has(next):
				continue
			seen[next] = true
			var np: Vector2 = Vector2(next.x * STEP, next.y * STEP)
			if np.x < 0 or np.y < 0 or np.x > 1280 or np.y > 720:
				continue
			if g.is_blocked(g.player_rect(np)):
				continue
			queue.append(next)
	return Vector2.INF


# ------------------------------------------------------------------ derrota e final
func _test_failure_and_ending() -> void:
	# dano de perigo
	g.score_at_level_start = 0
	g.load_level(2)
	g.state = g.State.PLAY
	g.set_process(false)
	var o2: float = g.oxygen
	g.hurt(10.0, g.player_pos + Vector2(20, 0), "laser")
	_check(g.oxygen < o2 and g.hits == 1, "dano não tirou oxigênio")
	g.hurt(10.0, g.player_pos, "laser")
	_check(g.hits == 1, "invencibilidade depois do dano não funcionou")
	# pausa
	g.on_key(KEY_P)
	_check(g.state == g.State.PAUSE, "pausa não abriu")
	await _shot("pausa")
	g.on_key(KEY_P)
	_check(g.state == g.State.PLAY, "pausa não fechou")
	# oxigênio baixo e derrota
	g.oxygen = 12.0
	g.hurt_timer = 0.0
	g._update_play(1.0 / 60.0)
	await _shot("oxigenio_baixo")
	g.oxygen = 0.01
	g._update_play(0.05)
	_check(g.state == g.State.GAME_OVER, "oxigênio zerado não causou derrota")
	await _shot("derrota")
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.PLAY and g.oxygen == 100.0, "Tentar de novo não reiniciou a fase")
	# contagem regressiva da fase final
	g.load_level(4)
	g.state = g.State.PLAY
	g.countdown = 0.01
	g._update_play(0.05)
	_check(g.state == g.State.GAME_OVER and g.lose_reason == "reactor", "contagem zerada não causou derrota")
	# gravidade zero: o jogador continua deslizando depois de soltar a tecla
	g.load_level(3)
	g.state = g.State.PLAY
	g.player_pos = Vector2(500, 260)
	for i in range(30):
		g.move_player(Vector2.RIGHT, false, 1.0 / 60.0)
	var x1: float = g.player_pos.x
	for i in range(30):
		g.move_player(Vector2.ZERO, false, 1.0 / 60.0)
	_check(g.player_floating and g.player_pos.x > x1 + 20.0, "sem gravidade o jogador deveria continuar deslizando")
	var speed: float = g.player_vel.length()
	for i in range(30):
		g.move_player(Vector2.ZERO, true, 1.0 / 60.0)
	_check(g.player_vel.length() < speed * 0.3, "SHIFT deveria frear sem gravidade")
	g.say("Sem gravidade você desliza. Toque as teclas de leve e segure SHIFT para frear.", 4.0)
	await _shot("fase4_gravidade_zero")
	# final
	g.load_level(g.levels.size() - 1)
	g.state = g.State.PLAY
	g.flags["pod"] = true
	g.player_pos = g.level["exit"]["pos"]
	g._update_play(1.0 / 60.0)
	_check(g.state == g.State.LEVEL_DONE, "encostar na saída aberta não concluiu a fase")
	g.set_process(true)
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.STORY, "história final não começou")
	await _shot("historia_final")
	g.on_key(KEY_ESCAPE)
	_check(g.state == g.State.ENDING, "tela final não abriu")
	await _shot("final")
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.CREDITS, "créditos não abriram depois do final")
	g.on_key(KEY_ENTER)
	_check(g.state == g.State.MENU, "créditos não voltaram ao menu")


# ------------------------------------------------------------------ robô jogador
## Joga a fase de verdade (com perigos, oxigênio e inércia), andando pelo
## caminho mais curto e sem desviar de nada. Se até esse robô "ingênuo"
## termina a fase com oxigênio, uma pessoa atenta também consegue.
func _bot_level(index: int) -> void:
	var tag: String = "Robô fase %d" % (index + 1)
	g.score_at_level_start = 0
	g.load_level(index)
	g.state = g.State.PLAY
	g.set_process(false)
	g.bot_active = true
	var dt: float = 1.0 / 60.0
	var path: Array = []
	var path_for: String = ""
	var repath: int = 0
	var steps: int = 0
	var min_o2: float = 100.0
	while g.state == g.State.PLAY and steps < 60 * 400:
		steps += 1
		var list: Array = g.level["objectives"]
		if g.objective_index >= list.size():
			break
		var id: String = _pending_target(list[g.objective_index])
		var target: Vector2 = g.entity_pos[id]
		var is_device: bool = _device(id) != null
		var reach: float = g.PICKUP_RANGE - 10.0
		if is_device:
			reach = g.INTERACT_RANGE - 14.0
		elif id == "exit":
			reach = 14.0
		repath -= 1
		if path_for != id or repath <= 0 or path.is_empty():
			path = _find_path(target, reach, true)
			if path.is_empty():
				path = _find_path(target, reach, false)   # só dá para chegar pela radiação
			path_for = id
			repath = 20 if g.player_floating else 45
		if path.is_empty():
			_fail("%s: sem caminho até '%s'" % [tag, id])
			break
		# mira um ponto um pouco à frente no caminho
		while path.size() > 1 and g.player_pos.distance_to(path[0]) < 14.0:
			path.pop_front()
		var aim: Vector2 = path[min(1, path.size() - 1)]
		var to_aim: Vector2 = aim - g.player_pos
		var dir: Vector2 = Vector2.ZERO
		var shift: bool = false
		if g.player_floating:
			var wanted: Vector2 = to_aim.normalized() * min(150.0, to_aim.length() * 2.0 + 30.0)
			var steer: Vector2 = wanted - g.player_vel
			if steer.length() > 18.0:
				dir = steer.normalized()
			shift = g.player_vel.length() > 170.0
		elif to_aim.length() > 2.0:
			dir = to_aim.normalized()
		g.bot_dir = dir
		g.bot_shift = shift
		g._update_play(dt)
		min_o2 = min(min_o2, g.oxygen)
		if g.state != g.State.PLAY:
			break
		if is_device and g.player_pos.distance_to(target) < g.INTERACT_RANGE - 6.0:
			var near: Dictionary = g.nearest_interactable()
			if not near.is_empty() and near["type"] == "device" and near["ref"]["id"] == id:
				g.interact()
				if not g.puzzle.is_empty():
					g.answer_puzzle(int(g.puzzle["correct"]))
				path = []
	g.bot_active = false
	var ok: bool = g.state == g.State.LEVEL_DONE
	_check(ok, "%s: não concluiu (estado %d, O2 %.0f, motivo '%s')" % [tag, g.state, g.oxygen, g.lose_reason])
	print("%s: %s | tempo %.0fs | O2 final %.0f%% (mínimo %.0f%%) | danos %d | estrelas %s" % [
		tag, "ok" if ok else "FALHOU", g.level_time, g.oxygen, min_o2, g.hits,
		str(g.result.get("stars", 0)) if ok else "-"])
	g.set_process(true)
	await get_tree().process_frame


func _in_radiation(pos: Vector2) -> bool:
	var r: Rect2 = g.player_rect(pos)
	for z in g.level["radiation"]:
		var zone: Rect2 = z
		if r.intersects(zone):
			return true
	return false


## Igual a _walk_to, mas devolve o caminho inteiro (lista de pontos).
func _find_path(target: Vector2, reach: float, avoid_radiation: bool) -> Array:
	var start: Vector2i = Vector2i(int(round(g.player_pos.x / STEP)), int(round(g.player_pos.y / STEP)))
	var parent: Dictionary = {start: start}
	var queue: Array = [start]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		var pos: Vector2 = Vector2(cell.x * STEP, cell.y * STEP)
		if pos.distance_to(target) <= reach:
			var out: Array = []
			var cur: Vector2i = cell
			while cur != start:
				out.push_front(Vector2(cur.x * STEP, cur.y * STEP))
				cur = parent[cur]
			if out.is_empty():
				out.append(pos)
			return out
		for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + off
			if parent.has(next):
				continue
			var np: Vector2 = Vector2(next.x * STEP, next.y * STEP)
			if np.x < 0 or np.y < 0 or np.x > 1280 or np.y > 720:
				continue
			# o robô anda com folga das paredes para não enroscar nas quinas
			if g.is_blocked(g.player_rect(np).grow(3.0)):
				parent[next] = next   # visitado e bloqueado
				continue
			if avoid_radiation and _in_radiation(np):
				parent[next] = next
				continue
			parent[next] = cell
			queue.append(next)
	return []
