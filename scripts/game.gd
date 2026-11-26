extends Node2D
## Gravidade Zero - controlador principal.
##
## Guarda todo o estado do jogo e as regras. Não desenha nada: os nós filhos
## World (cenário), Hud (interface da fase) e Screens (menus e telas) leem
## este estado e desenham. O nó Audio toca músicas e efeitos.
##
## Fluxo: MENU -> STORY (história) -> PLAY -> LEVEL_DONE -> STORY -> PLAY ...
##        -> ENDING -> CREDITS -> MENU

const Pal = preload("res://scripts/palette.gd")
const LevelData = preload("res://scripts/level_data.gd")
const SaveData = preload("res://scripts/save_data.gd")
const Kit = preload("res://scripts/draw_kit.gd")

enum State { MENU, LEVEL_SELECT, HELP, OPTIONS, CREDITS, STORY, PLAY, PAUSE, LEVEL_DONE, GAME_OVER, ENDING }

const W: int = 1280
const H: int = 720
const VERSION: String = "2.0"

const WALK_SPEED: float = 175.0
const RUN_SPEED: float = 265.0
const PLAYER_SIZE: Vector2 = Vector2(30, 38)
const INTERACT_RANGE: float = 62.0
const PICKUP_RANGE: float = 32.0
const ZERO_G_ACCEL: float = 330.0
const ZERO_G_MAX: float = 250.0
const ZERO_G_BRAKE: float = 560.0
const RADIATION_DAMAGE: float = 13.0
const LASER_DAMAGE: float = 10.0
const DRONE_DAMAGE: float = 12.0
const DEBRIS_DAMAGE: float = 7.0
const WRONG_ANSWER_DAMAGE: float = 8.0
const HIT_RADIUS: float = 30.0
const LOW_OXYGEN: float = 25.0

@onready var audio: Node = $Audio
@onready var world: Node2D = $World
@onready var hud: Node2D = $Hud
@onready var screens: Node2D = $Screens

# ---------------------------------------------------------------- estado geral
var state: int = State.MENU
var return_state: int = State.MENU   # para onde Ajuda/Opções/Créditos voltam
var anim_time: float = 0.0
var fade: float = 1.0                # 1 = tela preta, 0 = visível
var save: RefCounted
var levels: Array = []

var menu_items: Array = []
var menu_index: int = 0
var reset_armed: bool = false        # "Apagar progresso" pede confirmação

# ---------------------------------------------------------------- história
var story_lines: Array = []
var story_index: int = 0
var story_chars: float = 0.0
var story_then: String = ""

# ---------------------------------------------------------------- partida
var level_index: int = 0
var level: Dictionary = {}
var level_loaded: bool = false
var flags: Dictionary = {}           # tudo que já foi feito na fase
var collected: Dictionary = {}       # itens coletados
var counters: Dictionary = {}        # tipo de item -> quantidade coletada
var counter_totals: Dictionary = {}  # tipo de item -> total na fase
var entity_pos: Dictionary = {}      # id -> posição (para o marcador de objetivo)
var objective_index: int = 0
var objective_flash: float = 0.0

var player_pos: Vector2 = Vector2.ZERO
var player_vel: Vector2 = Vector2.ZERO
var player_facing: float = 1.0
var player_moving: bool = false
var player_running: bool = false
var player_floating: bool = false
var player_braking: bool = false

var oxygen: float = 100.0
var suit_energy: float = 100.0
var level_time: float = 0.0
var countdown: float = 0.0
var score: int = 0
var score_at_level_start: int = 0
var level_score: int = 0
var wrong_answers: int = 0
var hits: int = 0
var logs_in_level: int = 0
var last_damage: String = ""
var lose_reason: String = ""
var result: Dictionary = {}          # resumo exibido na tela de fase concluída
var run_total_stars: int = 0

var hurt_timer: float = 0.0
var shake: float = 0.0
var screen_flash: float = 0.0
var light: float = 1.0               # 0 = fase escura, 1 = luzes acesas
var footstep_timer: float = 0.0
var thrust_timer: float = 0.0
var alarm_timer: float = 0.0
var radiation_tick: float = 0.0

var drones: Array = []
var gate_open: Dictionary = {}       # id da porta -> 0..1 (animação)
var device_flash: Dictionary = {}    # id do dispositivo -> tempo de brilho
var particles: Array = []
var feedbacks: Array = []

var message: String = ""
var message_who: String = ""
var message_timer: float = 0.0
var hints_shown: Dictionary = {}

var tutorial_step: int = -1          # -1 = sem tutorial
var tutorial_moved: float = 0.0
var tutorial_ran: float = 0.0
var tutorial_timer: float = 0.0

var puzzle: Dictionary = {}          # terminal aberto (vazio = nenhum)
var puzzle_sel: int = 0

# usado só pelo teste automático: um robô joga no lugar do teclado
var bot_active: bool = false
var bot_dir: Vector2 = Vector2.ZERO
var bot_shift: bool = false


func _ready() -> void:
	randomize()
	Kit.setup()
	levels = LevelData.all()
	save = SaveData.new()
	for arg in OS.get_cmdline_user_args():
		if arg == "--autotest" or arg.begins_with("--demo"):
			save.enabled = false        # testes e gravações começam do zero
	save.load_file()
	audio.music_volume = save.music_volume
	audio.sfx_volume = save.sfx_volume
	audio.apply_volumes()
	_apply_fullscreen()
	go_to_menu()
	if "--autotest" in OS.get_cmdline_user_args():
		var tester: Node = load("res://tests/autotest.gd").new()
		tester.name = "Autotest"
		add_child(tester)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--demo"):
				var demo: Node = load("res://tests/demo.gd").new()
				demo.name = "Demo"
				add_child(demo)
				break


func _exit_tree() -> void:
	Kit.release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAY and not has_node("Demo"):
		_open_pause()


# ================================================================== LOOP
func _process(delta: float) -> void:
	delta = min(delta, 0.05)
	anim_time += delta
	fade = max(0.0, fade - delta * 2.2)
	objective_flash = max(0.0, objective_flash - delta)
	screen_flash = max(0.0, screen_flash - delta)
	shake = max(0.0, shake - delta * 2.5)

	if state == State.STORY:
		_update_story(delta)
	elif state == State.PLAY:
		if puzzle.is_empty():
			_update_play(delta)
	_update_particles(delta)
	_update_feedbacks(delta)

	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 9.0 if shake > 0.0 else Vector2.ZERO
	world.queue_redraw()
	hud.queue_redraw()
	screens.queue_redraw()


func _update_play(delta: float) -> void:
	level_time += delta
	message_timer = max(0.0, message_timer - delta)
	hurt_timer = max(0.0, hurt_timer - delta)

	_handle_movement(delta)
	_update_drones(delta)
	_update_doors(delta)
	_collect_items()
	_check_hazards(delta)
	_check_hints()
	_update_tutorial(delta)
	_update_objective()

	var target_light: float = 0.0 if is_dark() else 1.0
	light = move_toward(light, target_light, delta * 1.2)

	var drain: float = float(level["o2_drain"])
	if save.relaxed_mode:
		drain *= 0.5
	oxygen = max(0.0, oxygen - drain * delta)

	if oxygen < LOW_OXYGEN:
		alarm_timer -= delta
		if alarm_timer <= 0.0:
			alarm_timer = 1.5
			audio.play("alarme")

	if countdown > 0.0:
		countdown = max(0.0, countdown - delta * (0.5 if save.relaxed_mode else 1.0))
		if countdown <= 0.0:
			_lose("reactor")
			return

	if oxygen <= 0.0:
		_lose("o2")
		return

	# a saída também funciona encostando nela, sem apertar E
	var ex: Dictionary = level["exit"]
	if flags.has(ex["need"]) and player_pos.distance_to(ex["pos"]) < 24.0:
		_complete_level()


# ================================================================== ENTRADA
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if key_event.pressed and not key_event.echo:
			var code: int = key_event.keycode
			if code == 0:
				code = key_event.physical_keycode
			on_key(code)
	elif event is InputEventMouseMotion:
		_mouse_hover(get_viewport().get_mouse_position())
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_click(get_viewport().get_mouse_position())


func on_key(code: int) -> void:
	if code == KEY_F11:
		save.fullscreen = not save.fullscreen
		_apply_fullscreen()
		save.save_file()
		return
	var confirm: bool = code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE
	var back: bool = code == KEY_ESCAPE or code == KEY_BACKSPACE
	match state:
		State.MENU, State.PAUSE, State.GAME_OVER, State.OPTIONS:
			_menu_key(code, confirm, back)
		State.LEVEL_SELECT:
			if code == KEY_LEFT or code == KEY_A:
				_menu_move(-1)
			elif code == KEY_RIGHT or code == KEY_D:
				_menu_move(1)
			elif confirm:
				_menu_activate()
			elif back:
				go_to_menu()
		State.HELP, State.CREDITS:
			if confirm or back or code == KEY_H:
				_close_overlay()
		State.STORY:
			if back:
				_finish_story()
			elif confirm or code == KEY_E:
				_advance_story()
		State.PLAY:
			_play_key(code, confirm, back)
		State.LEVEL_DONE:
			if confirm:
				_after_level_done()
		State.ENDING:
			if confirm or back:
				return_state = State.MENU
				state = State.CREDITS
				audio.play("acao")


func _menu_key(code: int, confirm: bool, back: bool) -> void:
	if code == KEY_UP or code == KEY_W:
		_menu_move(-1)
	elif code == KEY_DOWN or code == KEY_S:
		_menu_move(1)
	elif code == KEY_LEFT or code == KEY_A:
		_menu_adjust(-1)
	elif code == KEY_RIGHT or code == KEY_D:
		_menu_adjust(1)
	elif confirm:
		_menu_activate()
	elif back:
		if state == State.PAUSE:
			_resume()
		elif state == State.OPTIONS:
			_close_overlay()
	elif code == KEY_P and state == State.PAUSE:
		_resume()
	elif code == KEY_R and state == State.GAME_OVER:
		restart_level()


func _play_key(code: int, confirm: bool, back: bool) -> void:
	if not puzzle.is_empty():
		if code == KEY_1 or code == KEY_KP_1:
			answer_puzzle(0)
		elif code == KEY_2 or code == KEY_KP_2:
			answer_puzzle(1)
		elif code == KEY_3 or code == KEY_KP_3:
			answer_puzzle(2)
		elif code == KEY_LEFT or code == KEY_A:
			puzzle_sel = posmod(puzzle_sel - 1, 3)
			audio.play("ui_mover")
		elif code == KEY_RIGHT or code == KEY_D:
			puzzle_sel = posmod(puzzle_sel + 1, 3)
			audio.play("ui_mover")
		elif confirm:
			answer_puzzle(puzzle_sel)
		elif back or code == KEY_E:
			puzzle = {}
			say("Terminal fechado. Volte quando quiser.", 1.8)
		return
	if code == KEY_E:
		interact()
	elif code == KEY_P or back:
		_open_pause()
	elif code == KEY_H:
		return_state = State.PLAY
		state = State.HELP


func _mouse_hover(pos: Vector2) -> void:
	if state == State.PLAY and not puzzle.is_empty():
		for i in range(3):
			if puzzle_option_rect(i).has_point(pos) and puzzle_sel != i:
				puzzle_sel = i
		return
	var rects: Array = menu_rects()
	for i in range(rects.size()):
		var r: Rect2 = rects[i]
		if r.has_point(pos) and menu_index != i:
			menu_index = i
			audio.play("ui_mover")


func _mouse_click(pos: Vector2) -> void:
	if state == State.PLAY:
		if not puzzle.is_empty():
			for i in range(3):
				if puzzle_option_rect(i).has_point(pos):
					answer_puzzle(i)
		return
	var rects: Array = menu_rects()
	if rects.is_empty():
		on_key(KEY_ENTER)   # histórias e telas de resultado avançam com clique
		return
	for i in range(rects.size()):
		var r: Rect2 = rects[i]
		if r.has_point(pos):
			menu_index = i
			_menu_activate()
			return


# ================================================================== MENUS
func go_to_menu() -> void:
	state = State.MENU
	level_loaded = false
	puzzle = {}
	menu_items = []
	if save.unlocked > 1:
		menu_items.append("continue")
	menu_items.append_array(["new", "select", "help", "options", "credits"])
	if not OS.has_feature("web"):
		menu_items.append("quit")
	menu_index = 0
	fade = 1.0
	audio.play_music("musica_ambiente")


func menu_label(id: String) -> String:
	match id:
		"continue": return "Continuar  (Fase %d)" % min(save.unlocked, levels.size())
		"new": return "Nova missão"
		"select": return "Selecionar fase"
		"help": return "Como jogar"
		"options": return "Opções"
		"credits": return "Créditos"
		"quit": return "Sair"
		"resume": return "Continuar"
		"restart": return "Reiniciar fase"
		"menu": return "Menu principal"
		"retry": return "Tentar de novo"
		"music": return "Volume da música"
		"sfx": return "Volume dos efeitos"
		"relaxed": return "Modo tranquilo (O2 dura o dobro)"
		"fullscreen": return "Tela cheia (F11)"
		"reset": return "Confirmar: apagar tudo?" if reset_armed else "Apagar progresso salvo"
		"back": return "Voltar"
	return id


## Retângulos clicáveis do menu atual (mesma conta usada para desenhar).
func menu_rects() -> Array:
	var rects: Array = []
	var n: int = menu_items.size()
	match state:
		State.MENU:
			for i in range(n):
				rects.append(Rect2(110, 330 + i * 48, 360, 40))
		State.PAUSE:
			for i in range(n):
				rects.append(Rect2(460, 262 + i * 52, 360, 42))
		State.GAME_OVER:
			for i in range(n):
				rects.append(Rect2(460, 452 + i * 52, 360, 42))
		State.OPTIONS:
			for i in range(n):
				rects.append(Rect2(340, 212 + i * 62, 600, 50))
		State.LEVEL_SELECT:
			var card_w: float = 216.0
			var gap: float = 18.0
			var x0: float = (W - (n * card_w + (n - 1) * gap)) / 2.0
			for i in range(n):
				rects.append(Rect2(x0 + i * (card_w + gap), 210, card_w, 330))
	return rects


func _menu_move(dir: int) -> void:
	if menu_items.is_empty():
		return
	menu_index = posmod(menu_index + dir, menu_items.size())
	reset_armed = false
	audio.play("ui_mover")


func _menu_adjust(dir: int) -> void:
	if state != State.OPTIONS:
		return
	var id: String = menu_items[menu_index]
	if id == "music":
		save.music_volume = clampf(snappedf(save.music_volume + dir * 0.1, 0.1), 0.0, 1.0)
	elif id == "sfx":
		save.sfx_volume = clampf(snappedf(save.sfx_volume + dir * 0.1, 0.1), 0.0, 1.0)
	elif id == "relaxed" or id == "fullscreen":
		_menu_activate()
		return
	else:
		return
	audio.music_volume = save.music_volume
	audio.sfx_volume = save.sfx_volume
	audio.apply_volumes()
	audio.play("ui_mover")
	save.save_file()


func _menu_activate() -> void:
	if menu_items.is_empty():
		return
	var id: String = menu_items[menu_index]
	audio.play("acao")
	match id:
		"continue":
			start_run(min(save.unlocked, levels.size()) - 1, false)
		"new":
			start_run(0, true)
		"select":
			state = State.LEVEL_SELECT
			menu_items = []
			for i in range(levels.size()):
				menu_items.append("level_%d" % i)
			menu_index = clampi(save.unlocked - 1, 0, levels.size() - 1)
		"help":
			return_state = state
			state = State.HELP
		"options":
			_open_options()
		"credits":
			return_state = State.MENU
			state = State.CREDITS
		"quit":
			get_tree().quit()
		"resume":
			_resume()
		"restart", "retry":
			restart_level()
		"menu":
			go_to_menu()
		"relaxed":
			save.relaxed_mode = not save.relaxed_mode
			save.save_file()
		"fullscreen":
			save.fullscreen = not save.fullscreen
			_apply_fullscreen()
			save.save_file()
		"reset":
			if reset_armed:
				save.reset_progress()
				reset_armed = false
				audio.play("erro")
			else:
				reset_armed = true
		"back":
			_close_overlay()
		_:
			if id.begins_with("level_"):
				var idx: int = int(id.trim_prefix("level_"))
				if idx < save.unlocked:
					start_run(idx, false)
				else:
					audio.play("erro")


func _open_options() -> void:
	return_state = state
	state = State.OPTIONS
	reset_armed = false
	menu_items = ["music", "sfx", "relaxed", "fullscreen"]
	if return_state == State.MENU:
		menu_items.append("reset")
	menu_items.append("back")
	menu_index = 0


func _open_pause() -> void:
	state = State.PAUSE
	menu_items = ["resume", "restart", "help", "options", "menu"]
	menu_index = 0
	audio.play("acao")


func _resume() -> void:
	state = State.PLAY
	audio.play("acao")


## Fecha Ajuda/Opções/Créditos e volta para a tela de onde veio.
func _close_overlay() -> void:
	audio.play("acao")
	reset_armed = false
	if return_state == State.PAUSE:
		_open_pause()
	elif return_state == State.PLAY:
		state = State.PLAY
	else:
		go_to_menu()
		fade = 0.0


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return
	var mode: int = DisplayServer.WINDOW_MODE_FULLSCREEN if save.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


# ================================================================== HISTÓRIA
func start_story(lines: Array, then: String) -> void:
	story_then = then
	if lines.is_empty():
		_finish_story()
		return
	story_lines = lines
	story_index = 0
	story_chars = 0.0
	state = State.STORY


func _update_story(delta: float) -> void:
	var line: String = story_lines[story_index]["text"]
	var before: int = int(story_chars)
	story_chars = min(float(line.length()), story_chars + delta * 42.0)
	if int(story_chars) != before and int(story_chars) % 3 == 0:
		audio.play("texto", 1.0 if story_lines[story_index]["who"] == LevelData.AI else 0.8)


func _advance_story() -> void:
	var line: String = story_lines[story_index]["text"]
	if int(story_chars) < line.length():
		story_chars = float(line.length())   # 1o toque: mostra a fala inteira
		return
	story_index += 1
	story_chars = 0.0
	if story_index >= story_lines.size():
		_finish_story()


func _finish_story() -> void:
	story_lines = []
	match story_then:
		"begin":
			begin_level(0)
		"play":
			state = State.PLAY
			say(current_objective_text(), 4.0)
		"next":
			score_at_level_start = score
			begin_level(level_index + 1)
		"ending":
			state = State.ENDING
			audio.play("vitoria")
		_:
			go_to_menu()


# ================================================================== FASES
func start_run(index: int, with_prologue: bool) -> void:
	score = 0
	score_at_level_start = 0
	run_total_stars = 0
	if with_prologue:
		level_loaded = false
		fade = 1.0
		start_story(LevelData.PROLOGUE, "begin")
	else:
		begin_level(index)


func begin_level(index: int) -> void:
	load_level(index)
	audio.play_music("musica_tensao" if float(level["countdown"]) > 0.0 else "musica_ambiente")
	start_story(level["intro"], "play")


func restart_level() -> void:
	load_level(level_index)
	state = State.PLAY
	say(current_objective_text(), 3.0)
	audio.play_music("musica_tensao" if float(level["countdown"]) > 0.0 else "musica_ambiente")


func load_level(index: int) -> void:
	level_index = clampi(index, 0, levels.size() - 1)
	level = levels[level_index]
	level_loaded = true
	flags = {}
	collected = {}
	counters = {}
	counter_totals = {}
	entity_pos = {}
	for it in level["items"]:
		var kind: String = it["kind"]
		counter_totals[kind] = int(counter_totals.get(kind, 0)) + 1
		entity_pos[it["id"]] = it["pos"]
	for d in level["devices"]:
		entity_pos[d["id"]] = d["pos"]
	entity_pos["exit"] = level["exit"]["pos"]

	player_pos = level["start"]
	player_vel = Vector2.ZERO
	player_facing = 1.0
	player_moving = false
	player_running = false
	player_floating = false
	player_braking = false

	oxygen = 100.0
	suit_energy = 100.0
	level_time = 0.0
	countdown = float(level["countdown"])
	score = score_at_level_start
	level_score = 0
	wrong_answers = 0
	hits = 0
	logs_in_level = 0
	last_damage = ""
	lose_reason = ""
	hurt_timer = 0.0
	shake = 0.0
	screen_flash = 0.0
	alarm_timer = 0.0
	objective_index = 0
	objective_flash = 0.0
	light = 0.0 if is_dark() else 1.0

	gate_open = {}
	device_flash = {}
	particles = []
	feedbacks = []
	hints_shown = {}
	puzzle = {}
	message = ""
	message_timer = 0.0
	fade = 1.0

	tutorial_step = 0 if level.get("tutorial", false) else -1
	tutorial_moved = 0.0
	tutorial_ran = 0.0
	tutorial_timer = 0.0

	drones = []
	for d in level["drones"]:
		drones.append(_make_drone(d))


func _complete_level() -> void:
	if state != State.PLAY:
		return
	flags["exit"] = true
	var o2_bonus: int = int(oxygen) * 2
	var time_bonus: int = int(max(0.0, float(level["par_time"]) - level_time)) * 3
	var stars: int = 1
	if oxygen >= 30.0:
		stars = 2
	if oxygen >= 50.0 and wrong_answers == 0 and hits <= 1:
		stars = 3
	add_score(100 + o2_bonus + time_bonus)
	run_total_stars += stars
	result = {
		"o2_bonus": o2_bonus, "time_bonus": time_bonus, "stars": stars,
		"time": level_time, "level_score": level_score, "wrong": wrong_answers, "hits": hits,
		"logs": logs_in_level, "logs_total": int(counter_totals.get("log", 0)),
		"best": level_score > int(save.best_scores.get(level_index, 0)),
	}
	save.register_result(level_index, level_score, stars, levels.size())
	state = State.LEVEL_DONE
	audio.play("vitoria")
	burst(player_pos, Pal.GREEN, 26)


func _after_level_done() -> void:
	audio.play("acao")
	if level_index >= levels.size() - 1:
		level_loaded = false
		fade = 1.0
		audio.play_music("musica_ambiente")
		start_story(LevelData.ENDING, "ending")
	else:
		start_story(level["outro"], "next")


func _lose(reason: String) -> void:
	lose_reason = reason
	state = State.GAME_OVER
	puzzle = {}
	menu_items = ["retry", "menu"]
	menu_index = 0
	shake = 0.6
	audio.play("derrota")


# ================================================================== MOVIMENTO
func _handle_movement(delta: float) -> void:
	if bot_active:
		move_player(bot_dir, bot_shift, delta)
		return
	var dir: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if dir.length() > 0.0:
		dir = dir.normalized()
	move_player(dir, Input.is_key_pressed(KEY_SHIFT), delta)


## Move o jogador. Separado da leitura do teclado para o teste automático usar.
func move_player(dir: Vector2, shift: bool, delta: float) -> void:
	var was_floating: bool = player_floating
	player_floating = in_zero_g(player_pos)
	if was_floating and not player_floating:
		player_vel = Vector2.ZERO
	player_moving = dir.length() > 0.0
	player_running = false
	player_braking = false
	if dir.x != 0.0:
		player_facing = signf(dir.x)
	var before: Vector2 = player_pos

	if player_floating:
		_move_zero_g(dir, shift, delta)
	else:
		if player_moving:
			var speed: float = WALK_SPEED
			if shift and suit_energy > 5.0:
				speed = RUN_SPEED
				player_running = true
				suit_energy = max(0.0, suit_energy - 22.0 * delta)
			else:
				suit_energy = min(100.0, suit_energy + 13.0 * delta)
			player_pos = _slide(player_pos, player_pos + dir * speed * delta)
			footstep_timer -= delta
			if footstep_timer <= 0.0:
				audio.play("passos", randf_range(0.9, 1.1))
				footstep_timer = 0.22 if player_running else 0.32
		else:
			suit_energy = min(100.0, suit_energy + 18.0 * delta)

	var moved: float = before.distance_to(player_pos)
	tutorial_moved += moved
	if player_running:
		tutorial_ran += delta


func _move_zero_g(dir: Vector2, shift: bool, delta: float) -> void:
	if player_moving:
		player_vel += dir * ZERO_G_ACCEL * delta
		thrust_timer -= delta
		if thrust_timer <= 0.0:
			thrust_timer = 0.16
			audio.play("propulsor", randf_range(0.9, 1.2))
			_spawn_particle(player_pos - dir * 18.0, -dir * 70.0 + Vector2(randf_range(-20, 20), randf_range(-20, 20)), 0.5, Pal.CYAN_SOFT, 3.0)
	if shift and suit_energy > 1.0 and player_vel.length() > 4.0:
		player_braking = true
		player_vel = player_vel.move_toward(Vector2.ZERO, ZERO_G_BRAKE * delta)
		suit_energy = max(0.0, suit_energy - 16.0 * delta)
	else:
		player_vel *= max(0.0, 1.0 - 0.25 * delta)
		suit_energy = min(100.0, suit_energy + 10.0 * delta)
	if player_vel.length() > ZERO_G_MAX:
		player_vel = player_vel.normalized() * ZERO_G_MAX

	var try_x: Vector2 = player_pos + Vector2(player_vel.x * delta, 0)
	if is_blocked(player_rect(try_x)):
		if abs(player_vel.x) > 70.0:
			audio.play("passos", 0.6)
		player_vel.x = -player_vel.x * 0.45
	else:
		player_pos = try_x
	var try_y: Vector2 = player_pos + Vector2(0, player_vel.y * delta)
	if is_blocked(player_rect(try_y)):
		if abs(player_vel.y) > 70.0:
			audio.play("passos", 0.6)
		player_vel.y = -player_vel.y * 0.45
	else:
		player_pos = try_y


func _slide(old_pos: Vector2, new_pos: Vector2) -> Vector2:
	if not is_blocked(player_rect(new_pos)):
		return new_pos
	var try_x: Vector2 = Vector2(new_pos.x, old_pos.y)
	if not is_blocked(player_rect(try_x)):
		return try_x
	var try_y: Vector2 = Vector2(old_pos.x, new_pos.y)
	if not is_blocked(player_rect(try_y)):
		return try_y
	return old_pos


func player_rect(pos: Vector2) -> Rect2:
	return Rect2(pos - PLAYER_SIZE / 2.0, PLAYER_SIZE)


func is_blocked(r: Rect2) -> bool:
	# o retângulo inteiro precisa estar sobre piso (cantos e meios das bordas)
	var e: Vector2 = r.position + r.size - Vector2(0.5, 0.5)
	var p: Vector2 = r.position
	var c: Vector2 = r.get_center()
	for pt in [p, Vector2(e.x, p.y), Vector2(p.x, e.y), e, Vector2(c.x, p.y), Vector2(c.x, e.y), Vector2(p.x, c.y), Vector2(e.x, c.y)]:
		if not _on_floor(pt):
			return true
	for s in level["solids"]:
		var solid: Rect2 = s["rect"]
		if r.intersects(solid):
			return true
	for g in level["gates"]:
		if not flags.has(g["flag"]):
			var gate: Rect2 = g["rect"]
			if r.intersects(gate):
				return true
	return false


func _on_floor(pt: Vector2) -> bool:
	for z in level["zones"]:
		var zone: Rect2 = z
		if zone.has_point(pt):
			return true
	return false


func in_zero_g(pos: Vector2) -> bool:
	var off_flag: String = level["zero_g_off_flag"]
	if off_flag != "" and flags.has(off_flag):
		return false
	for z in level["zero_g"]:
		var zone: Rect2 = z
		if zone.has_point(pos):
			return true
	return false


func is_dark() -> bool:
	var flag: String = level.get("dark_until", "")
	return flag != "" and not flags.has(flag)


# ================================================================== PERIGOS
func _make_drone(d: Dictionary) -> Dictionary:
	var pts: Array = d["path"]
	var loop: bool = d.get("loop", false)
	var seg: Array = []
	var total: float = 0.0
	var n: int = pts.size() if loop else pts.size() - 1
	for i in range(n):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		seg.append(a.distance_to(b))
		total += a.distance_to(b)
	return {"points": pts, "seg": seg, "total": total, "loop": loop, "dist": 0.0, "speed": float(d["speed"]),
		"kind": d["kind"], "off_flag": d["off_flag"], "pos": pts[0], "dir": Vector2.RIGHT, "active": true}


func _update_drones(delta: float) -> void:
	for d in drones:
		var off_flag: String = d["off_flag"]
		if off_flag != "" and flags.has(off_flag):
			d["active"] = false
			continue
		d["dist"] = float(d["dist"]) + float(d["speed"]) * delta
		var total: float = d["total"]
		var u: float = fmod(float(d["dist"]), total) if d["loop"] else pingpong(float(d["dist"]), total)
		var pts: Array = d["points"]
		var seg: Array = d["seg"]
		var old: Vector2 = d["pos"]
		for i in range(seg.size()):
			var len_i: float = seg[i]
			if u <= len_i or i == seg.size() - 1:
				var a: Vector2 = pts[i]
				var b: Vector2 = pts[(i + 1) % pts.size()]
				d["pos"] = a.lerp(b, clampf(u / max(len_i, 0.001), 0.0, 1.0))
				break
			u -= len_i
		var step: Vector2 = Vector2(d["pos"]) - old
		if step.length() > 0.01:
			d["dir"] = step.normalized()


func laser_state(l: Dictionary) -> int:
	## 0 = apagado, 1 = aviso (vai acender), 2 = aceso
	var off_flag: String = l["off_flag"]
	if off_flag != "" and flags.has(off_flag):
		return 0
	var period: float = l["period"]
	var t: float = fmod(level_time + float(l["phase"]), period)
	if t < float(l["on"]):
		return 2
	if t > period - 0.45:
		return 1
	return 0


func _check_hazards(delta: float) -> void:
	var pr: Rect2 = player_rect(player_pos)
	var in_radiation: bool = false
	for r in level["radiation"]:
		var zone: Rect2 = r
		if pr.intersects(zone):
			in_radiation = true
	if in_radiation:
		var dmg: float = RADIATION_DAMAGE * (0.5 if save.relaxed_mode else 1.0)
		oxygen = max(0.0, oxygen - dmg * delta)
		last_damage = "radiation"
		radiation_tick -= delta
		if radiation_tick <= 0.0:
			radiation_tick = 0.35
			audio.play("laser", 0.5)
			screen_flash = max(screen_flash, 0.12)
			_spawn_particle(player_pos + Vector2(randf_range(-14, 14), randf_range(-18, 18)), Vector2(0, -40), 0.6, Pal.RED, 3.0)

	for l in level["lasers"]:
		if laser_state(l) == 2:
			var beam: Rect2 = l["rect"]
			if pr.intersects(beam):
				hurt(LASER_DAMAGE, beam.get_center(), "laser")

	for d in drones:
		if d["active"] and player_pos.distance_to(d["pos"]) < HIT_RADIUS:
			if d["kind"] == "drone":
				hurt(DRONE_DAMAGE, d["pos"], "drone")
			else:
				hurt(DEBRIS_DAMAGE, d["pos"], "debris")


func hurt(amount: float, from: Vector2, source: String) -> void:
	if hurt_timer > 0.0:
		return
	if save.relaxed_mode:
		amount *= 0.5
	oxygen = max(0.0, oxygen - amount)
	hurt_timer = 1.2
	hits += 1
	last_damage = source
	shake = 0.35
	screen_flash = 0.3
	audio.play("dano")
	feedback("-%d O2" % int(amount), player_pos + Vector2(-20, -40), Pal.RED)
	burst(player_pos, Pal.RED, 10)
	var push: Vector2 = (player_pos - from)
	if push.length() < 0.5:
		push = Vector2(-player_facing, 0)
	push = push.normalized()
	if player_floating:
		player_vel = push * 170.0
	else:
		player_pos = _slide(player_pos, player_pos + push * 26.0)


# ================================================================== ITENS E INTERAÇÃO
func _collect_items() -> void:
	for it in level["items"]:
		var id: String = it["id"]
		if collected.has(id):
			continue
		var need: String = it["need"]
		if need != "" and not flags.has(need):
			continue
		if player_pos.distance_to(it["pos"]) < PICKUP_RANGE:
			collect_item(it)


func collect_item(it: Dictionary) -> void:
	var id: String = it["id"]
	var kind: String = it["kind"]
	var pos: Vector2 = it["pos"]
	collected[id] = true
	flags[id] = true
	counters[kind] = int(counters.get(kind, 0)) + 1
	var have: int = counters[kind]
	var total: int = counter_totals[kind]
	if have >= total:
		flags[kind + "_all"] = true
	audio.play("coleta")
	match kind:
		"card":
			add_score(20)
			feedback("Cartão de acesso", pos, Pal.CYAN)
			burst(pos, Pal.CYAN, 12)
			say("Cartão azul coletado. Use-o no leitor da porta.", 3.0)
		"cell":
			add_score(15)
			feedback("Célula %d/%d" % [have, total], pos, Pal.YELLOW)
			burst(pos, Pal.YELLOW, 12)
			say("Célula de energia %d de %d." % [have, total], 2.2)
		"core":
			add_score(25)
			feedback("Núcleo %d/%d" % [have, total], pos, Pal.ORANGE)
			burst(pos, Pal.ORANGE, 14)
			say("Núcleo gravitacional %d de %d." % [have, total], 2.2)
		"o2":
			oxygen = min(100.0, oxygen + 30.0)
			add_score(10)
			feedback("+30 O2", pos, Pal.GREEN)
			burst(pos, Pal.GREEN, 12)
		"code":
			add_score(30)
			feedback("Código de escape", pos, Pal.PURPLE)
			burst(pos, Pal.PURPLE, 16)
			say("Código roxo copiado. Leve até o terminal.", 3.0)
		"log":
			add_score(40)
			logs_in_level += 1
			save.logs_found["%d:%s" % [level_index, id]] = true
			feedback("Registro encontrado +40", pos, Pal.CYAN_SOFT)
			burst(pos, Pal.CYAN_SOFT, 10)
			say(it["text"], 7.0, "REGISTRO")


## Dispositivo ou saída mais próximos, dentro do alcance da tecla E.
func nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	if not level_loaded:
		return best
	var best_d: float = INTERACT_RANGE
	for d in level["devices"]:
		var dist: float = player_pos.distance_to(d["pos"])
		if dist < best_d:
			best_d = dist
			best = {"type": "device", "ref": d, "pos": d["pos"], "prompt": d["prompt"]}
	var ex: Dictionary = level["exit"]
	if player_pos.distance_to(ex["pos"]) < best_d:
		best = {"type": "exit", "ref": ex, "pos": ex["pos"], "prompt": "entrar"}
	return best


func interact() -> void:
	var target: Dictionary = nearest_interactable()
	if target.is_empty():
		audio.play("interacao", 0.8)
		say("Nada para usar aqui. Siga a seta amarela.", 1.8)
		return
	audio.play("interacao")
	if tutorial_step == 2:
		tutorial_step = 3
	if target["type"] == "exit":
		var ex: Dictionary = target["ref"]
		if flags.has(ex["need"]):
			_complete_level()
		else:
			audio.play("erro")
			feedback("TRAVADO", ex["pos"] + Vector2(-30, -40), Pal.RED)
			say("Ainda travado. " + current_objective_text(), 2.5)
		return
	use_device(target["ref"])


func use_device(d: Dictionary) -> void:
	var pos: Vector2 = d["pos"]
	if flags.has(d["sets"]):
		say(d["done_msg"], 2.2)
		return
	var need: String = d["need"]
	if need != "" and not flags.has(need):
		audio.play("erro")
		feedback("BLOQUEADO", pos + Vector2(-36, -52), Pal.RED)
		say(d["need_msg"], 3.2)
		return
	match d["kind"]:
		"terminal":
			_open_puzzle(d)
		"generator", "stabilizer":
			var kind: String = d["count_kind"]
			var have: int = int(counters.get(kind, 0))
			var want: int = d["count"]
			if have < want:
				audio.play("erro")
				feedback("FALTAM %d" % (want - have), pos + Vector2(-34, -52), Pal.RED)
				var what: String = "células amarelas" if kind == "cell" else "núcleos gravitacionais"
				say("Ainda faltam %d %s (%d de %d)." % [want - have, what, have, want], 3.0)
			else:
				activate_device(d)
		_:
			activate_device(d)


func activate_device(d: Dictionary) -> void:
	var pos: Vector2 = d["pos"]
	flags[d["sets"]] = true
	device_flash[d["id"]] = 1.0
	add_score(50)
	feedback("OK", pos + Vector2(-10, -52), Pal.GREEN)
	burst(pos, Pal.GREEN, 18)
	say(d["ok_msg"], 3.5)
	if d["kind"] == "generator" or d["kind"] == "stabilizer":
		audio.play("energia")
		shake = 0.25
	else:
		audio.play("porta")


func _update_doors(delta: float) -> void:
	for g in level["gates"]:
		var id: String = g["id"]
		var target: float = 1.0 if flags.has(g["flag"]) else 0.0
		gate_open[id] = move_toward(float(gate_open.get(id, 0.0)), target, delta * 2.5)
	for id in device_flash.keys():
		device_flash[id] = max(0.0, float(device_flash[id]) - delta)


# ================================================================== TERMINAIS
func _open_puzzle(d: Dictionary) -> void:
	var pool: Array = LevelData.PUZZLES[int(d["tier"])]
	var q: Dictionary = pool[randi() % pool.size()]
	var options: Array = [q["answer"], q["wrong"][0], q["wrong"][1]]
	options.shuffle()
	puzzle = {
		"device": d, "title": d["title"], "eq": q["eq"], "options": options,
		"correct": options.find(q["answer"]), "hint": q["hint"], "explain": q["explain"],
		"feedback": "", "disabled": [],
	}
	puzzle_sel = 0
	audio.play("acao")


func puzzle_option_rect(i: int) -> Rect2:
	return Rect2(370 + i * 185, 350, 170, 70)


func answer_puzzle(i: int) -> void:
	if puzzle.is_empty():
		return
	var disabled: Array = puzzle["disabled"]
	if i in disabled:
		return
	puzzle_sel = i
	var d: Dictionary = puzzle["device"]
	if i == int(puzzle["correct"]):
		var explain: String = puzzle["explain"]
		puzzle = {}
		add_score(30)
		activate_device(d)
		say("Correto! %s %s" % [explain, d["ok_msg"]], 5.0)
	else:
		disabled.append(i)
		wrong_answers += 1
		oxygen = max(1.0, oxygen - WRONG_ANSWER_DAMAGE * (0.5 if save.relaxed_mode else 1.0))
		add_score(-5)
		screen_flash = 0.25
		shake = 0.2
		puzzle["feedback"] = "Não é esse. Dica: %s" % puzzle["hint"]
		audio.play("erro")
		for k in range(3):
			if not (k in disabled):
				puzzle_sel = k
				break


# ================================================================== OBJETIVOS E DICAS
func _update_objective() -> void:
	var list: Array = level["objectives"]
	var idx: int = list.size()
	for i in range(list.size()):
		if not flags.has(list[i]["done"]):
			idx = i
			break
	if idx != objective_index:
		objective_index = idx
		objective_flash = 1.0
		audio.play("sucesso")


func current_objective_text() -> String:
	if not level_loaded:
		return ""
	var list: Array = level["objectives"]
	if objective_index >= list.size():
		return "Fase concluída."
	var o: Dictionary = list[objective_index]
	var text: String = o["text"]
	# mostra o progresso das coletas: "Colete ... (1/3)"
	var done_flag: String = o["done"]
	if done_flag.ends_with("_all"):
		var kind: String = done_flag.trim_suffix("_all")
		text += "  (%d/%d)" % [int(counters.get(kind, 0)), int(counter_totals.get(kind, 0))]
	return text


## Posição do alvo do objetivo atual (onde a seta amarela aponta).
func objective_target() -> Vector2:
	var list: Array = level["objectives"]
	if objective_index >= list.size():
		return entity_pos["exit"]
	var best: Vector2 = entity_pos["exit"]
	var best_d: float = INF
	for id in list[objective_index]["targets"]:
		if collected.has(id):
			continue
		var pos: Vector2 = entity_pos[id]
		var dist: float = player_pos.distance_to(pos)
		if dist < best_d:
			best_d = dist
			best = pos
	return best


func _check_hints() -> void:
	for h in level["hints"]:
		var text: String = h["text"]
		if hints_shown.has(text):
			continue
		var zone: Rect2 = h["rect"]
		if zone.has_point(player_pos):
			hints_shown[text] = true
			say(text, 6.0)
			audio.play("interacao", 1.3)


func _update_tutorial(delta: float) -> void:
	if tutorial_step < 0:
		return
	tutorial_timer += delta
	match tutorial_step:
		0:
			if tutorial_moved > 110.0:
				_next_tutorial()
		1:
			if tutorial_ran > 0.5 or tutorial_timer > 12.0:
				_next_tutorial()
		2:
			if flags.has("door_a") or tutorial_timer > 60.0:
				_next_tutorial()
		_:
			tutorial_step = -1


func _next_tutorial() -> void:
	tutorial_step += 1
	tutorial_timer = 0.0
	audio.play("sucesso", 1.2)


# ================================================================== EFEITOS
func say(text: String, duration: float = 3.0, who: String = "IRIS") -> void:
	message = text
	message_who = who
	message_timer = duration


func add_score(points: int) -> void:
	score = max(0, score + points)
	level_score = max(0, level_score + points)


func feedback(text: String, pos: Vector2, color: Color) -> void:
	feedbacks.append({"text": text, "pos": pos + Vector2(-20, -28), "life": 1.4, "max": 1.4, "color": color})


func burst(pos: Vector2, color: Color, amount: int) -> void:
	for i in range(amount):
		var ang: float = randf() * TAU
		_spawn_particle(pos, Vector2(cos(ang), sin(ang)) * randf_range(40, 170), randf_range(0.4, 0.9), color, randf_range(2.0, 4.5))


func _spawn_particle(pos: Vector2, vel: Vector2, life: float, color: Color, size: float) -> void:
	if particles.size() > 260:
		return
	particles.append({"pos": pos, "vel": vel, "life": life, "max": life, "color": color, "size": size})


func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["life"] = float(p["life"]) - delta
		p["pos"] = Vector2(p["pos"]) + Vector2(p["vel"]) * delta
		p["vel"] = Vector2(p["vel"]) * (1.0 - 2.2 * delta)
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)


func _update_feedbacks(delta: float) -> void:
	for i in range(feedbacks.size() - 1, -1, -1):
		var f: Dictionary = feedbacks[i]
		f["life"] = float(f["life"]) - delta
		f["pos"] = Vector2(f["pos"]) + Vector2(0, -26.0 * delta)
		if float(f["life"]) <= 0.0:
			feedbacks.remove_at(i)
