extends InteractableObject

@onready var light = $LightBulb

func _interact():
	light.visible = !light.visible
	pass
