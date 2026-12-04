class_name AssetLibrary
extends RefCounted

static var _scene_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _stylized_shader: Shader = null

static func get_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path]
	var s := load(path) as PackedScene
	if s:
		_scene_cache[path] = s
	return s

static func get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t := load(path) as Texture2D
	if t:
		_tex_cache[path] = t
	return t

static func get_stylized_shader() -> Shader:
	if _stylized_shader == null:
		_stylized_shader = load("res://assets/shaders/stylized_3d.gdshader") as Shader
	return _stylized_shader

static func make_stylized_material(
	albedo_col: Color,
	tex: Texture2D = null,
	uv_scale: Vector2 = Vector2.ONE,
	rim_str: float = 0.14,
	emission_col: Color = Color.BLACK,
	emission_en: float = 0.0,
	rim_col: Color = Color(1.0, 0.96, 0.86),
	spec_str: float = 0.0
) -> ShaderMaterial:
	var smat := ShaderMaterial.new()
	smat.shader = get_stylized_shader()
	smat.set_shader_parameter("albedo_color", albedo_col)
	smat.set_shader_parameter("uv_scale", uv_scale)
	smat.set_shader_parameter("rim_strength", rim_str)
	smat.set_shader_parameter("rim_color", Vector3(rim_col.r, rim_col.g, rim_col.b))
	smat.set_shader_parameter("spec_strength", spec_str)
	smat.set_shader_parameter("emission_color", Vector3(emission_col.r, emission_col.g, emission_col.b))
	smat.set_shader_parameter("emission_energy", emission_en)
	if tex != null:
		smat.set_shader_parameter("albedo_tex", tex)
		smat.set_shader_parameter("use_texture", true)
	else:
		smat.set_shader_parameter("use_texture", false)
	return smat

static func spawn_prop(glb_path: String, target_height: float = -1.0, uniform_scale: float = 1.0, yaw_deg: float = 0.0, tint: Color = Color.WHITE, tint_strength: float = 0.0, palette_map: Dictionary = {}, rim_strength: float = 0.08) -> Node3D:
	var res := spawn_normalized_model(glb_path, target_height if target_height > 0.0 else 0.0, yaw_deg, tint, tint_strength, uniform_scale, palette_map, rim_strength)
	return res["root"]

static func spawn_prop_exact(
	glb_path: String,
	scale_vec: Vector3,
	yaw_deg: float = 0.0,
	tint: Color = Color.WHITE,
	tint_strength: float = 0.0,
	palette_map: Dictionary = {},
	rim_strength: float = 0.08
) -> Node3D:
	var wrapper := Node3D.new()
	var pivot := Node3D.new()
	pivot.name = "ModelPivot"
	pivot.rotation_degrees.y = yaw_deg
	wrapper.add_child(pivot)

	var scene := get_scene(glb_path)
	if scene == null:
		push_warning("AssetLibrary: missing model " + glb_path)
		return wrapper

	var inst := scene.instantiate() as Node3D
	if inst == null:
		return wrapper
	_strip_embedded_lights_and_cameras(inst)
	pivot.add_child(inst)

	var meshes: Array[MeshInstance3D] = []
	var aabb_box := _gather_meshes_and_aabb(inst, Transform3D.IDENTITY, meshes)
	inst.scale = scale_vec
	if not _has_skeleton(inst) and aabb_box["valid"]:
		var aabb: AABB = aabb_box["aabb"]
		var c := aabb.get_center()
		inst.position = Vector3(-c.x * scale_vec.x, -aabb.position.y * scale_vec.y, -c.z * scale_vec.z)
	else:
		inst.position = Vector3.ZERO

	_apply_stylized_materials(meshes, palette_map, tint, tint_strength, rim_strength)
	return wrapper

static func spawn_character_model(
	glb_path: String,
	scale_vec: Vector3,
	yaw_deg: float = 180.0,
	palette_map: Dictionary = {},
	tint: Color = Color.WHITE,
	tint_strength: float = 0.0,
	hide_mesh_names: Array = [],
	rim_strength: float = 0.22,
	rim_col: Color = Color(1.0, 0.96, 0.86),
	spec_str: float = 0.0
) -> Dictionary:
	var wrapper := Node3D.new()
	var pivot := Node3D.new()
	pivot.name = "ModelPivot"
	pivot.rotation_degrees.y = yaw_deg
	wrapper.add_child(pivot)

	var scene := get_scene(glb_path)
	if scene == null:
		push_warning("AssetLibrary: missing model " + glb_path)
		return {"root": wrapper, "anim": null, "meshes": []}

	var inst := scene.instantiate() as Node3D
	if inst == null:
		return {"root": wrapper, "anim": null, "meshes": []}
	_strip_embedded_lights_and_cameras(inst)
	pivot.add_child(inst)

	inst.scale = scale_vec
	inst.position = Vector3.ZERO

	var all_meshes: Array[MeshInstance3D] = []
	_gather_meshes(inst, all_meshes)

	var visible_meshes: Array[MeshInstance3D] = []
	for mi in all_meshes:
		var mname := mi.name.to_lower()
		var hidden := false
		for pattern in hide_mesh_names:
			if String(pattern).to_lower() in mname:
				hidden = true
				break
		if hidden:
			mi.visible = false
		else:
			visible_meshes.append(mi)

	_apply_stylized_materials(visible_meshes, palette_map, tint, tint_strength, rim_strength, rim_col, spec_str)

	var anim := _find_animation_player(inst)
	if anim:
		_configure_loops(anim)

	return {"root": wrapper, "anim": anim, "meshes": visible_meshes}

static func spawn_normalized_model(
	glb_path: String,
	target_height: float,
	yaw_deg: float = 180.0,
	tint: Color = Color.WHITE,
	tint_strength: float = 0.0,
	fallback_scale: float = 1.0,
	palette_map: Dictionary = {},
	rim_strength: float = 0.14
) -> Dictionary:
	var wrapper := Node3D.new()
	var pivot := Node3D.new()
	pivot.name = "ModelPivot"
	pivot.rotation_degrees.y = yaw_deg
	wrapper.add_child(pivot)

	var scene := get_scene(glb_path)
	if scene == null:
		push_warning("AssetLibrary: missing model " + glb_path)
		return {"root": wrapper, "anim": null, "meshes": []}

	var inst := scene.instantiate() as Node3D
	if inst == null:
		return {"root": wrapper, "anim": null, "meshes": []}
	_strip_embedded_lights_and_cameras(inst)
	pivot.add_child(inst)

	var meshes: Array[MeshInstance3D] = []
	var has_skel := _has_skeleton(inst)

	if has_skel:
		_gather_meshes(inst, meshes)
		inst.scale = Vector3.ONE * (target_height * 0.5 if target_height > 0.0 else fallback_scale)
		inst.position = Vector3.ZERO
	else:
		var aabb_box := _gather_meshes_and_aabb(inst, Transform3D.IDENTITY, meshes)
		if target_height > 0.0 and aabb_box["valid"]:
			var aabb: AABB = aabb_box["aabb"]
			var h := maxf(0.05, aabb.size.y)
			var sc := target_height / h
			inst.scale = Vector3.ONE * sc
			var c := aabb.get_center()
			inst.position = Vector3(-c.x * sc, -aabb.position.y * sc, -c.z * sc)
		else:
			inst.scale = Vector3.ONE * fallback_scale
			if aabb_box["valid"]:
				var aabb2: AABB = aabb_box["aabb"]
				inst.position = Vector3(0.0, -aabb2.position.y * fallback_scale, 0.0)

	_apply_stylized_materials(meshes, palette_map, tint, tint_strength, rim_strength)

	var anim := _find_animation_player(inst)
	if anim:
		_configure_loops(anim)

	return {"root": wrapper, "anim": anim, "meshes": meshes}

static func _strip_embedded_lights_and_cameras(node: Node) -> void:
	for ch in node.get_children():
		if ch is Light3D or ch is Camera3D:
			node.remove_child(ch)
			ch.free()
		else:
			_strip_embedded_lights_and_cameras(ch)

static func _has_skeleton(node: Node) -> bool:
	if node is Skeleton3D:
		return true
	for ch in node.get_children():
		if _has_skeleton(ch):
			return true
	return false

static func _gather_meshes(node: Node, out_meshes: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out_meshes.append(node as MeshInstance3D)
	for ch in node.get_children():
		_gather_meshes(ch, out_meshes)

static func _gather_meshes_and_aabb(node: Node, parent_xform: Transform3D, out_meshes: Array[MeshInstance3D]) -> Dictionary:
	var cur_xform := parent_xform
	if node is Node3D:
		cur_xform = parent_xform * (node as Node3D).transform
	var has_aabb := false
	var combined := AABB()
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		out_meshes.append(mi)
		var local_aabb := mi.get_aabb()
		if local_aabb.size.length_squared() > 0.00001:
			var world_aabb := cur_xform * local_aabb
			combined = world_aabb
			has_aabb = true
	for ch in node.get_children():
		var sub := _gather_meshes_and_aabb(ch, cur_xform, out_meshes)
		if sub["valid"]:
			if has_aabb:
				combined = combined.merge(sub["aabb"])
			else:
				combined = sub["aabb"]
				has_aabb = true
	return {"valid": has_aabb, "aabb": combined}

static func _apply_stylized_materials(
	meshes: Array[MeshInstance3D],
	palette_map: Dictionary,
	tint: Color,
	tint_strength: float,
	rim_strength: float,
	rim_col: Color = Color(1.0, 0.96, 0.86),
	spec_str: float = 0.0
) -> void:
	for mi in meshes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh == null:
			continue
		var surf_cnt := mi.mesh.get_surface_count()
		for i in surf_cnt:
			var base_mat := mi.get_active_material(i)
			var mat_name := ""
			var col := Color(0.85, 0.85, 0.85)
			var tex: Texture2D = null
			var em_col := Color.BLACK
			var em_en := 0.0

			if base_mat is StandardMaterial3D:
				var src := base_mat as StandardMaterial3D
				mat_name = src.resource_name.to_lower().strip_edges()
				col = src.albedo_color
				tex = src.albedo_texture
				if src.emission_enabled:
					em_col = src.emission
					em_en = minf(src.emission_energy_multiplier, 0.85)
			elif base_mat != null:
				mat_name = base_mat.resource_name.to_lower().strip_edges()

			var matched: Variant = null
			if not palette_map.is_empty():
				if palette_map.has(mat_name):
					matched = palette_map[mat_name]
				else:
					var best_len := -1
					for k in palette_map.keys():
						var ks := String(k).to_lower()
						if ks in mat_name and ks.length() > best_len:
							best_len = ks.length()
							matched = palette_map[k]

			if matched != null:
				if matched is Color:
					col = matched
				elif matched is Dictionary:
					var d := matched as Dictionary
					col = d.get("color", col)
					em_col = d.get("emission", Color.BLACK)
					em_en = float(d.get("energy", 0.0))
				tex = null
			elif tex != null:
				col = Color.WHITE.lerp(tint, tint_strength)
			else:
				if mat_name == "green":
					col = Color(0.24, 0.72, 0.20)
				elif mat_name == "berry":
					col = Color(0.95, 0.20, 0.26)
				elif mat_name == "wood":
					col = Color(0.46, 0.28, 0.16)
				elif mat_name == "rock":
					col = Color(0.48, 0.50, 0.56)
				elif mat_name == "light":
					col = Color(0.65, 0.96, 1.0)
					em_col = col
					em_en = 0.85
				elif mat_name == "screen":
					col = Color(0.18, 0.82, 0.96)
					em_col = col
					em_en = 0.55
				if tint_strength > 0.01:
					col = col.lerp(tint, tint_strength)

			var smat := make_stylized_material(col, tex, Vector2.ONE, rim_strength, em_col, em_en, rim_col, spec_str)
			mi.set_surface_override_material(i, smat)

static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var found := _find_animation_player(ch)
		if found:
			return found
	return null

static func _configure_loops(anim: AnimationPlayer) -> void:
	for anim_name in anim.get_animation_list():
		var lower := String(anim_name).to_lower()
		if "idle" in lower or "run" in lower or "walk" in lower or "sentinel" in lower or "flight" in lower:
			var res := anim.get_animation(anim_name)
			if res:
				res.loop_mode = Animation.LOOP_LINEAR

static func play_best_anim(anim: AnimationPlayer, keywords: Array, blend: float = 0.14) -> void:
	if not is_instance_valid(anim):
		return
	var names := anim.get_animation_list()
	if names.is_empty():
		return
	var chosen := ""
	for kw in keywords:
		var lkw := String(kw).to_lower()
		for n in names:
			if lkw in String(n).to_lower():
				chosen = n
				break
		if not chosen.is_empty():
			break
	if chosen.is_empty():
		chosen = names[0]
	if anim.current_animation != chosen or not anim.is_playing():
		anim.play(chosen, blend)

static func add_contact_shadow(parent: Node3D, radius: float = 1.25) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = get_tex("res://assets/textures/contact_shadow.png")
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.88)
	mat.no_depth_test = false
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.04, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func make_textured_ring(radius: float, color: Color, alpha: float = 0.85) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = get_tex("res://assets/textures/vfx_ring.png")
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func make_ground_glow(radius: float, color: Color, alpha: float = 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = get_tex("res://assets/textures/vfx_glow.png")
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.05, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
