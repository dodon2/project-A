extends CharacterBody3D

const SPEED = 8.0
const SPRINT_SPEED = 12.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.003

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera = $Camera3D
@onready var interaction_raycast = $Camera3D/InteractionRaycast

var can_interact = false
var interaction_target = null

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event):
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)
	
	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _process(_delta):
	if GameState:
		GameState.player_position = global_position
	
	check_interactions()
	
	if Input.is_action_just_pressed("interact"):
		attempt_interaction()
	
	if Input.is_action_just_pressed("quick_save"):
		if GameState:
			if GameState.save_game():
				print("Игра сохранена")
	
	if Input.is_action_just_pressed("pause"):
		get_tree().paused = not get_tree().paused

func _physics_process(delta):
	if GameState and GameState.is_in_jail:
		return
	
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	var current_speed = SPEED
	if Input.is_action_pressed("ui_shift"):
		current_speed = SPRINT_SPEED
	
	if GameState and GameState.fatigue > 80:
		current_speed *= 0.7
	
	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)
	
	move_and_slide()

func check_interactions():
	if not interaction_raycast:
		return
	
	if interaction_raycast.is_colliding():
		var collider = interaction_raycast.get_collider()
		if collider:
			can_interact = true
			interaction_target = collider
	else:
		can_interact = false
		interaction_target = null

func attempt_interaction():
	if not can_interact or not interaction_target:
		return
	
	var target_name = interaction_target.name if interaction_target.name else ""
	
	if "Building" in target_name:
		interact_with_building()
	elif "NPC" in target_name:
		interact_with_npc()

func interact_with_building():
	if not interaction_target:
		return
	
	print("Взаимодействие со зданием")
	
	if DialogueSystem:
		DialogueSystem.start_dialogue("trader_general")

func interact_with_npc():
	if not interaction_target:
		return
	
	print("Взаимодействие с NPC")
	
	if DialogueSystem:
		var dialogue_id = get_random_npc_dialogue()
		DialogueSystem.start_dialogue(dialogue_id)

func get_random_npc_dialogue() -> String:
	var dialogues = ["citizen_neutral", "trader_general"]
	return dialogues[randi() % dialogues.size()]
