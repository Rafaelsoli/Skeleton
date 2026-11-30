extends Node
## Autoload "Sfx": toca efeitos sonoros e a música ambiente.
##   Sfx.play(&"hit")                 -> toca com uma variação leve de tom
##   Sfx.play(&"land", -6.0, 0.0)     -> volume em dB, sem variação
## Os sons são gerados por audio/tools/make_sfx.py (síntese, sem arquivos de terceiros).
## Barramentos: "SFX" (com reverb de catacumba) e "Music"; ajuste em Áudio no editor.

const SFX_DIR := "res://audio/sfx/"
const MUSIC := "res://audio/music/ambiente.ogg"
## nome -> quantidade de variações (step -> step_1.wav, step_2.wav, step_3.wav)
const SOUNDS := {
	&"step": 3, &"jump": 1, &"double_jump": 1, &"land": 1, &"dash": 1,
	&"swing": 1, &"swing_scythe": 1, &"hit": 1, &"pogo": 1, &"hurt": 1,
	&"rib_break": 1, &"bone_break": 1, &"death": 1, &"rise": 1, &"heal": 1,
	&"pickup": 1, &"pickup_legendary": 1, &"fragment": 2,
	&"cross_hit": 1, &"cross_break": 1, &"dummy_break": 1,
	&"ui_move": 1, &"ui_equip": 1, &"ui_open": 1, &"ui_close": 1, &"death_sting": 1,
	&"spell_bone": 1, &"spell_spectral": 1, &"spell_quake": 1, &"rib_take": 1,
	&"heartbeat": 1, &"ember_ready": 1,
	&"fire_light": 1, &"coffin_open": 1, &"crow_caw": 1, &"crow_flap": 1, &"bell": 1,
}
const VOICES := 16
const MUSIC_DB := -9.0

var _streams := {}          # nome -> Array[AudioStream]
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_tween: Tween
var _last_played := {}      # evita o mesmo som empilhado no mesmo instante


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # sons de menu tocam com o jogo pausado
	_setup_buses()
	for sound_name in SOUNDS:
		var list: Array[AudioStream] = []
		var count: int = SOUNDS[sound_name]
		for i in count:
			var path := SFX_DIR + (str(sound_name) if count == 1 else "%s_%d" % [sound_name, i + 1]) + ".wav"
			var s := load(path) as AudioStream
			if s:
				list.append(s)
		_streams[sound_name] = list
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_voices.append(p)

	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.volume_db = MUSIC_DB
	var song := load(MUSIC) as AudioStreamOggVorbis
	if song:
		song.loop = true
		_music.stream = song
	add_child(_music)
	_music.play()


func play(sound_name: StringName, volume_db: float = 0.0, pitch_var: float = 0.04, pitch: float = 1.0) -> void:
	var list: Array = _streams.get(sound_name, [])
	if list.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound_name, -1000)) < 25:
		return
	_last_played[sound_name] = now
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = list[randi() % list.size()]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


## Abaixa a música (tela de morte, inventário) e depois volta.
func duck_music(db: float = -14.0, time: float = 0.6) -> void:
	_fade_music(MUSIC_DB + db, time)


func restore_music(time: float = 1.2) -> void:
	_fade_music(MUSIC_DB, time)


func _fade_music(target: float, time: float) -> void:
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	_music_tween.tween_property(_music, "volume_db", target, time)


# Cria os barramentos se o projeto ainda não tiver (reverb leve de catacumba nos efeitos)
func _setup_buses() -> void:
	if AudioServer.get_bus_index(&"SFX") == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, &"SFX")
		AudioServer.set_bus_send(i, &"Master")
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.55
		reverb.damping = 0.6
		reverb.wet = 0.16
		reverb.dry = 1.0
		AudioServer.add_bus_effect(i, reverb)
		var soft := AudioEffectLowPassFilter.new()   # tira o "chiado" agudo de tudo
		soft.cutoff_hz = 5200.0
		AudioServer.add_bus_effect(i, soft)
		AudioServer.set_bus_volume_db(i, -3.0)
	if AudioServer.get_bus_index(&"Music") == -1:
		AudioServer.add_bus()
		var j := AudioServer.bus_count - 1
		AudioServer.set_bus_name(j, &"Music")
		AudioServer.set_bus_send(j, &"Master")
