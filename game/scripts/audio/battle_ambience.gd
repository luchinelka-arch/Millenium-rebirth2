extends "res://scripts/core/game_module_base.gd"
## V92: фоновые звуки боя по локациям (капли в катакомбах, ручей в гротах, ветер во льдах…).
## Один плеер с бесшовной петлёй; при смене локации — плавный переход, вне боя — затихает.
## Громкость считается от громкости эффектов (sfx_vol) и выключается вместе с ними.

const PATHS := [
	"res://assets/audio/ambient/amb_0_catacombs.ogg",
	"res://assets/audio/ambient/amb_1_mushroom.ogg",
	"res://assets/audio/ambient/amb_2_ice.ogg",
	"res://assets/audio/ambient/amb_3_forge.ogg",
	"res://assets/audio/ambient/amb_4_crystal.ogg",
	"res://assets/audio/ambient/amb_5_swamp.ogg",
	"res://assets/audio/ambient/amb_6_sky.ogg",
	"res://assets/audio/ambient/amb_7_divine.ogg",
	"res://assets/audio/ambient/amb_8_rift.ogg",
	"res://assets/audio/ambient/amb_9_abyss.ogg",
]
const BASE_DB := -10.0      # фон тише эффектов
const SILENT_DB := -48.0

var _player: AudioStreamPlayer = null
var _biome: int = -1
var _active: bool = false
var _cache: Dictionary = {}

func _stream(idx: int) -> AudioStream:
	if _cache.has(idx):
		return _cache[idx] as AudioStream
	var path: String = str(PATHS[clampi(idx, 0, PATHS.size() - 1)])
	var s: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_cache[idx] = s
	return s

func _target_db() -> float:
	return BASE_DB + float(_game.sfx_vol)

## Заранее подгружает звук текущей локации (без воспроизведения), чтобы бой стартовал без рывка.
func preload_biome(idx: int) -> void:
	_stream(idx % 10)

## Включить/выключить фон боя. Вызывается при показе/скрытии арены.
func set_battle_active(on: bool) -> void:
	_active = on
	if not on:
		_fade_out()
		return
	if not _game.sfx_on:
		_fade_out()
		return
	var idx: int = int(_game.biome_index()) % 10 if _game.has_method("biome_index") else 0
	if _player != null and is_instance_valid(_player) and _biome == idx and _player.playing:
		_fade_to(_player, _target_db(), 0.8)
		return
	_fade_out()
	var s: AudioStream = _stream(idx)
	if s == null:
		return
	_biome = idx
	var p := AudioStreamPlayer.new()
	p.name = "BattleAmbience"
	p.stream = s
	p.bus = "Master"
	p.volume_db = SILENT_DB
	_game.add_child(p)
	p.play(randf() * 10.0)
	_player = p
	_fade_to(p, _target_db(), 1.6)

## Перечитать громкость (после смены настроек звука).
func refresh_volume() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if not _game.sfx_on:
		_fade_out()
		return
	_player.volume_db = _target_db()

func _fade_to(p: AudioStreamPlayer, db: float, sec: float) -> void:
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "volume_db", db, sec).set_trans(Tween.TRANS_SINE)

func _fade_out() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = null
		return
	var old: AudioStreamPlayer = _player
	_player = null
	_biome = -1
	var tw: Tween = old.create_tween()
	tw.tween_property(old, "volume_db", SILENT_DB, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		if is_instance_valid(old):
			old.stop()
			old.queue_free())
