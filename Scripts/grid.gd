extends Node3D

@onready var mesh:MeshInstance3D = $"."

@export var grid_size = 0.96
@export var grid_gap = 0.02

@export var grid_height = 0.1

@export var collision_layer_nr: int = 13

var tile_size: float;

var tilesX: int
var tilesZ: int

var _lines = []
@onready var _line_immediate_mesh : ImmediateMesh = ImmediateMesh.new()

func _ready() -> void:
	

	var aabb = mesh.get_aabb()
	
	grid_size = grid_size / mesh.scale.x
	grid_gap = grid_gap / mesh.scale.x
	grid_height /= mesh.scale.y
	
	tile_size = grid_size + grid_gap * 2
	

	var mapX = aabb.size.x
	var mapZ = aabb.size.z
	tilesX = floor(mapX / tile_size)
	tilesZ = floor(mapZ / tile_size)
	
	
	
	
	var immediate_mesh_instance = MeshInstance3D.new()
	immediate_mesh_instance.material_override = _get_line_material()
	immediate_mesh_instance.cast_shadow = false
	immediate_mesh_instance.mesh = _line_immediate_mesh
	add_child(immediate_mesh_instance)	
	immediate_mesh_instance.position.y -= mesh.position.y
	

	_calculate_grid(aabb.position.x, aabb.position.z);
	_render_grid()
	
	_render_faces()
	
	pass
	
func _render_faces():
	
	var thickness = 0.05;
	
	
	var faces = _lines;
	
	faces = [[
		Vector3( 1.0, 2.4,  1.0),
		Vector3(-1.0, 2.3,  1.0),
		Vector3(-1.0, 2.7, -1.0),
		Vector3( 1.0, 2.8, -1.0),
	]]
	
	for i in range(_lines.size() / 4):
		
		var a = _lines[i][0]
		var b = _lines[i + 1][0]
		var c = _lines[i + 2][0]
		var d = _lines[i + 3][0]		
		var corners = [a, b, c, d]
		var mesh_instance = create_box_from_top_corners(corners, 0.05)
		mesh.add_child(mesh_instance)
		
		# b d a c
		#var boxMesh = MeshInstance3D.new()
		#boxMesh.cast_shadow = 0
		#boxMesh.position = faces[i * 4][0]
		#print(boxMesh.position)
		#
		#boxMesh.rotate(Vector3(1,0,0), deg_to_rad(90))
		#boxMesh.mesh = BoxMesh.new()
		#boxMesh.mesh.size = Vector3(grid_size,grid_size,0.05)	
		#mesh.add_child(boxMesh)
		#
		#
		#var a = _lines[i][0]
		#var b = _lines[i + 1][0]
		#var c = _lines[i + 2][0]
		#var d = _lines[i + 3][0]
		
		#mesh.add_child(create_box_from_points(b, d, a, c))
		
		
		pass		
	
	#for i in range(2):
		#var boxMesh = MeshInstance3D.new()
		#boxMesh.cast_shadow = 0
		#boxMesh.position = Vector3(i, i, i)
		#boxMesh.rotate(Vector3(1,0,0), deg_to_rad(90))
		#boxMesh.mesh = BoxMesh.new()
		#boxMesh.mesh.size = Vector3(1,1,0.05)	
		#mesh.add_child(boxMesh)
	#pass
func create_box_from_top_corners(corners: Array, height: float = 1.0) -> MeshInstance3D:
	assert(corners.size() == 4)

	# 1) Ensure we have four distinct-ish points
	var pts: Array[Vector3] = []
	for p in corners:
		if typeof(p) != TYPE_VECTOR3:
			push_error("All corners must be Vector3.")
			return null
		pts.append(p)

	# 2) Compute plane normal (coplanarity check)
	var v0: Vector3 = pts[1] - pts[0]
	var v1: Vector3 = pts[2] - pts[0]
	var n: Vector3 = v0.cross(v1)
	var n_len := n.length()
	if n_len < 1e-6:
		push_error("Degenerate top face: points are collinear or nearly so.")
		return null
	n = n / n_len

	# Check the 4th point distance to plane
	var plane_d := n.dot(pts[0])
	var dist_p3: float = abs(n.dot(pts[3]) - plane_d)
	if dist_p3 > 1e-4:
		push_warning("Points are not perfectly coplanar (distance ~%f). Proceeding anyway." % dist_p3)

	# 3) Build an in-plane orthonormal basis (u, v, n)
	# Pick a direction roughly along an edge, then orthogonalize to plane.
	var u_guess := (pts[1] - pts[0]).normalized()
	# Project u_guess onto the plane to ensure it's in-plane
	var u := (u_guess - n * u_guess.dot(n)).normalized()
	var v := n.cross(u).normalized() # right-handed basis

	# 4) Express points in this (u, v) 2D coordinate system and order them around center
	var p0 := pts[0]
	var uv: Array[Vector2] = []
	for p in pts:
		var d := p - p0
		uv.append(Vector2(d.dot(u), d.dot(v)))

	# Compute centroid in UV, sort points by angle around centroid to get consistent loop
	var centroid := Vector2.ZERO
	for q in uv:
		centroid += q
	centroid /= 4.0

	var indices := [0, 1, 2, 3]
	indices.sort_custom(func(a, b):
		var aa := atan2(uv[a].y - centroid.y, uv[a].x - centroid.x)
		var bb := atan2(uv[b].y - centroid.y, uv[b].x - centroid.x)
		return aa < bb
	)

	# Reorder both 3D and 2D arrays CCW
	var P: Array[Vector3] = []
	var Q: Array[Vector2] = []
	for i in indices:
		P.append(pts[i])
		Q.append(uv[i])

	# 5) Compute side lengths along u and v (average opposite edges)
	# Along u: edges (P0->P1) and (P3->P2)
	var len_u1 := (Q[1].x - Q[0].x)
	var len_u2 := (Q[2].x - Q[3].x)
	var size_x: float = (abs(len_u1) + abs(len_u2)) * 0.5

	# Along v: edges (P0->P3) and (P1->P2)
	var len_v1 := (Q[3].y - Q[0].y)
	var len_v2 := (Q[2].y - Q[1].y)
	var size_z: float = (abs(len_v1) + abs(len_v2)) * 0.5

	if size_x < 1e-6 or size_z < 1e-6:
		push_error("Computed edge length is near zero; are points valid?")
		return null

	# 6) Compute top face center (average of corners)
	var top_center := (P[0] + P[1] + P[2] + P[3]) * 0.25

	# 7) Build the oriented basis for the MeshInstance3D
	# Local +Y is the face normal (so the top face is at +height/2).
	var basis := Basis()
	basis.x = u
	basis.y = n
	basis.z = v

	# 8) Create mesh & instance
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size_x, height, size_z)
	mesh_instance.mesh = box

	# Place origin so that the top face lies on the provided plane points.
	# Top face in local space is at +height/2 along local +Y, so move origin down by height/2 along +Y.
	var origin := top_center - basis.y * (height * 0.5)
	mesh_instance.transform = Transform3D(basis, origin)

	return mesh_instance
	
	
func _get_line_material() -> StandardMaterial3D:
	var mat : StandardMaterial3D
	
	mat = StandardMaterial3D.new()
	mat.flags_unshaded = true
	mat.vertex_color_use_as_albedo = true

	return mat	
	
func _render_grid():

	var im := _line_immediate_mesh
	im.clear_surfaces()

	if len(_lines) == 0:
		return
	
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	
	for line in _lines:
		var p1 : Vector3 = line[0]
		var p2 : Vector3 = line[1]
		# var color : Color = line[2]
		
		
		im.surface_set_color(Color(255, 0, 0))
		im.surface_add_vertex(p1)
		im.surface_add_vertex(p2)	
	
	im.surface_end()
	pass
	
	
func _calculate_grid(offsetX: float, offsetZ: float):
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var indices = []
	var scale = mesh.scale.x
	for x in tilesX:
		for z in tilesZ:
			var corners = [
				[(x * tile_size + grid_gap + offsetX) * scale, 0,(z * tile_size + grid_gap + offsetZ) * scale],
				[((x + 1) * tile_size - grid_gap + offsetX) * scale, 0, (z * tile_size + grid_gap + offsetZ) * scale],
				[((x + 1) * tile_size - grid_gap + offsetX) * scale, 0, ((z + 1) * tile_size - grid_gap + offsetZ) * scale],
				[(x * tile_size + grid_gap + offsetX) * scale, 0, ((z + 1) * tile_size - grid_gap + offsetZ) * scale],
			]	

			var tile = []
			for index in corners.size():
				var from = Vector3(corners[index][0], 1000, corners[index][2]) + mesh.position;
				var to = Vector3(corners[index][0], -1000, corners[index][2]) + mesh.position;
				var result = space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 << (collision_layer_nr - 1)));
				if result:			
					tile.append(
						Vector3(
							corners[index][0],
							((result.position.y + mesh.position.y * (mesh.scale.y - 1) + grid_height * mesh.scale.y)),
							corners[index][2]
						) / Vector3(scale, mesh.scale.y, scale)
					)
			
			if (tile.size() == 4):
				for index in tile.size():
					_lines.append([
						tile[index],
						tile[(index + 1) % 4]
					])

	pass
