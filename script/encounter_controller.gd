
extends Node2D

# ==========================================
# SCENE REFERENCES
# ==========================================

const SPAWN_SCENE = preload("res://scenes/spawns.tscn")

@export var encounter_words: Array[String] = [
	"bud",
	"bird",
	"moon"
]

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var villain: CharacterBody2D = $villain
@onready var encounter_zone: Area2D = $EncounterZone
@onready var spawn_points: Node2D = $EncounterZone/SpawnPoints

# ==========================================
# ENCOUNTER VARIABLES
# ==========================================

var encounter_started := false
var encounter_finished := false
var encounter_finishing := false

var current_target = null
var remaining_enemies := 0

var status_label: Label


# ==========================================
# INITIALIZATION
# ==========================================

func _ready():

	_create_status_ui()

	# Connect encounter detection
	encounter_zone.body_entered.connect(
		_on_player_entered_zone
	)

	# Hide existing villain until encounter
	villain.visible = false


# ==========================================
# CREATE ENCOUNTER UI
# ==========================================

func _create_status_ui():

	var canvas = CanvasLayer.new()
	add_child(canvas)

	status_label = Label.new()

	canvas.add_child(status_label)

	status_label.position = Vector2(24, 24)
	status_label.size = Vector2(600, 40)

	status_label.add_theme_font_size_override(
		"font_size", 22
	)

	status_label.add_theme_color_override(
		"font_color", Color.WHITE
	)

	status_label.add_theme_color_override(
		"font_outline_color", Color.BLACK
	)

	status_label.add_theme_constant_override(
		"outline_size", 5
	)

	status_label.text = ""


# ==========================================
# DETECT PLAYER ENTERING ENCOUNTER
# ==========================================

func _on_player_entered_zone(body):

	if body != player:
		return

	if encounter_started or encounter_finished:
		return

	start_encounter()


# ==========================================
# START ENCOUNTER
# ==========================================

func start_encounter():

	encounter_started = true

	# Lock player movement
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)

	status_label.text = "Something is approaching..."

	# Reveal existing villain
	villain.visible = true

	var villain_sprite: AnimatedSprite2D = (
		villain.get_node("AnimatedSprite2D")
	)

	# Villain entrance
	await play_animation_once(villain_sprite, "spawn")

	# Villain summons enemies
	status_label.text = "The villain is summoning enemies!"

	await play_animation_once(villain_sprite, "summoning")

	villain_sprite.play("idle")

	# Start typing battle
	spawn_enemies()


# ==========================================
# SUMMON ENEMIES
# ==========================================

func spawn_enemies():

	var number_of_enemies = min(
		spawn_points.get_child_count(),
		encounter_words.size()
	)

	if number_of_enemies <= 0:

		push_error("No enemy spawn points found!")
		finish_encounter()
		return

	remaining_enemies = number_of_enemies

	for i in range(number_of_enemies):

		var marker = spawn_points.get_child(i)

		var enemy = SPAWN_SCENE.instantiate()

		add_child(enemy)

		enemy.global_position = marker.global_position

		enemy.configure(encounter_words[i], player)

		enemy.defeated.connect(
			_on_enemy_defeated
		)

	status_label.text = "Type the words above the enemies!"


# ==========================================
# KEYBOARD INPUT
# ==========================================

func _unhandled_key_input(event):

	if not encounter_started:
		return

	if encounter_finishing:
		return

	if event is InputEventKey:

		if not event.pressed or event.echo:
			return

		if event.unicode <= 0:
			return

		var typed_character = char(
			event.unicode
		).to_lower()

		# Accept letters only
		if typed_character < "a" or typed_character > "z":
			return

		handle_typing(typed_character)


# ==========================================
# HANDLE TYPED LETTER
# ==========================================

func handle_typing(letter: String):

	# Find a target when none is selected
	if not is_instance_valid(current_target):

		current_target = find_enemy(letter)

		if current_target == null:
			return

	# Send letter to selected enemy
	current_target.type_letter(letter)

	# Release target after its defeat begins
	if current_target.is_dying:
		current_target = null


# ==========================================
# FIND ENEMY BY FIRST LETTER
# ==========================================

func find_enemy(letter: String):

	var closest_enemy = null
	var closest_distance = INF

	for enemy in get_tree().get_nodes_in_group(
		"typing_enemies"
	):

		if enemy.is_dying:
			continue

		if enemy.get_next_letter() != letter:
			continue

		var distance = player.global_position.distance_to(
			enemy.global_position
		)

		if distance < closest_distance:

			closest_distance = distance
			closest_enemy = enemy

	return closest_enemy


# ==========================================
# ENEMY DEFEATED
# ==========================================

func _on_enemy_defeated():

	remaining_enemies -= 1

	if remaining_enemies <= 0:
		finish_encounter()


# ==========================================
# FINISH ENCOUNTER
# ==========================================

func finish_encounter():

	if encounter_finishing:
		return

	encounter_finishing = true
	current_target = null

	status_label.text = "All enemies defeated!"

	var villain_sprite: AnimatedSprite2D = (
		villain.get_node("AnimatedSprite2D")
	)

	# Villain disappears
	await play_animation_once(villain_sprite, "vanish")

	villain.visible = false

	# Restore player movement
	player.set_physics_process(true)

	encounter_started = false
	encounter_finished = true
	encounter_finishing = false

	status_label.text = "AREA CLEARED!"


# ==========================================
# PLAY ANIMATION ONCE
# ==========================================

func play_animation_once(
	sprite: AnimatedSprite2D,
	animation_name: String
):

	if not sprite.sprite_frames.has_animation(
		animation_name
	):
		push_warning(
			"Missing animation: " + animation_name
		)
		return

	sprite.play(animation_name)

	var frames = sprite.sprite_frames

	var duration := 0.0

	for i in range(
		frames.get_frame_count(animation_name)
	):

		duration += frames.get_frame_duration(
			animation_name, i
		)

	var fps = frames.get_animation_speed(
		animation_name
	)

	var speed_scale = absf(sprite.speed_scale)

	var total_time = duration / maxf(
		fps * speed_scale, 0.01
	)

	await get_tree().create_timer(
		maxf(total_time, 0.1)
	).timeout
