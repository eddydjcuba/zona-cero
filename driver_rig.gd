extends RefCounted
## Animation skeleton only. The visible character is a separate high resolution mesh.
static func make()->Node3D:
	var root=Node3D.new()
	var skeleton=Skeleton3D.new()
	root.add_child(skeleton)
	var rows=JSON.parse_string(FileAccess.get_file_as_string("res://driver_rig.json"))
	for row in rows:
		skeleton.add_bone(row.name)
	for i in rows.size():
		var row=rows[i]
		skeleton.set_bone_parent(i,int(row.parent))
		var v=row.rest
		var basis=Basis(Vector3(v[0],v[1],v[2]),Vector3(v[3],v[4],v[5]),Vector3(v[6],v[7],v[8]))
		var rest=Transform3D(basis,Vector3(v[9],v[10],v[11]))
		skeleton.set_bone_rest(i,rest)
		skeleton.set_bone_pose(i,rest)
	return root
