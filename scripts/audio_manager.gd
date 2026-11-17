extends Node
## Gerencia músicas e efeitos sonoros.
##
## Cria dois canais (Musica e Efeitos) para que o jogador ajuste o volume de
## cada um em Opções. Os arquivos ficam em res://assets/audio e são gerados
## pelo script tools/gerar_audio.py.

const SFX_NAMES := [
	"passos", "interacao", "acao", "ui_mover", "coleta", "sucesso", "erro", "porta",
	"dano", "alarme", "propulsor", "energia", "laser", "texto", "vitoria", "derrota",
]
const MUSIC_NAMES := ["musica_ambiente", "musica_tensao"]
const BUS_MUSIC := "Musica"
const BUS_SFX := "Efeitos"

var music_volume: float = 0.6
var sfx_volume: float = 0.8

var _sfx: Dictionary = {}
var _music: Dictionary = {}
var _music_player: AudioStreamPlayer
var _current_music: String = ""


func _ready() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	for n in SFX_NAMES:
		var stream: AudioStream = _load("res://assets/audio/%s.wav" % n)
		if stream == null:
			continue
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.stream = stream
		p.bus = BUS_SFX
		add_child(p)
		_sfx[n] = p
	for n in MUSIC_NAMES:
		var stream: AudioStream = _load("res://assets/audio/%s.wav" % n)
		if stream == null:
			continue
		if stream is AudioStreamWAV:
			var wav: AudioStreamWAV = stream
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		_music[n] = stream
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)
	apply_volumes()


func _load(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	push_warning("Áudio não encontrado: %s" % path)
	return null


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func apply_volumes() -> void:
	_set_bus_volume(BUS_MUSIC, music_volume * 0.7)
	_set_bus_volume(BUS_SFX, sfx_volume)


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(max(linear, 0.001)))


func play(sfx_name: String, pitch: float = 1.0) -> void:
	if not _sfx.has(sfx_name):
		return
	var p: AudioStreamPlayer = _sfx[sfx_name]
	p.pitch_scale = pitch
	p.play()


func play_music(music_name: String) -> void:
	if music_name == _current_music and _music_player.playing:
		return
	_current_music = music_name
	if not _music.has(music_name):
		_music_player.stop()
		return
	_music_player.stream = _music[music_name]
	_music_player.play()


func stop_music() -> void:
	_current_music = ""
	_music_player.stop()
