extends CharacterBody3D

var move_speed = 5.0

var is_moving = false
var target_position: Vector3 = Vector3.ZERO

func _ready():
	target_position = global_position
	WorldController.register_npc(self)

func _physics_process(delta: float) -> void:
	
	# ensure we're pulled to the ground when not moving
	if not is_moving:
		velocity.y = get_gravity().y
		pass
	else:
		velocity.y = 0
		var diff = global_position - target_position;
		if diff.x == 0 and diff.z == 0 and abs((global_position - target_position).y) < 0.1: 
			print("I'm where I need to be")
			is_moving = false
		global_position = global_position.move_toward(target_position, delta * move_speed)
	
	move_and_slide()
