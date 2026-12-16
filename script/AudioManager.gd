
extends Node

# ==========================================
# MUSIC FILES
# ==========================================

const MENU_MUSIC = preload("res://assets/audio/music/menu/menu.mp3")
const FOREST_MUSIC = preload("res://assets/audio/music/forest/forest.mp3")
const WINTER_MUSIC = preload("res://assets/audio/music/winter/winter.mp3")
const FLOWER_FIELDS_MUSIC = preload("res://assets/audio/music/flower field/flowerField.mp3")
const TYPING_FIGHT_MUSIC = preload("res://assets/audio/music/typingFight.mp3")


# ==========================================
# SOUND EFFECTS
# ==========================================

const BUTTON_SFX = preload("res://assets/audio/sfx/buttons/buttons.mp3")

const PLAYER_RUN_SFX = preload("res://assets/audio/sfx/player/run.mp3")
const PLAYER_ATTACK_SFX = preload("res://assets/audio/sfx/player/attack.mp3")
const PLAYER_HIT_SFX = preload("res://assets/audio/sfx/player/hit(1).MP3")

const ENEMY_ATTACK_SFX = preload("res://assets/audio/sfx/enemies/death.MP3")

const VILLAIN_SPAWN_SFX = preload("res://assets/audio/sfx/villain/spawn.MP3")
const VILLAIN_SUMMON_SFX = preload("res://assets/audio/sfx/villain/summon.MP3")

const PROJECTILE_HIT_SFX = preload("res://assets/audio/sfx/projectile/hit.mp3")

const WRONG_LETTER_SFX = preload("res://assets/audio/sfx/wrong.MP3")


# ==========================================
# AUDIO SETTINGS
# ==========================================

@export var music_volume_db: float = -5.0
@export var fade_duration: float = 1.5
@export var player_sfx_volume_db: float = 0.0


# ==========================================
# AUDIO PLAYERS
# ==========================================

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var run_player: AudioStreamPlayer
var player_hit_sfx_player: AudioStreamPlayer
var enemy_sfx_player: AudioStreamPlayer
var villain_sfx_player: AudioStreamPlayer
var projectile_sfx_player: AudioStreamPlayer
var typing_error_sfx_player: AudioStreamPlayer

var run_sfx_active := false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	add_child(music_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SFXPlayer"
	add_child(sfx_player)

	run_player = AudioStreamPlayer.new()
	run_player.name = "RunPlayer"
	add_child(run_player)

	player_hit_sfx_player = AudioStreamPlayer.new()
	player_hit_sfx_player.name = "PlayerHitSFXPlayer"
	add_child(player_hit_sfx_player)

	enemy_sfx_player = AudioStreamPlayer.new()
	enemy_sfx_player.name = "EnemySFXPlayer"
	add_child(enemy_sfx_player)

	villain_sfx_player = AudioStreamPlayer.new()
	villain_sfx_player.name = "VillainSFXPlayer"
	add_child(villain_sfx_player)

	projectile_sfx_player = AudioStreamPlayer.new()
	projectile_sfx_player.name = "ProjectileSFXPlayer"
	add_child(projectile_sfx_player)

	typing_error_sfx_player = AudioStreamPlayer.new()
	typing_error_sfx_player.name = "TypingErrorSFXPlayer"
	add_child(typing_error_sfx_player)

	music_player.volume_db = music_volume_db
	sfx_player.volume_db = player_sfx_volume_db
	run_player.volume_db = player_sfx_volume_db
	player_hit_sfx_player.volume_db = player_sfx_volume_db
	enemy_sfx_player.volume_db = player_sfx_volume_db
	villain_sfx_player.volume_db = player_sfx_volume_db
	projectile_sfx_player.volume_db = player_sfx_volume_db
	typing_error_sfx_player.volume_db = player_sfx_volume_db

	run_player.finished.connect(_on_run_sfx_finished)

	play_menu_music()


# ==========================================
# MUSIC CONTROLS
# ==========================================

func play_menu_music() -> void:
	change_music(MENU_MUSIC)


func play_forest_music() -> void:
	change_music(FOREST_MUSIC)


func play_winter_music() -> void:
	change_music(WINTER_MUSIC)


func play_flower_fields_music() -> void:
	change_music(FLOWER_FIELDS_MUSIC)


func play_typing_fight_music() -> void:
	change_music(TYPING_FIGHT_MUSIC)


# ==========================================
# MUSIC TRANSITION
# ==========================================

func change_music(new_music: AudioStream) -> void:

	if music_player.stream == new_music and music_player.playing:
		return

	await fade_out_music()

	music_player.stream = new_music
	music_player.volume_db = -40.0
	music_player.play()

	await fade_in_music()


func fade_out_music() -> void:

	if not music_player.playing:
		return

	var tween := create_tween()

	tween.tween_property(
		music_player,
		"volume_db",
		-40.0,
		fade_duration
	)

	await tween.finished

	music_player.stop()


func fade_in_music() -> void:

	var tween := create_tween()

	tween.tween_property(
		music_player,
		"volume_db",
		music_volume_db,
		fade_duration
	)

	await tween.finished


# ==========================================
# BUTTON SOUND
# ==========================================

func play_button_sfx() -> void:

	sfx_player.stop()
	sfx_player.stream = BUTTON_SFX
	sfx_player.play()


# ==========================================
# PLAYER RUN SOUND
# ==========================================

func play_player_run_sfx() -> void:

	if run_sfx_active:
		return

	run_sfx_active = true
	run_player.stream = PLAYER_RUN_SFX
	run_player.play()


func stop_player_run_sfx() -> void:

	run_sfx_active = false
	run_player.stop()


func _on_run_sfx_finished() -> void:

	if run_sfx_active:
		run_player.play()


# ==========================================
# PLAYER ATTACK SOUND
# ==========================================

func play_player_attack_sfx() -> void:

	sfx_player.stop()
	sfx_player.stream = PLAYER_ATTACK_SFX
	sfx_player.play()


# ==========================================
# PLAYER HIT SOUND
# ==========================================

func play_player_hit_sfx() -> void:

	player_hit_sfx_player.stop()
	player_hit_sfx_player.stream = PLAYER_HIT_SFX
	player_hit_sfx_player.play()


# ==========================================
# ENEMY ATTACK SOUND
# ==========================================

func play_enemy_attack_sfx() -> void:

	enemy_sfx_player.stop()
	enemy_sfx_player.stream = ENEMY_ATTACK_SFX
	enemy_sfx_player.play()


# ==========================================
# VILLAIN SPAWN SOUND
# ==========================================

func play_villain_spawn_sfx() -> void:

	villain_sfx_player.stop()
	villain_sfx_player.stream = VILLAIN_SPAWN_SFX
	villain_sfx_player.play()


# ==========================================
# VILLAIN SUMMON SOUND
# ==========================================

func play_villain_summon_sfx() -> void:

	villain_sfx_player.stop()
	villain_sfx_player.stream = VILLAIN_SUMMON_SFX
	villain_sfx_player.play()


# ==========================================
# PROJECTILE HIT SOUND
# ==========================================

func play_projectile_hit_sfx() -> void:

	projectile_sfx_player.stop()
	projectile_sfx_player.stream = PROJECTILE_HIT_SFX
	projectile_sfx_player.play()


# ==========================================
# WRONG LETTER SOUND
# ==========================================

func play_wrong_letter_sfx() -> void:

	typing_error_sfx_player.stop()
	typing_error_sfx_player.stream = WRONG_LETTER_SFX
	typing_error_sfx_player.play()
