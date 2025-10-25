extends MeshInstance3D

@onready var model = $"."
@onready var staticBody = $"StaticBody3D"

func _ready() -> void:
	#WorldController.register_map_fragment(model, staticBody)
	WorldController.create_model_grid(model, staticBody)
	WorldController.connect_body(model, staticBody)
	WorldController.render()
