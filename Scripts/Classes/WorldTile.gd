class_name WorldTile

var x: float = 0
var z: float = 0
var y: float = 0.0
var corners: Array[Vector3]
var model: MeshInstance3D
var mesh: MeshInstance3D


func _init(tile) -> void:
	x = tile.x
	z = tile.z
	y = tile.y
	corners = tile.corners
	model = tile.model
	mesh = tile.mesh
	pass
