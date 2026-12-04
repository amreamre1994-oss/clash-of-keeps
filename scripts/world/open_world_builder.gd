class_name OpenWorldBuilder
extends RefCounted

static func build_world(parent: Node3D) -> Dictionary:
	var env_root := Node3D.new()
	env_root.name = "EnvironmentGeometry"
	parent.add_child(env_root)

	# 1. Base ground planes for each zone
	_add_floor(env_root, Vector3(0, -0.1, 0), Vector2(210, 210), Color(0.24, 0.56, 0.22), 0.90) # Outer lush meadow green
	_add_floor(env_root, Vector3(60, -0.05, 0), Vector2(68, 92), Color(0.26, 0.62, 0.24), 0.88) # Solar Meadow
	_add_floor(env_root, Vector3(0, -0.04, -61), Vector2(88, 68), Color(0.68, 0.50, 0.32), 0.88) # Crystal Canyon sandstone
	_add_floor(env_root, Vector3(-60, -0.04, 0), Vector2(68, 92), Color(0.15, 0.16, 0.22), 0.70) # Crimson Reactor dark metal

	# 2. Hub City Stone Plaza (0, 0)
	var hub_plaza := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 26.0
	cyl.bottom_radius = 26.5
	cyl.height = 0.22
	cyl.radial_segments = 16
	hub_plaza.mesh = cyl
	hub_plaza.material_override = MechaMeshFactory.mat(Color(0.36, 0.41, 0.49), Color.BLACK, 0.0, 0.95, 0.0, 0.0)
	hub_plaza.position = Vector3(0, -0.02, 0)
	env_root.add_child(hub_plaza)

	# Inner bright tiled courtyard ring
	var hub_inner := MeshInstance3D.new()
	var icyl := CylinderMesh.new()
	icyl.top_radius = 15.5
	icyl.bottom_radius = 15.5
	icyl.height = 0.24
	icyl.radial_segments = 16
	hub_inner.mesh = icyl
	hub_inner.material_override = MechaMeshFactory.mat(Color(0.48, 0.53, 0.60), Color.BLACK, 0.0, 0.95, 0.0, 0.0)
	hub_inner.position = Vector3(0, 0.0, 0)
	env_root.add_child(hub_inner)

	# Glowing safe-zone perimeter ring
	_add_glow_ring(env_root, Vector3(0, 0.11, 0), 25.0, 0.45, Color(0.20, 0.88, 1.0), 24)
	_add_glow_ring(env_root, Vector3(0, 0.11, 0), 10.5, 0.28, Color(0.22, 0.92, 0.60), 24)

	# Stone pathways radiating from Hub to 3 combat zones
	_add_path_strip(env_root, Vector3(24, 0.06, 0), Vector2(28, 7.2), Color(0.52, 0.55, 0.58))
	_add_path_strip(env_root, Vector3(0, 0.06, -24), Vector2(7.2, 28), Color(0.58, 0.52, 0.42))
	_add_path_strip(env_root, Vector3(-24, 0.06, 0), Vector2(28, 7.2), Color(0.26, 0.28, 0.36))

	# Hub Central Energy Fountain (with solid collision cylinder)
	var fountain := MechaMeshFactory.build_hub_fountain()
	env_root.add_child(fountain)
	_add_cyl_collider(env_root, Vector3(0, 1.0, 0), 3.9, 2.4)

	# Hub City Perimeter Wall Segments with 3 wide open gates (East, North, West)
	var wall_angles := [25, 48, 72, 112, 138, 160, 202, 226, 252, 292, 316, 338]
	for deg in wall_angles:
		var rad := deg_to_rad(float(deg))
		var p := Vector3(cos(rad) * 26.2, 0, sin(rad) * 26.2)
		var seg := Node3D.new()
		seg.position = p
		seg.rotation.y = -rad + PI * 0.5
		env_root.add_child(seg)
		MechaMeshFactory.add_box(seg, Vector3(7.4, 2.2, 1.4), Vector3(0, 1.1, 0), MechaMeshFactory.mat(Color(0.56, 0.60, 0.68), Color.BLACK, 0.0, 0.7, 0.15))
		MechaMeshFactory.add_box(seg, Vector3(7.5, 0.2, 1.5), Vector3(0, 1.85, 0), MechaMeshFactory.mat(Color(0.22, 0.85, 1.0), Color(0.18, 0.82, 1.0), 1.4, 0.25, 0.0))
		_add_box_collider(seg, Vector3(0, 1.1, 0), Vector3(7.4, 2.4, 1.6))

	# Gate Arch Pillars + Glowing Gate Markers + Floating Zone Signs
	_add_gate_arch(env_root, Vector3(26.2, 0, 0), 0.0, Color(0.30, 0.92, 0.38), "المرج الشمسي (لفل 1-2)")
	_add_gate_arch(env_root, Vector3(0, 0, -26.2), PI * 0.5, Color(1.0, 0.68, 0.20), "وادي الكريستال (لفل 3-4)")
	_add_gate_arch(env_root, Vector3(-26.2, 0, 0), 0.0, Color(1.0, 0.30, 0.26), "المفاعل القرمزي (لفل 5-6)")

	# Decorative stone stepping pads along the 3 hub roads
	var pad_mat := MechaMeshFactory.mat(Color(0.62, 0.65, 0.70), Color.BLACK, 0.0, 0.94, 0.0, 0.0)
	for step_d in [16.5, 20.5, 24.5, 30.0, 34.5]:
		MechaMeshFactory.add_box(env_root, Vector3(2.4, 0.14, 3.8), Vector3(step_d, 0.03, 0), pad_mat)
		MechaMeshFactory.add_box(env_root, Vector3(3.8, 0.14, 2.4), Vector3(0, 0.03, -step_d), pad_mat)
		MechaMeshFactory.add_box(env_root, Vector3(2.4, 0.14, 3.8), Vector3(-step_d, 0.03, 0), pad_mat)

	# Hub Decorative Bushes & Lamps
	for b_pos in [
		Vector3(14, 0, 14), Vector3(-14, 0, 14), Vector3(14, 0, -14), Vector3(-14, 0, -14),
		Vector3(20, 0, 9), Vector3(20, 0, -9), Vector3(-20, 0, 9), Vector3(-20, 0, -9)
	]:
		var bush := MechaMeshFactory.build_bush(Color(0.22, 0.78, 0.34), 1.1)
		bush.position = b_pos
		env_root.add_child(bush)

	# 3. Solar Meadow Props & Boss Arena (+76, 0)
	_add_glow_ring(env_root, Vector3(76, 0.10, 0), 12.5, 0.35, Color(1.0, 0.78, 0.18), 24)
	_add_floor(env_root, Vector3(76, 0.02, 0), Vector2(22, 22), Color(0.42, 0.76, 0.38), 0.8)
	var meadow_pillars := [
		Vector3(44, 0, 14), Vector3(44, 0, -14),
		Vector3(56, 0, 26), Vector3(56, 0, -26),
		Vector3(64, 0, 11), Vector3(64, 0, -11),
		Vector3(84, 0, 22), Vector3(84, 0, -22)
	]
	for p in meadow_pillars:
		var pil := MechaMeshFactory.build_pillar(3.0, 0.95, Color(0.76, 0.74, 0.68), Color(0.28, 0.92, 0.45))
		pil.position = p
		env_root.add_child(pil)
		_add_cyl_collider(env_root, p + Vector3(0, 1.5, 0), 1.1, 3.2)

	for bp in [
		Vector3(38, 0, 24), Vector3(49, 0, -28), Vector3(70, 0, 32), Vector3(72, 0, -32),
		Vector3(87, 0, 12), Vector3(87, 0, -12), Vector3(42, 0, 6), Vector3(42, 0, -6)
	]:
		var bush := MechaMeshFactory.build_bush(Color(0.20, 0.68, 0.25), 1.25)
		bush.position = bp
		env_root.add_child(bush)

	for cp in [Vector3(52, 0, 18), Vector3(52, 0, -18), Vector3(82, 0, 9), Vector3(82, 0, -9)]:
		var cr := MechaMeshFactory.build_crate(Color(0.22, 0.92, 1.0))
		cr.position = cp
		env_root.add_child(cr)
		_add_box_collider(env_root, cp + Vector3(0, 0.5, 0), Vector3(1.25, 1.2, 1.25))

	# 4. Crystal Canyon Props & Boss Arena (0, -78)
	_add_glow_ring(env_root, Vector3(0, 0.10, -78), 13.0, 0.38, Color(0.88, 0.28, 1.0), 24)
	var canyon_crystals := [
		Vector3(-22, 0, -44), Vector3(22, 0, -44),
		Vector3(-28, 0, -64), Vector3(28, 0, -64),
		Vector3(-15, 0, -56), Vector3(15, 0, -56),
		Vector3(-24, 0, -86), Vector3(24, 0, -86)
	]
	for idx in canyon_crystals.size():
		var p: Vector3 = canyon_crystals[idx]
		var ccol := Color(0.24, 0.88, 1.0) if idx % 2 == 0 else Color(0.84, 0.34, 1.0)
		var clus := MechaMeshFactory.build_crystal_cluster(ccol, 1.35)
		clus.position = p
		env_root.add_child(clus)
		_add_cyl_collider(env_root, p + Vector3(0, 1.2, 0), 1.05, 2.5)

	for cp in [Vector3(-12, 0, -42), Vector3(12, 0, -42), Vector3(-16, 0, -72), Vector3(16, 0, -72)]:
		var pil := MechaMeshFactory.build_pillar(3.6, 1.05, Color(0.76, 0.56, 0.38), Color(0.96, 0.65, 0.22))
		pil.position = cp
		env_root.add_child(pil)
		_add_cyl_collider(env_root, cp + Vector3(0, 1.8, 0), 1.15, 3.6)

	# 5. Crimson Reactor Props & Citadel (-76, 0)
	_add_glow_ring(env_root, Vector3(-76, 0.10, 0), 13.5, 0.42, Color(1.0, 0.22, 0.20), 24)
	_add_path_strip(env_root, Vector3(-58, 0.04, 12), Vector2(44, 0.6), Color(0.95, 0.32, 0.14), true)
	_add_path_strip(env_root, Vector3(-58, 0.04, -12), Vector2(44, 0.6), Color(0.95, 0.32, 0.14), true)
	for rp in [
		Vector3(-44, 0, 12), Vector3(-44, 0, -12),
		Vector3(-60, 0, 22), Vector3(-60, 0, -22),
		Vector3(-64, 0, 11), Vector3(-64, 0, -11),
		Vector3(-86, 0, 20), Vector3(-86, 0, -20)
	]:
		var pil := MechaMeshFactory.build_pillar(4.0, 1.05, Color(0.24, 0.26, 0.34), Color(1.0, 0.28, 0.20))
		pil.position = rp
		env_root.add_child(pil)
		_add_cyl_collider(env_root, rp + Vector3(0, 2.0, 0), 1.15, 4.0)

	# 6. Outer World Invisible + Visible Perimeter Barriers
	var bounds := [
		{"pos": Vector3(0, 2, -96), "size": Vector3(196, 5, 3)},
		{"pos": Vector3(0, 2, 52), "size": Vector3(196, 5, 3)},
		{"pos": Vector3(95, 2, -22), "size": Vector3(3, 5, 152)},
		{"pos": Vector3(-95, 2, -22), "size": Vector3(3, 5, 152)}
	]
	for b in bounds:
		_add_box_collider(env_root, b["pos"], b["size"])
		MechaMeshFactory.add_box(env_root, b["size"] * Vector3(1, 0.5, 1), b["pos"] - Vector3(0, 1.0, 0), MechaMeshFactory.mat(Color(0.24, 0.28, 0.35), Color.BLACK, 0.0, 0.6, 0.2))

	# Floor static body for rays / grounded physics
	_add_box_collider(env_root, Vector3(0, -1.0, 0), Vector3(220, 2.0, 220))

	return {
		"fountain": fountain,
		"npc_positions": {
			"quest_commander": Vector3(0.0, 0.0, -9.5),
			"weapon_forge": Vector3(11.0, 0.0, 6.5),
			"med_bay": Vector3(-11.0, 0.0, 6.5)
		}
	}

static func _add_floor(parent: Node3D, pos: Vector3, size: Vector2, color: Color, _roughness: float) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = MechaMeshFactory.mat(color, Color.BLACK, 0.0, 0.96, 0.0, 0.0)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _add_path_strip(parent: Node3D, pos: Vector3, size: Vector2, color: Color, glow: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = MechaMeshFactory.mat(color, color if glow else Color.BLACK, 1.4 if glow else 0.0, 0.96, 0.0, 0.0)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _add_glow_ring(parent: Node3D, pos: Vector3, radius: float, thickness: float, color: Color, segs: int) -> void:
	var m := MechaMeshFactory.mat(color, color, 1.6, 0.2, 0.0)
	for i in segs:
		var a := float(i) / float(segs) * TAU
		var next_a := float(i + 1) / float(segs) * TAU
		var mid := (a + next_a) * 0.5
		var seg_len := radius * TAU / float(segs) * 0.98
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(seg_len, 0.08, thickness)
		seg.mesh = bm
		seg.material_override = m
		seg.position = pos + Vector3(cos(mid) * radius, 0, sin(mid) * radius)
		seg.rotation.y = -mid + PI * 0.5
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(seg)

static func _add_gate_arch(parent: Node3D, pos: Vector3, rot_y: float, glow_col: Color, sign_text: String = "") -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot_y
	parent.add_child(g)
	var stone := MechaMeshFactory.mat(Color(0.56, 0.60, 0.68), Color.BLACK, 0.0, 0.85, 0.1, 0.1)
	var glow := MechaMeshFactory.mat(glow_col, glow_col, 2.0, 0.2, 0.0)
	MechaMeshFactory.add_box(g, Vector3(1.6, 4.4, 1.6), Vector3(0, 2.2, -4.6), stone)
	MechaMeshFactory.add_box(g, Vector3(1.6, 4.4, 1.6), Vector3(0, 2.2, 4.6), stone)
	MechaMeshFactory.add_box(g, Vector3(1.4, 0.8, 10.8), Vector3(0, 4.6, 0), stone)
	MechaMeshFactory.add_box(g, Vector3(1.5, 0.25, 9.4), Vector3(0, 4.2, 0), glow)
	if not sign_text.is_empty():
		var lbl := Label3D.new()
		lbl.text = sign_text
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 48
		lbl.outline_size = 12
		lbl.modulate = glow_col.lightened(0.3)
		lbl.position = Vector3(0, 5.75, 0)
		g.add_child(lbl)
	_add_box_collider(g, Vector3(0, 2.2, -4.6), Vector3(1.7, 4.4, 1.7))
	_add_box_collider(g, Vector3(0, 2.2, 4.6), Vector3(1.7, 4.4, 1.7))

static func _add_cyl_collider(parent: Node3D, pos: Vector3, radius: float, height: float) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	sb.add_child(cs)
	parent.add_child(sb)

static func _add_box_collider(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	parent.add_child(sb)
