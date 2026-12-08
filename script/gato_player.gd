extends CharacterBody2D


@export var max_health: int = 100
var current_health: int = 100
var is_dead: bool = false

const speed = 100.0
var current_dir = "none"

func _ready():
	$AnimatedSprite2D.play("idle")

func _physics_process(delta):
	player_movement(delta)

func player_movement(delta):
	
	if Input.is_action_pressed("ui_right"):
		current_dir = "right"
		play_anim(1)
		velocity.x = speed
		velocity.y = 0
	elif Input.is_action_pressed("ui_left"):
		current_dir = "left"
		play_anim(1)
		velocity.x = -speed
		velocity.y = 0
	elif Input.is_action_pressed("ui_down"):
		current_dir = "down"
		play_anim(1)
		velocity.y = speed
		velocity.x = 0
	elif Input.is_action_pressed("ui_up"):
		current_dir = "up"
		play_anim(1)
		velocity.y = -speed
		velocity.x = 0
	else:
		play_anim(0)
		velocity.x = 0
		velocity.y = 0
	
	move_and_slide()
	
func play_anim(movement):
	var dir = current_dir
	var anim = $AnimatedSprite2D
	
	
	if dir == "right":
		anim.flip_h = false
		if movement == 1:
			anim.play("run")
		elif movement == 0:
			anim.play("idle")
			
	if dir == "left":
		anim.flip_h = true
		if movement == 1:
			anim.play("run")
		elif movement == 0:
			anim.play("idle")
			
	if dir == "down":
		anim.flip_h = true
		if movement == 1:
			anim.play("run")
		elif movement == 0:
			anim.play("idle")
			
	if dir == "up":
		anim.flip_h = true
		if movement == 1:
			anim.play("run")
		elif movement == 0:
			anim.play("idle")
	



# ==========================================
# PLAYER DAMAGE
# ==========================================

func take_damage(amount: int):

	if is_dead:
		return

	current_health = max(0, current_health - amount)

	print("Gato received damage: ", amount)
	print("Remaining HP: ", current_health)

	if current_health <= 0:
		player_death()


# ==========================================
# PLAYER DEATH
# ==========================================

func player_death():

	if is_dead:
		return

	is_dead = true

	velocity = Vector2.ZERO

	print("GAME OVER - GATO HAS BEEN DEFEATED!")

func _input(event):

	if event.is_action_pressed("ui_accept"):
		take_damage(2)
