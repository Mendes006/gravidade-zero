extends "res://tests/autotest.gd"
## Modo demonstração: o robô joga em tempo real e com calma, para gravar
## vídeo com o Movie Maker da Godot (imagem e som do próprio jogo).
##
##   godot --path . --write-movie demo.avi --fixed-fps 30 -- --demo=1,2 --tour
##
## --demo=N,N  fases a jogar, em ordem (1 a 5). A fase 1 começa pela abertura.
## --tour      antes de jogar, passeia pelo menu (Como jogar, fases, opções).
## --erra      responde errado uma vez no primeiro terminal (mostra a dica).
## --final     depois da fase 5, mostra o final e os créditos.

var queue: Array = []
var tour: bool = false
var wrong_once: bool = false
var show_ending: bool = false
var playing: bool = false
var path: Array = []
var path_for: String = ""
var repath: int = 0
var pause_left: float = 0.0
var last_objective: int = -1
var puzzle_time: float = 0.0
var puzzle_wrong_done: bool = false


func _ready() -> void:
	g = get_parent()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--demo="):
			for part in arg.trim_prefix("--demo=").split(","):
				if part.strip_edges().is_valid_int():
					queue.append(clampi(int(part) - 1, 0, g.levels.size() - 1))
		elif arg == "--tour":
			tour = true
		elif arg == "--erra":
			wrong_once = true
		elif arg == "--final":
			show_ending = true
	if queue.is_empty():
		queue = [0]
	call_deferred("_run_demo")


func _sec(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _key(code: int, then_wait: float = 0.35) -> void:
	g.on_key(code)
	await _sec(then_wait)


## Desce/sobe no menu até o item, como uma pessoa faria.
func _goto_item(id: String) -> void:
	var target: int = g.menu_items.find(id)
	if target < 0:
		return
	while g.menu_index != target:
		await _key(KEY_DOWN if g.menu_index < target else KEY_UP, 0.4)
	await _sec(0.6)


func _run_demo() -> void:
	await _sec(3.0)
	if tour:
		await _tour()
	var prev: int = -1
	for level_i in queue:
		if prev < 0:
			if level_i == 0:
				await _goto_item("new")
				await _key(KEY_ENTER, 0.2)
			else:
				g.start_run(level_i, false)
		elif level_i == prev + 1 and g.state == g.State.LEVEL_DONE:
			await _key(KEY_ENTER, 0.2)
		else:
			g.begin_level(level_i)
		await _play_story()
		if g.state != g.State.PLAY:
			break
		await _sec(2.5)              # tempo para ver o HUD e o tutorial
		_start_playing()
		while g.state == g.State.PLAY:
			await get_tree().process_frame
		playing = false
		g.bot_active = false
		await _sec(6.0)
		if g.state == g.State.GAME_OVER:
			break
		prev = level_i
	if show_ending and g.state == g.State.LEVEL_DONE and prev == g.levels.size() - 1:
		await _key(KEY_ENTER, 0.2)
		await _play_story()
		await _sec(8.0)
		await _key(KEY_ENTER, 9.0)
	await _sec(1.0)
	get_tree().quit()


func _tour() -> void:
	await _goto_item("help")
	await _key(KEY_ENTER, 12.0)
	await _key(KEY_ENTER, 1.2)
	await _goto_item("select")
	await _key(KEY_ENTER, 2.5)
	await _key(KEY_RIGHT, 1.0)
	await _key(KEY_RIGHT, 1.5)
	await _key(KEY_ESCAPE, 1.2)
	await _goto_item("options")
	await _key(KEY_ENTER, 5.0)
	await _key(KEY_ESCAPE, 1.5)


## Deixa cada fala aparecer inteira e dá tempo de leitura.
func _play_story() -> void:
	while g.state == g.State.STORY:
		var line: String = g.story_lines[g.story_index]["text"]
		if int(g.story_chars) >= line.length():
			await _sec(2.2 + line.length() * 0.02)
			if g.state == g.State.STORY:
				g.on_key(KEY_ENTER)
		await get_tree().process_frame


func _start_playing() -> void:
	path = []
	path_for = ""
	last_objective = g.objective_index
	pause_left = 0.0
	playing = true


func _process(delta: float) -> void:
	if not playing or g.state != g.State.PLAY:
		return
	g.bot_active = true
	g.bot_dir = Vector2.ZERO
	g.bot_shift = false
	if not g.puzzle.is_empty():
		_puzzle_step(delta)
		return
	puzzle_time = 0.0
	if g.objective_index != last_objective:
		last_objective = g.objective_index
		if float(g.level["countdown"]) <= 0.0:
			pause_left = 1.3            # respira entre um objetivo e outro
	if pause_left > 0.0:
		pause_left -= delta
		return
	var list: Array = g.level["objectives"]
	if g.objective_index >= list.size():
		return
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
			path = _find_path(target, reach, false)
		path_for = id
		repath = 20 if g.player_floating else 45
	if path.is_empty():
		return
	while path.size() > 1 and g.player_pos.distance_to(path[0]) < 14.0:
		path.pop_front()
	var aim: Vector2 = path[min(1, path.size() - 1)]
	var to_aim: Vector2 = aim - g.player_pos
	if g.player_floating:
		var wanted: Vector2 = to_aim.normalized() * min(150.0, to_aim.length() * 2.0 + 30.0)
		var steer: Vector2 = wanted - g.player_vel
		if steer.length() > 18.0:
			g.bot_dir = steer.normalized()
		g.bot_shift = g.player_vel.length() > 170.0
	elif to_aim.length() > 2.0:
		g.bot_dir = to_aim.normalized()
		g.bot_shift = g.tutorial_step == 1     # mostra a corrida no tutorial
	if is_device and g.player_pos.distance_to(target) < g.INTERACT_RANGE - 6.0:
		var near: Dictionary = g.nearest_interactable()
		if not near.is_empty() and near["type"] == "device" and near["ref"]["id"] == id:
			g.bot_dir = Vector2.ZERO
			g.interact()
			path = []
			pause_left = 0.5


## Lê o terminal com calma, move a seleção e responde.
func _puzzle_step(delta: float) -> void:
	puzzle_time += delta
	var correct: int = int(g.puzzle["correct"])
	var choice: int = correct
	if wrong_once and not puzzle_wrong_done:
		choice = (correct + 1) % 3
	var steps_done: int = int((puzzle_time - 2.5) / 0.6)
	if puzzle_time > 2.5 and g.puzzle_sel != choice and fmod(puzzle_time - 2.5, 0.6) < delta:
		g.on_key(KEY_RIGHT)
	if puzzle_time > 4.0 and g.puzzle_sel == choice and steps_done >= 0:
		if choice != correct:
			puzzle_wrong_done = true
		g.on_key(KEY_ENTER)
		puzzle_time = -1.5 if choice != correct else 0.0   # lê a dica antes de tentar de novo
