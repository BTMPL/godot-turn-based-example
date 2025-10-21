extends RayCast3D

@onready var interact_prompt_label = $InteractionPrompt

func _process(delta: float) -> void:
	var object = get_collider()
	interact_prompt_label.text = ""
	
	if object is InteractableObject:
		interact_prompt_label.text = object.interact_prompt
		
		if Input.is_action_just_pressed("interact"):
			object._interact()
	pass
