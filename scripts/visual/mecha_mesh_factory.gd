class_name MechaMeshFactory
extends RefCounted

static var _mat_cache: Dictionary = {}

static func clear_cache() -> void:
	_mat_cache.clear()

static func mat(color: Color, emission: Color = Color.BLACK, emission_energy: float = 0.0, _roughness: float = 0.45, _metallic: float = 0.1, _specular: float = 0.35) -> Material:
	var key := "%s|%s|%.2f" % [color.to_html(), emission.to_html(), emission_energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := AssetLibrary.make_stylized_material(color, null, Vector2.ONE, 0.12, emission, emission_energy * 0.45)
	_mat_cache[key] = m
	return m

static func make_ring_mesh(inner_r: float, outer_r: float, rings: int = 24) -> TorusMesh:
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = rings
	tm.ring_segments = 10
	return tm

static func add_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO, name_str: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func add_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, material: Material, radial_segs: int = 12, rot_deg: Vector3 = Vector3.ZERO, name_str: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = radial_segs
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func add_sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, segs: int = 12, name_str: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segs
	mesh.rings = 8
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

static func build_hero_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "HeroRig"

	var suit_blue := mat(Color(0.14, 0.56, 0.96), Color.BLACK, 0.0, 0.4, 0.2)
	var suit_dark := mat(Color(0.15, 0.19, 0.28), Color.BLACK, 0.0, 0.5, 0.3)
	var armor_orange := mat(Color(1.0, 0.48, 0.12), Color.BLACK, 0.0, 0.35, 0.15)
	var skin := mat(Color(0.98, 0.80, 0.64), Color.BLACK, 0.0, 0.55, 0.0)
	var glow_cyan := mat(Color(0.18, 0.92, 1.0), Color(0.18, 0.92, 1.0), 2.4, 0.2, 0.0)
	var hair_cyan := mat(Color(0.12, 0.82, 0.95), Color(0.05, 0.3, 0.4), 0.3, 0.4, 0.0)

	# Torso & backpack
	var torso := Node3D.new()
	torso.name = "Body"
	torso.position = Vector3(0, 0.95, 0)
	root.add_child(torso)

	add_box(torso, Vector3(0.68, 0.72, 0.44), Vector3.ZERO, suit_blue)
	add_box(torso, Vector3(0.74, 0.24, 0.48), Vector3(0, 0.16, 0), armor_orange)
	add_box(torso, Vector3(0.24, 0.22, 0.08), Vector3(0, 0.06, -0.25), glow_cyan) # chest core (-Z is forward)
	# Jetpack
	add_box(torso, Vector3(0.46, 0.52, 0.24), Vector3(0, 0.04, 0.30), suit_dark)
	add_cyl(torso, 0.09, 0.11, 0.26, Vector3(-0.14, -0.14, 0.32), glow_cyan, 8)
	add_cyl(torso, 0.09, 0.11, 0.26, Vector3(0.14, -0.14, 0.32), glow_cyan, 8)

	# Head + spiky stylized crest + glowing visor
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.62, 0)
	root.add_child(head)

	add_sphere(head, 0.36, Vector3.ZERO, skin, 14)
	add_box(head, Vector3(0.76, 0.34, 0.72), Vector3(0, 0.14, 0.02), suit_dark) # helmet shell
	add_box(head, Vector3(0.62, 0.22, 0.12), Vector3(0, -0.02, -0.34), glow_cyan) # glowing visor
	# Spiky Brawl-style crest
	add_box(head, Vector3(0.16, 0.30, 0.42), Vector3(0, 0.36, 0.0), armor_orange, Vector3(-18, 0, 0))
	add_box(head, Vector3(0.14, 0.24, 0.24), Vector3(-0.18, 0.32, 0.08), hair_cyan, Vector3(-15, 0, 22))
	add_box(head, Vector3(0.14, 0.24, 0.24), Vector3(0.18, 0.32, 0.08), hair_cyan, Vector3(-15, 0, -22))

	# Legs
	var left_leg := Node3D.new()
	left_leg.name = "LeftLeg"
	left_leg.position = Vector3(-0.19, 0.56, 0)
	root.add_child(left_leg)
	add_box(left_leg, Vector3(0.24, 0.48, 0.26), Vector3(0, -0.22, 0), suit_dark)
	add_box(left_leg, Vector3(0.26, 0.16, 0.34), Vector3(0, -0.44, -0.04), armor_orange)

	var right_leg := Node3D.new()
	right_leg.name = "RightLeg"
	right_leg.position = Vector3(0.19, 0.56, 0)
	root.add_child(right_leg)
	add_box(right_leg, Vector3(0.24, 0.48, 0.26), Vector3(0, -0.22, 0), suit_dark)
	add_box(right_leg, Vector3(0.26, 0.16, 0.34), Vector3(0, -0.44, -0.04), armor_orange)

	# Arms + Weapon Mount
	var left_arm := Node3D.new()
	left_arm.name = "LeftArm"
	left_arm.position = Vector3(-0.46, 1.15, 0)
	root.add_child(left_arm)
	add_box(left_arm, Vector3(0.22, 0.46, 0.22), Vector3(0, -0.18, 0), suit_blue)
	add_sphere(left_arm, 0.13, Vector3(0, -0.42, 0), armor_orange, 10)

	var right_arm := Node3D.new()
	right_arm.name = "RightArm"
	right_arm.position = Vector3(0.46, 1.15, -0.08)
	root.add_child(right_arm)
	add_box(right_arm, Vector3(0.22, 0.42, 0.22), Vector3(0, -0.10, -0.12), suit_blue, Vector3(65, 0, 0))
	add_sphere(right_arm, 0.13, Vector3(0, -0.20, -0.32), armor_orange, 10)

	var weapon_mount := Node3D.new()
	weapon_mount.name = "WeaponMount"
	weapon_mount.position = Vector3(0.0, -0.16, -0.38)
	right_arm.add_child(weapon_mount)

	return root

static func build_weapon_mesh(weapon_id: String, weapon_level: int = 1) -> Node3D:
	var root := Node3D.new()
	root.name = "WeaponMesh"
	var w_info: Dictionary = GameData.WEAPONS.get(weapon_id, GameData.WEAPONS["plasma_pistol"])
	var col: Color = w_info["color"]
	var steel := mat(Color(0.22, 0.26, 0.33), Color.BLACK, 0.0, 0.35, 0.55)
	var body_m := mat(Color(0.86, 0.90, 0.96), Color.BLACK, 0.0, 0.35, 0.25)
	var glow := mat(col, col, 2.8, 0.2, 0.0)
	var upgrade_gold := mat(Color(1.0, 0.82, 0.2), Color(0.8, 0.5, 0.0), 0.6, 0.3, 0.6)

	match weapon_id:
		"plasma_pistol":
			add_box(root, Vector3(0.18, 0.22, 0.58), Vector3(0, 0, -0.22), body_m)
			add_box(root, Vector3(0.12, 0.10, 0.52), Vector3(0, 0.06, -0.26), glow)
			add_cyl(root, 0.06, 0.07, 0.18, Vector3(0, 0.02, -0.54), steel, 8, Vector3(90, 0, 0))
		"twin_pulse":
			add_box(root, Vector3(0.28, 0.20, 0.68), Vector3(0, 0, -0.26), steel)
			add_cyl(root, 0.055, 0.055, 0.42, Vector3(-0.08, 0.02, -0.56), glow, 8, Vector3(90, 0, 0))
			add_cyl(root, 0.055, 0.055, 0.42, Vector3(0.08, 0.02, -0.56), glow, 8, Vector3(90, 0, 0))
		"laser_rifle":
			add_box(root, Vector3(0.18, 0.22, 0.98), Vector3(0, 0.02, -0.36), body_m)
			add_box(root, Vector3(0.22, 0.12, 0.62), Vector3(0, 0.06, -0.45), glow)
			add_box(root, Vector3(0.10, 0.12, 0.24), Vector3(0, 0.18, -0.25), steel) # scope
		"arc_cannon":
			add_box(root, Vector3(0.32, 0.28, 0.72), Vector3(0, 0, -0.28), steel)
			add_cyl(root, 0.14, 0.10, 0.30, Vector3(0, 0.02, -0.62), glow, 10, Vector3(90, 0, 0))
			add_box(root, Vector3(0.38, 0.08, 0.36), Vector3(0, 0.14, -0.35), glow)
		"hypernova_cannon":
			add_box(root, Vector3(0.36, 0.34, 0.92), Vector3(0, 0.04, -0.34), steel)
			add_sphere(root, 0.17, Vector3(0, 0.06, -0.62), glow, 10)
			add_cyl(root, 0.16, 0.18, 0.35, Vector3(0, 0.04, -0.78), upgrade_gold, 12, Vector3(90, 0, 0))

	if weapon_level >= 3:
		add_box(root, Vector3(0.26, 0.06, 0.22), Vector3(0, 0.16, -0.18), upgrade_gold)
	return root

static func build_enemy_mesh(enemy_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "EnemyMesh"
	var info: Dictionary = GameData.ENEMIES.get(enemy_id, GameData.ENEMIES["scout_bot"])
	var col: Color = info["color"]
	var scale_val: float = float(info["scale"])
	var body_mat := mat(col, Color.BLACK, 0.0, 0.4, 0.25)
	var dark_mat := mat(Color(0.16, 0.18, 0.24), Color.BLACK, 0.0, 0.5, 0.45)
	var steel_mat := mat(Color(0.75, 0.80, 0.88), Color.BLACK, 0.0, 0.35, 0.55)
	var eye_glow := mat(Color(1.0, 0.92, 0.25), Color(1.0, 0.55, 0.1), 2.5, 0.2, 0.0)
	var core_glow := mat(col.lightened(0.35), col, 2.2, 0.2, 0.0)

	var rig := Node3D.new()
	rig.name = "Rig"
	rig.scale = Vector3.ONE * scale_val
	root.add_child(rig)

	match enemy_id:
		"scout_bot":
			add_cyl(rig, 0.32, 0.36, 0.68, Vector3(0, 0.65, 0), body_mat, 12)
			add_box(rig, Vector3(0.50, 0.38, 0.48), Vector3(0, 1.15, 0), dark_mat)
			add_sphere(rig, 0.14, Vector3(0, 1.16, -0.22), eye_glow, 10)
			add_box(rig, Vector3(0.18, 0.30, 0.22), Vector3(-0.20, 0.18, 0), dark_mat)
			add_box(rig, Vector3(0.18, 0.30, 0.22), Vector3(0.20, 0.18, 0), dark_mat)
			add_cyl(rig, 0.07, 0.07, 0.38, Vector3(0.42, 0.72, -0.18), steel_mat, 8, Vector3(90, 0, 0))
		"hover_drone":
			add_sphere(rig, 0.42, Vector3(0, 1.15, 0), body_mat, 14)
			add_cyl(rig, 0.55, 0.46, 0.14, Vector3(0, 1.15, 0), dark_mat, 12)
			add_box(rig, Vector3(0.36, 0.14, 0.12), Vector3(0, 1.18, -0.36), core_glow)
			add_cyl(rig, 0.22, 0.06, 0.22, Vector3(0, 0.75, 0), core_glow, 10)
			add_box(rig, Vector3(0.96, 0.08, 0.22), Vector3(0, 1.25, 0.05), steel_mat)
		"sniper_bot":
			add_box(rig, Vector3(0.56, 0.76, 0.42), Vector3(0, 0.85, 0), body_mat)
			add_box(rig, Vector3(0.44, 0.36, 0.44), Vector3(0, 1.42, 0), dark_mat)
			add_cyl(rig, 0.08, 0.08, 0.22, Vector3(0, 1.44, -0.25), eye_glow, 10, Vector3(90, 0, 0))
			add_cyl(rig, 0.06, 0.08, 0.92, Vector3(0.38, 0.98, -0.45), steel_mat, 8, Vector3(90, 0, 0))
			add_box(rig, Vector3(0.20, 0.46, 0.24), Vector3(-0.18, 0.24, 0), dark_mat)
			add_box(rig, Vector3(0.20, 0.46, 0.24), Vector3(0.18, 0.24, 0), dark_mat)
		"charger_bot":
			add_box(rig, Vector3(0.84, 0.78, 0.78), Vector3(0, 0.78, 0), body_mat)
			add_box(rig, Vector3(0.94, 0.28, 0.24), Vector3(0, 0.72, -0.42), steel_mat) # ram bumper
			add_box(rig, Vector3(0.14, 0.24, 0.44), Vector3(-0.34, 1.04, -0.32), core_glow, Vector3(-25, 0, 0))
			add_box(rig, Vector3(0.14, 0.24, 0.44), Vector3(0.34, 1.04, -0.32), core_glow, Vector3(-25, 0, 0))
			add_box(rig, Vector3(0.56, 0.14, 0.12), Vector3(0, 1.02, -0.38), eye_glow)
			add_cyl(rig, 0.22, 0.22, 0.20, Vector3(-0.44, 0.22, 0), dark_mat, 10, Vector3(0, 0, 90))
			add_cyl(rig, 0.22, 0.22, 0.20, Vector3(0.44, 0.22, 0), dark_mat, 10, Vector3(0, 0, 90))
		"heavy_gunner", "core_guard":
			add_box(rig, Vector3(0.82, 0.82, 0.62), Vector3(0, 0.88, 0), body_mat)
			add_box(rig, Vector3(0.52, 0.38, 0.46), Vector3(0, 1.46, 0), dark_mat)
			add_box(rig, Vector3(0.40, 0.14, 0.10), Vector3(0, 1.48, -0.22), eye_glow)
			add_box(rig, Vector3(0.28, 0.28, 0.10), Vector3(0, 0.92, -0.34), core_glow)
			add_cyl(rig, 0.12, 0.14, 0.65, Vector3(-0.52, 0.92, -0.28), steel_mat, 10, Vector3(90, 0, 0))
			add_cyl(rig, 0.12, 0.14, 0.65, Vector3(0.52, 0.92, -0.28), steel_mat, 10, Vector3(90, 0, 0))
			add_box(rig, Vector3(0.26, 0.46, 0.30), Vector3(-0.24, 0.24, 0), dark_mat)
			add_box(rig, Vector3(0.26, 0.46, 0.30), Vector3(0.24, 0.24, 0), dark_mat)
		_:
			# Boss chassis (imposing mech titan with glowing core and shoulder cannons + crown)
			var gold := mat(Color(1.0, 0.82, 0.18), Color(0.8, 0.5, 0.05), 0.7, 0.25, 0.6)
			add_box(rig, Vector3(0.96, 0.92, 0.72), Vector3(0, 0.96, 0), body_mat)
			add_box(rig, Vector3(1.18, 0.36, 0.56), Vector3(0, 1.26, 0), dark_mat) # broad shoulders
			add_sphere(rig, 0.24, Vector3(0, 0.98, -0.36), core_glow, 12) # glowing reactor core
			add_box(rig, Vector3(0.56, 0.42, 0.48), Vector3(0, 1.62, 0), dark_mat)
			add_box(rig, Vector3(0.48, 0.16, 0.12), Vector3(0, 1.64, -0.23), eye_glow)
			# Boss crown spikes
			add_box(rig, Vector3(0.12, 0.26, 0.12), Vector3(-0.20, 1.94, 0), gold)
			add_box(rig, Vector3(0.14, 0.34, 0.14), Vector3(0.0, 1.98, 0), gold)
			add_box(rig, Vector3(0.12, 0.26, 0.12), Vector3(0.20, 1.94, 0), gold)
			# Twin heavy arm cannons
			add_cyl(rig, 0.14, 0.16, 0.72, Vector3(-0.68, 1.05, -0.25), steel_mat, 10, Vector3(90, 0, 0))
			add_cyl(rig, 0.14, 0.16, 0.72, Vector3(0.68, 1.05, -0.25), steel_mat, 10, Vector3(90, 0, 0))
			add_box(rig, Vector3(0.32, 0.54, 0.36), Vector3(-0.28, 0.26, 0), dark_mat)
			add_box(rig, Vector3(0.32, 0.54, 0.36), Vector3(0.28, 0.26, 0), dark_mat)

	return root

static func build_npc_mesh(npc_role: String) -> Node3D:
	var root := Node3D.new()
	root.name = "NPCMesh"
	var primary := Color(0.20, 0.62, 0.98)
	var accent := Color(1.0, 0.80, 0.22)
	if npc_role == "weapon_forge":
		primary = Color(0.96, 0.48, 0.14)
		accent = Color(0.30, 0.90, 1.0)
	elif npc_role == "med_bay":
		primary = Color(0.20, 0.86, 0.52)
		accent = Color(0.95, 0.98, 1.0)

	var body_m := mat(primary, Color.BLACK, 0.0, 0.4, 0.2)
	var dark_m := mat(Color(0.18, 0.22, 0.30), Color.BLACK, 0.0, 0.5, 0.4)
	var glow_m := mat(accent, accent, 2.0, 0.25, 0.0)

	# Standing pedestal
	add_cyl(root, 0.95, 1.15, 0.22, Vector3(0, 0.11, 0), dark_m, 16)
	add_cyl(root, 0.86, 0.88, 0.06, Vector3(0, 0.23, 0), glow_m, 16)
	# Character torso & head
	add_cyl(root, 0.42, 0.48, 0.90, Vector3(0, 0.75, 0), body_m, 12)
	add_sphere(root, 0.36, Vector3(0, 1.46, 0), dark_m, 12)
	add_box(root, Vector3(0.50, 0.16, 0.14), Vector3(0, 1.48, -0.32), glow_m)
	add_box(root, Vector3(0.26, 0.42, 0.26), Vector3(-0.54, 0.82, 0), body_m)
	add_box(root, Vector3(0.26, 0.42, 0.26), Vector3(0.54, 0.82, 0), body_m)
	if npc_role == "weapon_forge":
		# Anvil beside forge NPC
		add_box(root, Vector3(0.62, 0.44, 0.40), Vector3(0.95, 0.42, 0.1), dark_m)
		add_box(root, Vector3(0.76, 0.16, 0.46), Vector3(0.95, 0.68, 0.1), glow_m)
	elif npc_role == "med_bay":
		# Cross sign on top
		add_box(root, Vector3(0.44, 0.14, 0.12), Vector3(0, 2.05, 0), glow_m)
		add_box(root, Vector3(0.14, 0.44, 0.12), Vector3(0, 2.05, 0), glow_m)

	return root

static func build_loot_mesh(item_type: String, color: Color, is_boss_relic: bool) -> Node3D:
	var root := Node3D.new()
	var glow_m := mat(color, color, 2.5, 0.25, 0.1)
	var metal_m := mat(Color(0.85, 0.88, 0.94), color, 0.4, 0.3, 0.7)

	if item_type == "scrap":
		add_cyl(root, 0.24, 0.24, 0.14, Vector3(0, 0.35, 0), glow_m, 6, Vector3(25, 0, 0))
	elif item_type == "heal":
		add_box(root, Vector3(0.36, 0.14, 0.14), Vector3(0, 0.42, 0), glow_m)
		add_box(root, Vector3(0.14, 0.36, 0.14), Vector3(0, 0.42, 0), glow_m)
	elif is_boss_relic:
		add_sphere(root, 0.34, Vector3(0, 0.55, 0), glow_m, 10)
		add_box(root, Vector3(0.56, 0.18, 0.56), Vector3(0, 0.55, 0), metal_m, Vector3(45, 45, 0))
		# Vertical beacon beam
		var beam_m := StandardMaterial3D.new()
		beam_m.albedo_color = Color(color.r, color.g, color.b, 0.35)
		beam_m.emission_enabled = true
		beam_m.emission = color
		beam_m.emission_energy_multiplier = 2.6
		beam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var beam := add_cyl(root, 0.16, 0.24, 5.5, Vector3(0, 2.9, 0), beam_m, 10)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		add_box(root, Vector3(0.28, 0.46, 0.28), Vector3(0, 0.46, 0), glow_m, Vector3(25, 45, 15))
		add_cyl(root, 0.22, 0.22, 0.10, Vector3(0, 0.46, 0), metal_m, 8)
	return root

static func build_pillar(height: float = 3.2, radius: float = 0.85, body_col: Color = Color(0.76, 0.72, 0.64), trim_col: Color = Color(0.22, 0.88, 1.0)) -> Node3D:
	var root := Node3D.new()
	var stone := mat(body_col, Color.BLACK, 0.0, 0.75, 0.05)
	var cap := mat(body_col.darkened(0.18), Color.BLACK, 0.0, 0.65, 0.1)
	var glow := mat(trim_col, trim_col, 1.8, 0.25, 0.0)
	add_cyl(root, radius * 1.25, radius * 1.32, 0.35, Vector3(0, 0.175, 0), cap, 10)
	add_cyl(root, radius * 0.92, radius, height, Vector3(0, height * 0.5 + 0.35, 0), stone, 10)
	add_cyl(root, radius * 1.03, radius * 1.03, 0.16, Vector3(0, height * 0.65, 0), glow, 10)
	add_cyl(root, radius * 1.22, radius * 1.15, 0.34, Vector3(0, height + 0.38, 0), cap, 10)
	return root

static func build_crystal_cluster(color: Color, scale_val: float = 1.0) -> Node3D:
	var root := Node3D.new()
	var m := mat(color, color, 0.85, 0.25, 0.1)
	var base_m := mat(Color(0.32, 0.32, 0.38), Color.BLACK, 0.0, 0.85, 0.05, 0.1)
	add_cyl(root, 0.7 * scale_val, 0.9 * scale_val, 0.32 * scale_val, Vector3(0, 0.16 * scale_val, 0), base_m, 7)
	add_cyl(root, 0.05 * scale_val, 0.34 * scale_val, 1.9 * scale_val, Vector3(0, 1.0 * scale_val, 0), m, 6, Vector3(5, 0, -6))
	add_cyl(root, 0.04 * scale_val, 0.24 * scale_val, 1.3 * scale_val, Vector3(0.36 * scale_val, 0.7 * scale_val, 0.18 * scale_val), m, 6, Vector3(16, 15, -24))
	add_cyl(root, 0.04 * scale_val, 0.24 * scale_val, 1.2 * scale_val, Vector3(-0.34 * scale_val, 0.65 * scale_val, -0.15 * scale_val), m, 6, Vector3(-14, -20, 22))
	return root

static func build_bush(color: Color = Color(0.24, 0.72, 0.26), scale_val: float = 1.0) -> Node3D:
	var root := Node3D.new()
	var leaf1 := mat(color, Color.BLACK, 0.0, 0.75, 0.0, 0.1)
	var leaf2 := mat(color.lightened(0.15), Color.BLACK, 0.0, 0.75, 0.0, 0.1)
	add_sphere(root, 0.65 * scale_val, Vector3(0, 0.48 * scale_val, 0), leaf1, 8)
	add_sphere(root, 0.48 * scale_val, Vector3(-0.42 * scale_val, 0.36 * scale_val, 0.2 * scale_val), leaf2, 8)
	add_sphere(root, 0.46 * scale_val, Vector3(0.40 * scale_val, 0.38 * scale_val, -0.18 * scale_val), leaf1, 8)
	return root

static func build_crate(accent: Color = Color(0.2, 0.85, 1.0)) -> Node3D:
	var root := Node3D.new()
	var dark := mat(Color(0.26, 0.30, 0.38), Color.BLACK, 0.0, 0.6, 0.35)
	var glow := mat(accent, accent, 0.9, 0.25, 0.0)
	add_box(root, Vector3(1.2, 1.05, 1.2), Vector3(0, 0.525, 0), dark)
	add_box(root, Vector3(1.26, 0.14, 1.26), Vector3(0, 0.86, 0), glow)
	return root

static func build_hub_fountain() -> Node3D:
	var root := Node3D.new()
	root.name = "HubFountain"
	var stone_tex := AssetLibrary.get_tex("res://assets/textures/ground_stone.png")
	var stone := AssetLibrary.make_stylized_material(Color(0.86, 0.82, 0.74), stone_tex, Vector2(2.4, 1.2), 0.08)
	var rim_stone := AssetLibrary.make_stylized_material(Color(0.82, 0.76, 0.66), stone_tex, Vector2(6.0, 1.0), 0.12)
	var trim := mat(Color(0.32, 0.38, 0.48), Color.BLACK, 0.0, 0.75, 0.15, 0.08)
	var water := AssetLibrary.make_stylized_material(Color(0.14, 0.76, 0.96), null, Vector2.ONE, 0.10, Color(0.10, 0.58, 0.85), 0.22)
	var crystal_m := AssetLibrary.make_stylized_material(Color(0.34, 0.94, 1.0), null, Vector2.ONE, 0.25, Color(0.22, 0.86, 1.0), 0.70)

	# Stepped octagonal stone apron
	add_cyl(root, 4.05, 4.30, 0.24, Vector3(0, 0.12, 0), stone, 16)
	# Sculpted stone rim ring enclosing sunken turquoise pool
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = make_ring_mesh(2.95, 3.68, 24)
	rim_mi.material_override = rim_stone
	rim_mi.position = Vector3(0, 0.42, 0)
	root.add_child(rim_mi)

	# Recessed turquoise water pool inside rim
	add_cyl(root, 3.08, 3.08, 0.34, Vector3(0, 0.34, 0), water, 24)
	var ripple := AssetLibrary.make_textured_ring(2.65, Color(0.55, 0.96, 1.0), 0.70)
	ripple.position = Vector3(0, 0.53, 0)
	root.add_child(ripple)

	# Central tiered stone column & upper basin
	add_cyl(root, 0.92, 1.24, 1.25, Vector3(0, 0.86, 0), stone, 12)
	add_cyl(root, 1.48, 1.20, 0.28, Vector3(0, 1.52, 0), stone, 12)
	add_cyl(root, 1.32, 1.32, 0.10, Vector3(0, 1.64, 0), water, 12)
	add_cyl(root, 0.65, 0.75, 0.14, Vector3(0, 1.72, 0), trim, 12)

	var core := Node3D.new()
	core.name = "FloatingCrystal"
	core.position = Vector3(0, 2.75, 0)
	root.add_child(core)
	add_cyl(core, 0.02, 0.48, 0.88, Vector3(0, 0.44, 0), crystal_m, 6)
	add_cyl(core, 0.48, 0.02, 0.88, Vector3(0, -0.44, 0), crystal_m, 6)
	return root


