extends SceneTree
## Turns build/glb/<set>/*.glb into the game's own mesh files with levels of detail.
## godot --headless --script tools/godot/build_meshes.gd -- [names]
func _init() -> void:
	var want := OS.get_cmdline_user_args()
	for q in ["pc", "phone"]:
		var folder := "res://build/glb/%s/" % q
		for f in DirAccess.get_files_at(folder):
			var name := f.get_basename()
			if not f.ends_with(".glb") or (want.size() and name not in want):
				continue
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			state.handle_binary_image = GLTFState.HANDLE_BINARY_DISCARD_TEXTURES if "HANDLE_BINARY_DISCARD_TEXTURES" in state else 0
			var err := doc.append_from_file(ProjectSettings.globalize_path(folder + f), state)
			if err != OK:
				printerr("cannot read ", f)
				continue
			var root := doc.generate_scene(state)
			var found := root.find_children("*", "MeshInstance3D", true, false) + root.find_children("*", "ImporterMeshInstance3D", true, false)
			for node in found:
				var from: Mesh = node.mesh if node is MeshInstance3D else node.mesh.get_mesh()
				_save(from, q, name if found.size() == 1 else name + "_" + str(node.name).to_lower(), name.begins_with("shop") or name.begins_with("flat"))
			root.free()
	quit()


func _save(from: Mesh, q: String, name: String, fixed: bool) -> void:
	var im := ImporterMesh.new()
	for i in from.get_surface_count():
		var mat := from.surface_get_material(i)
		var a := from.surface_get_arrays(i)
		if a[Mesh.ARRAY_TANGENT] == null and a[Mesh.ARRAY_TEX_UV] != null:
			var st := SurfaceTool.new()
			st.create_from(from, i)
			st.generate_tangents()
			a = st.commit_to_arrays()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, mat.resource_name if mat else "x")
	if (not fixed and not (q == "phone" and name.contains("crate"))) or name.contains("goods") or name.contains("beans"):
		im.generate_lods(25.0, 60.0, [])
	var mesh := im.get_mesh()
	if fixed and not (name.contains("goods") or name.contains("beans") or name.contains("glass") or name.contains("lamp") or name.contains("fan")):
		var names := range(mesh.get_surface_count()).map(func(i): return mesh.surface_get_name(i))
		var err := mesh.lightmap_unwrap(Transform3D.IDENTITY, 0.1 if q == "pc" else 0.2)
		if err != OK:
			printerr("no light map space for ", name)
		for i in names.size():
			mesh.surface_set_name(i, names[i])
	var out := "res://assets/%s/%s/%s.res" % [name.get_slice("_", 0) if fixed or name.begins_with("robot") else "objects", q, name.trim_prefix("shop_").trim_prefix("flat_")]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	ResourceSaver.save(mesh, out, ResourceSaver.FLAG_COMPRESS)
	var tris := 0
	var lods := []
	for i in mesh.get_surface_count():
		tris += mesh.surface_get_array_index_len(i) / 3
		lods.append(im.get_surface_lod_count(i))
	print("%s %s: %d triangles, %s levels, %s" % [q, name, tris, lods, range(mesh.get_surface_count()).map(func(i): return mesh.surface_get_name(i))])
