class_name PlayerController

extends CharacterBody3D

@export_group("Movement")
@export var max_speed:float = 4.0
@export var acceleration:float = 20.0
@export var braking: float = 20.0
@export var air_acceleration:float = 4.0
@export var jump_force: float = 5.0
@export var gravity_modifier: float = 1.5
@export var max_run_speed: float = 6.0
var is_running: bool = false

@export_group("Camera")
@export var look_sensitivity: float = 0.005
var camera_look_input: Vector2

@onready var camera = $Camera3D
@onready var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") * gravity_modifier

func _ready() -> void:
	pass

func _input(event: InputEvent) -> void:
	return
	if event is InputEventMouseMotion:
		camera_look_input = event.relative
	pass

func _process(delta: float) -> void:
	pass
	
func _physics_process(delta: float) -> void:
	
	if Input.is_key_pressed(KEY_R):
		position = Vector3(0,0,0)
	
	#if !is_on_floor():
		#velocity.y -= gravity * delta
		
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_force

	rotate_y(-camera_look_input.x * look_sensitivity);
	camera.rotate_x(-camera_look_input.y * look_sensitivity);
	camera.rotation_degrees.x = clamp(camera.rotation_degrees.x, -30, 65)	
	camera_look_input = Vector2.ZERO;
	
	var speed = max_speed;
	if Input.is_action_pressed("sprint"):
		speed = max_run_speed
	
	var move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_back");	
	var move_dir = (transform.basis * Vector3(move_input.x, 0, move_input.y)).normalized()
	
	var current_smoothing = acceleration
	if !is_on_floor():
		current_smoothing = air_acceleration
	elif !move_dir:
		current_smoothing = braking
		
	var target_velocity = move_dir * speed
		
	velocity.x = lerp(velocity.x, target_velocity.x, current_smoothing * delta)
	velocity.z = lerp(velocity.z, target_velocity.z, current_smoothing * delta)
	
	move_and_slide();
	
	
