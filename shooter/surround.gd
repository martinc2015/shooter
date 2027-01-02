extends RefCounted
## Unit opening in pane space. All sections lie outside the ballistic aperture.
## Two progressively simpler index buffers keep the same silhouette at distance.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func _section(a: Vector2, b: Vector2, shade: float) -> void:
	var steps := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	for i in 4:
		var u: Vector2 = steps[i]
		var v: Vector2 = steps[(i+1)%4]
		var out := (u+v)*.5
		var n := Vector3(out.x*(a.y-b.y),out.y*(a.y-b.y),b.x-a.x).normalized()
		var k := vertices.size()
		for p in [a,b]:
			for c in [u,v]:
				vertices.append(Vector3(c.x*p.x,c.y*p.x,p.y))
				normals.append(n)
				colors.append(Color(1.,1.,1.,shade))
		indices.append_array(PackedInt32Array([k,k+1,k+3,k,k+3,k+2]))

func build() -> ArrayMesh:
	# Recess, bevel, fascia, drip edge and return to the structural wall.
	var corners := [Vector2(.482,.004),Vector2(.482,.087),Vector2(.494,.108),
		Vector2(.536,.108),Vector2(.545,.087),Vector2(.545,-.075)]
	for i in 5:
		_section(corners[i],corners[i+1],[.42,.79,1.,.86,.59][i])
	var high := indices
	indices = PackedInt32Array()
	_section(corners[0],corners[2],.55)
	_section(corners[2],corners[3],1.)
	_section(corners[3],corners[5],.64)
	var medium := indices
	indices = PackedInt32Array()
	_section(corners[0],corners[4],.81)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = high
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.018:medium,.055:indices})
	return mesh
