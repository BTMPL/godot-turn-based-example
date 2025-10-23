extends MeshInstance3D

@onready var model = $"."
@onready var staticBody = $"StaticBody3D"

func _ready() -> void:
	WorldController.create_model_grid(model, get_world_3d().direct_space_state)
	WorldController.connect_body(model, staticBody)
	WorldController.render()
