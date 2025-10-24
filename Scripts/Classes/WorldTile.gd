class_name WorldTile

var x: int = 0
var z: int = 0
var elevation: float = 0.0
var corners: Array[Vector3]
var model: MeshInstance3D
var mesh: MeshInstance3D


func _init(tile) -> void:
	x = tile.x
	z = tile.z
	elevation = tile.elevation
	corners = tile.corners
	model = tile.model
	mesh = tile.mesh
	pass
