extends RefCounted
## Progresso e opções gravados em user://gravidade_zero.cfg.
##
## Guarda: fases liberadas, melhor pontuação e estrelas de cada fase,
## registros (diários) encontrados e as opções do jogador.

const PATH := "user://gravidade_zero.cfg"

var unlocked: int = 1            # quantidade de fases liberadas
var best_scores: Dictionary = {} # índice da fase -> pontuação
var best_stars: Dictionary = {}  # índice da fase -> estrelas (1 a 3)
var logs_found: Dictionary = {}  # "fase:id" -> true
var music_volume: float = 0.6
var sfx_volume: float = 0.8
var relaxed_mode: bool = false   # oxigênio dura o dobro (acessibilidade)
var fullscreen: bool = false
var enabled: bool = true         # falso nos testes automáticos


func load_file() -> void:
	if not enabled:
		return
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	unlocked = int(cfg.get_value("progresso", "fases_liberadas", 1))
	best_scores = cfg.get_value("progresso", "melhor_pontuacao", {})
	best_stars = cfg.get_value("progresso", "estrelas", {})
	logs_found = cfg.get_value("progresso", "registros", {})
	music_volume = float(cfg.get_value("opcoes", "volume_musica", 0.6))
	sfx_volume = float(cfg.get_value("opcoes", "volume_efeitos", 0.8))
	relaxed_mode = bool(cfg.get_value("opcoes", "modo_tranquilo", false))
	fullscreen = bool(cfg.get_value("opcoes", "tela_cheia", false))


func save_file() -> void:
	if not enabled:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("progresso", "fases_liberadas", unlocked)
	cfg.set_value("progresso", "melhor_pontuacao", best_scores)
	cfg.set_value("progresso", "estrelas", best_stars)
	cfg.set_value("progresso", "registros", logs_found)
	cfg.set_value("opcoes", "volume_musica", music_volume)
	cfg.set_value("opcoes", "volume_efeitos", sfx_volume)
	cfg.set_value("opcoes", "modo_tranquilo", relaxed_mode)
	cfg.set_value("opcoes", "tela_cheia", fullscreen)
	cfg.save(PATH)


func register_result(level_index: int, level_score: int, stars: int, total_levels: int) -> void:
	if level_score > int(best_scores.get(level_index, 0)):
		best_scores[level_index] = level_score
	if stars > int(best_stars.get(level_index, 0)):
		best_stars[level_index] = stars
	unlocked = clampi(max(unlocked, level_index + 2), 1, total_levels)
	save_file()


func total_stars() -> int:
	var total: int = 0
	for k in best_stars:
		total += int(best_stars[k])
	return total


func reset_progress() -> void:
	unlocked = 1
	best_scores = {}
	best_stars = {}
	logs_found = {}
	save_file()
