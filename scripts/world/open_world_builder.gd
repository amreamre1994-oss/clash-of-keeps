class_name OpenWorldBuilder
extends RefCounted

const EnergyBarrelScript = preload("res://scripts/entities/destructible_barrel.gd")
const TreasureChestScript = preload("res://scripts/entities/treasure_chest.gd")
const BiomeHazardScript = preload("res://scripts/world/biome_hazard.gd")
const VaultPortalScript = preload("res://scripts/world/vault_portal.gd")

static func build_world(parent: Node3D) -> Dictionary:
	var env_root := Node3D.new()
	env_root.name = "EnvironmentGeometry"
	parent.add_child(env_root)

	# 1. Stylized Ground Planes (single-pass shader with balanced daylight tints)
	_add_textured_floor(env_root, Vector3(0, -0.10, 0), Vector2(220, 220), "res://assets/textures/ground_grass.png", 18.0, Color(1.0, 1.0, 0.96))
	_add_textured_floor(env_root, Vector3(60, -0.04, 0), Vector2(68, 92), "res://assets/textures/ground_grass.png", 16.0, Color(1.0, 1.0, 0.96))
	_add_textured_floor(env_root, Vector3(0, -0.03, -61), Vector2(88, 68), "res://assets/textures/ground_sand.png", 15.0, Color(0.92, 0.84, 0.72))
	_add_textured_floor(env_root, Vector3(-60, -0.03, 0), Vector2(68, 92), "res://assets/textures/ground_reactor.png", 12.0, Color(0.86, 0.88, 0.96))

	# 2. Hub City Sculpted Cobblestone Plaza (0, 0)
	var hub_plaza := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 26.5
	cyl.bottom_radius = 27.0
	cyl.height = 0.16
	cyl.radial_segments = 24
	hub_plaza.mesh = cyl
	hub_plaza.material_override = _textured_mat("res://assets/textures/ground_stone.png", 7.2, Color(0.86, 0.82, 0.74))
	hub_plaza.position = Vector3(0, -0.02, 0)
	hub_plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	env_root.add_child(hub_plaza)

	# Hub glowing textured safe-zone rings
	var outer_ring := AssetLibrary.make_textured_ring(25.2, Color(0.22, 0.88, 1.0), 0.72)
	outer_ring.position = Vector3(0, 0.08, 0)
	env_root.add_child(outer_ring)
	var center_ring := AssetLibrary.make_textured_ring(10.8, Color(0.24, 0.95, 0.65), 0.78)
	center_ring.position = Vector3(0, 0.08, 0)
	env_root.add_child(center_ring)

	# Organic stone stepping slabs leading East, North, West out of Hub gates
	for step_d in [26.5, 30.0, 33.5, 37.0, 40.5]:
		for side in [-1.4, 1.4]:
			var s_e := AssetLibrary.spawn_prop("res://assets/models/arena/floor_tile_large.glb", -1.0, 0.65, 0.0, Color(1.0, 0.90, 0.74), 0.45)
			s_e.position = Vector3(step_d, 0.01, side)
			env_root.add_child(s_e)
			var s_n := AssetLibrary.spawn_prop("res://assets/models/arena/floor_tile_large.glb", -1.0, 0.65, 90.0, Color(1.0, 0.90, 0.74), 0.45)
			s_n.position = Vector3(side, 0.01, -step_d)
			env_root.add_child(s_n)
			var s_w := AssetLibrary.spawn_prop("res://assets/models/arena/floor_tile_large.glb", -1.0, 0.65, 0.0, Color(0.55, 0.58, 0.66), 0.48)
			s_w.position = Vector3(-step_d, 0.01, side)
			env_root.add_child(s_w)

	# Hub Central Sculpted Energy Fountain
	var fountain := MechaMeshFactory.build_hub_fountain()
	env_root.add_child(fountain)
	_add_ground_glow(env_root, Vector3(0, 0, 0), Color(0.24, 0.92, 1.0), 11.0)
	_add_cyl_collider(env_root, Vector3(0, 1.0, 0), 3.95, 2.4)

	# Hub Perimeter Curved KayKit Sandstone Walls & Decorated Pillars
	var wall_angles := [22, 38, 54, 70, 110, 126, 142, 158, 202, 218, 234, 250, 290, 306, 322, 338]
	for idx in wall_angles.size():
		var deg: float = float(wall_angles[idx])
		var rad := deg_to_rad(deg)
		var p := Vector3(cos(rad) * 26.2, 0.0, sin(rad) * 26.2)
		var rot_y := rad_to_deg(-rad + PI * 0.5)
		var wall := AssetLibrary.spawn_prop_exact("res://assets/models/arena/wall_half.glb", Vector3(2.15, 0.54, 1.15), rot_y, Color(1.0, 0.88, 0.72), 0.52)
		wall.position = p
		env_root.add_child(wall)
		_add_cyl_collider(env_root, p + Vector3(0, 1.1, 0), 1.85, 2.4)
		if idx % 2 == 0:
			var pil := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 3.8, 1.0, rot_y, Color(1.0, 0.88, 0.72), 0.50)
			pil.position = Vector3(cos(rad) * 24.4, 0.0, sin(rad) * 24.4)
			env_root.add_child(pil)
			_add_cyl_collider(env_root, pil.position + Vector3(0, 1.8, 0), 0.9, 3.6)

	# Hub Arched Stone Gateways + Arabic Floating Signs + Sci-Fi Street Lamps
	_add_gate_arch(env_root, Vector3(26.2, 0, 0), 0.0, Color(0.32, 0.94, 0.42), "المرج الشمسي (لفل 1-2)")
	_add_gate_arch(env_root, Vector3(0, 0, -26.2), PI * 0.5, Color(1.0, 0.68, 0.20), "وادي الكريستال (لفل 3-4)")
	_add_gate_arch(env_root, Vector3(-26.2, 0, 0), 0.0, Color(1.0, 0.30, 0.26), "المفاعل القرمزي (لفل 5-6)")
	_add_gate_arch(env_root, Vector3(0, 0, 26.2), PI * 0.5, Color(0.75, 0.32, 1.0), "حلبة الموجات اللانهائية")

	# Hub lush corner gardens, street lights & glowing crystals
	for gp in [
		Vector3(15.5, 0, 14.5), Vector3(-15.5, 0, 14.5), Vector3(15.0, 0, -14.0), Vector3(-15.0, 0, -14.0),
		Vector3(19.5, 0, 8.5), Vector3(19.5, 0, -8.5), Vector3(-19.5, 0, 8.5), Vector3(-19.5, 0, -8.5),
		Vector3(8.5, 0, 18.5), Vector3(-8.5, 0, 18.5)
	]:
		_spawn_foliage_cluster(env_root, gp, true)

	for lp in [Vector3(7.5, 0, 13.5), Vector3(-7.5, 0, 13.5), Vector3(15.5, 0, -5.5), Vector3(-15.5, 0, -5.5)]:
		var lamp := AssetLibrary.spawn_prop("res://assets/models/scifi/light_street.glb", 4.2, 1.0, 0.0)
		lamp.position = lp
		env_root.add_child(lamp)
		_add_ground_glow(env_root, lp, Color(0.45, 0.92, 1.0), 8.5)

	_spawn_glowing_crystal(env_root, Vector3(16.5, 0, -13.5), Color(0.24, 0.90, 1.0), 1.2)
	_spawn_glowing_crystal(env_root, Vector3(-16.5, 0, -13.5), Color(0.92, 0.32, 0.98), 1.2)

	var hub_vault_portal := VaultPortalScript.new()
	hub_vault_portal.setup(Vector3(11.2, 0.0, -9.6), Vector3(53.5, 0.0, -53.5), false, -38.0)
	env_root.add_child(hub_vault_portal)

	# 3. Solar Meadow (East x +28..+92) — Circular Sculpted Stone Boss Arena (+76, 0)
	var boss1_plaza := MeshInstance3D.new()
	var b1cyl := CylinderMesh.new()
	b1cyl.top_radius = 13.6
	b1cyl.bottom_radius = 14.0
	b1cyl.height = 0.14
	b1cyl.radial_segments = 24
	boss1_plaza.mesh = b1cyl
	boss1_plaza.material_override = _textured_mat("res://assets/textures/ground_stone.png", 4.2, Color(0.86, 0.82, 0.74))
	boss1_plaza.position = Vector3(76, 0.0, 0)
	boss1_plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	env_root.add_child(boss1_plaza)

	var boss1_ring := AssetLibrary.make_textured_ring(12.8, Color(1.0, 0.78, 0.18), 0.85)
	boss1_ring.position = Vector3(76, 0.09, 0)
	env_root.add_child(boss1_ring)

	# Boss 1 Arena Ring of Carved Sandstone Pillars, Curved Low Walls & Border Foliage
	for i in 12:
		var ang := float(i) / 12.0 * TAU + 0.25
		var ap := Vector3(76.0 + cos(ang) * 13.4, 0.0, sin(ang) * 13.4)
		var rot_y := rad_to_deg(-ang + PI * 0.5)
		if abs(sin(ang)) < 0.26 and cos(ang) < 0.0:
			continue # Leave wide West entrance open
		if i % 2 == 0:
			var apil := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 3.9, 1.0, rot_y, Color(1.0, 0.88, 0.72), 0.50)
			apil.position = ap
			env_root.add_child(apil)
			_add_cyl_collider(env_root, ap + Vector3(0, 1.8, 0), 0.9, 3.6)
			if i % 4 == 0:
				_spawn_glowing_crystal(env_root, ap + Vector3(-cos(ang) * 1.4, 0, -sin(ang) * 1.4), Color(1.0, 0.78, 0.22), 1.05)
		else:
			var awall := AssetLibrary.spawn_prop_exact("res://assets/models/arena/wall_half.glb", Vector3(2.15, 0.54, 1.15), rot_y, Color(1.0, 0.88, 0.72), 0.52)
			awall.position = ap
			env_root.add_child(awall)
			_add_cyl_collider(env_root, ap + Vector3(0, 1.0, 0), 1.65, 2.2)
			_spawn_foliage_cluster(env_root, ap + Vector3(cos(ang) * 1.6, 0, sin(ang) * 1.6), true)

	# Solar Meadow Tactical Cover Pillars + Mossy Rocks (keeping center combat lane x=44..58, |z|<5.5 clear!)
	for p in [
		Vector3(41, 0, 11), Vector3(41, 0, -11),
		Vector3(53, 0, 16), Vector3(53, 0, -16),
		Vector3(59, 0, 8.5), Vector3(59, 0, -8.5),
		Vector3(86, 0, 22), Vector3(86, 0, -22)
	]:
		var col_prop := AssetLibrary.spawn_prop("res://assets/models/arena/column.glb", 3.6, 1.0, randf() * 360.0, Color(1.0, 0.88, 0.72), 0.50)
		col_prop.position = p
		env_root.add_child(col_prop)
		_add_cyl_collider(env_root, p + Vector3(0, 1.7, 0), 0.95, 3.4)
		_spawn_foliage_cluster(env_root, p + Vector3(1.4, 0, 1.1), false)

	for rp in [
		Vector3(42, 0, -8.5), Vector3(47, 0, 9.5), Vector3(64, 0, 22), Vector3(64, 0, -22),
		Vector3(36, 0, 18), Vector3(36, 0, -18), Vector3(82, 0, -15), Vector3(82, 0, 15)
	]:
		var rock_path := "res://assets/models/nature/rock_moss_1.glb" if int(abs(rp.x + rp.z)) % 2 == 0 else "res://assets/models/nature/rock_moss_2.glb"
		var rk := AssetLibrary.spawn_prop(rock_path, 1.75, 1.0, randf() * 360.0)
		rk.position = rp
		env_root.add_child(rk)
		AssetLibrary.add_contact_shadow(rk, 1.4)
		_add_cyl_collider(env_root, rp + Vector3(0, 0.9, 0), 1.15, 1.8)

	# Dense Solar Meadow 3D Grass Tufts, Bushes, Flowers & Glowing Crystals (open sightlines at combat lane)
	for fx in range(34, 90, 9):
		for fz in range(-36, 38, 9):
			var pos := Vector3(float(fx) + sin(float(fx * 3 + fz)) * 2.2, 0.0, float(fz) + cos(float(fz * 5 + fx)) * 2.2)
			if pos.distance_to(Vector3(76, 0, 0)) < 11.5:
				continue
			if abs(pos.z) < 3.6 and pos.x < 46.0:
				continue
			if abs(pos.z) < 5.5 and pos.x >= 44.0 and pos.x <= 58.0:
				continue
			_spawn_foliage_cluster(env_root, pos, (fx + fz) % 2 == 0)

	# Stylized framing trees along outer Solar Meadow edges
	for tp in [
		Vector3(38, 0, 36), Vector3(54, 0, 38), Vector3(72, 0, 37), Vector3(88, 0, 34),
		Vector3(38, 0, -36), Vector3(54, 0, -38), Vector3(72, 0, -37), Vector3(88, 0, -34),
		Vector3(90, 0, -12), Vector3(90, 0, 12)
	]:
		var tree_path := "res://assets/models/nature/tree_1.glb" if int(abs(tp.x)) % 2 == 0 else "res://assets/models/nature/tree_2.glb"
		var tr := AssetLibrary.spawn_prop(tree_path, 5.8, 1.0, randf() * 360.0)
		tr.position = tp
		env_root.add_child(tr)
		AssetLibrary.add_contact_shadow(tr, 2.2)
		_add_cyl_collider(env_root, tp + Vector3(0, 1.5, 0), 1.0, 3.0)

	_spawn_glowing_crystal(env_root, Vector3(49.5, 0, 7.2), Color(0.22, 0.90, 1.0), 1.3)
	_spawn_glowing_crystal(env_root, Vector3(50.5, 0, -7.8), Color(0.92, 0.30, 1.0), 1.3)
	_spawn_glowing_crystal(env_root, Vector3(66.5, 0, 10.5), Color(0.22, 0.90, 1.0), 1.45)

	# 4. Crystal Canyon (North z -94..-28)
	_add_textured_floor(env_root, Vector3(0, 0.04, -78), Vector2(26, 26), "res://assets/textures/ground_stone.png", 4.5, Color(0.98, 0.88, 0.76))
	var boss2_ring := AssetLibrary.make_textured_ring(13.2, Color(0.88, 0.28, 1.0), 0.85)
	boss2_ring.position = Vector3(0, 0.08, -78)
	env_root.add_child(boss2_ring)

	for idx in 8:
		var ang := float(idx) / 8.0 * TAU
		var cp := Vector3(cos(ang) * 18.0, 0.0, -56.0 + sin(ang) * 16.0)
		var ccol := Color(0.24, 0.88, 1.0) if idx % 2 == 0 else Color(0.84, 0.34, 1.0)
		_spawn_glowing_crystal(env_root, cp, ccol, 1.7)
		_add_cyl_collider(env_root, cp + Vector3(0, 1.2, 0), 1.15, 2.5)

	for cp in [Vector3(-12, 0, -42), Vector3(12, 0, -42), Vector3(-16, 0, -72), Vector3(16, 0, -72)]:
		var pil := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 4.0, 1.0, randf() * 360.0, Color(1.0, 0.86, 0.70), 0.45)
		pil.position = cp
		env_root.add_child(pil)
		_add_cyl_collider(env_root, cp + Vector3(0, 1.8, 0), 1.0, 3.6)

	for rp in [Vector3(-22, 0, -48), Vector3(22, 0, -48), Vector3(-24, 0, -84), Vector3(24, 0, -84)]:
		var rk := AssetLibrary.spawn_prop("res://assets/models/nature/rock_1.glb", 2.2, 1.0, randf() * 360.0, Color(0.92, 0.68, 0.48), 0.35)
		rk.position = rp
		env_root.add_child(rk)
		_add_cyl_collider(env_root, rp + Vector3(0, 1.0, 0), 1.3, 2.0)

	# 5. Crimson Reactor (West x -92..-28)
	var boss3_ring := AssetLibrary.make_textured_ring(13.8, Color(1.0, 0.24, 0.20), 0.88)
	boss3_ring.position = Vector3(-76, 0.08, 0)
	env_root.add_child(boss3_ring)
	_add_ground_glow(env_root, Vector3(-76, 0, 0), Color(1.0, 0.28, 0.18), 18.0)

	for rp in [
		Vector3(-44, 0, 12), Vector3(-44, 0, -12),
		Vector3(-60, 0, 22), Vector3(-60, 0, -22),
		Vector3(-64, 0, 11), Vector3(-64, 0, -11),
		Vector3(-86, 0, 20), Vector3(-86, 0, -20)
	]:
		var pil := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 4.2, 1.0, randf() * 360.0, Color(0.32, 0.32, 0.42), 0.65)
		pil.position = rp
		env_root.add_child(pil)
		_add_cyl_collider(env_root, rp + Vector3(0, 2.0, 0), 1.0, 4.0)

	for tp in [Vector3(-48, 0, 20), Vector3(-48, 0, -20), Vector3(-70, 0, 15), Vector3(-70, 0, -15)]:
		var ant := AssetLibrary.spawn_prop("res://assets/models/scifi/antenna.glb", 4.5, 1.0, 0.0)
		ant.position = tp
		env_root.add_child(ant)

	# 5B. South Endless Wave Arena (z +28..+84)
	for sz in [29.8, 34.4, 39.0]:
		_add_textured_floor(env_root, Vector3(0, 0.03, sz), Vector2(5.4, 3.2), "res://assets/textures/ground_stone.png", 3.2, Color(0.84, 0.72, 1.0))

	var wave_center := Vector3(0.0, 0.0, 58.0)
	var wave_plaza := MeshInstance3D.new()
	var w_cyl := CylinderMesh.new()
	w_cyl.top_radius = 19.6
	w_cyl.bottom_radius = 20.2
	w_cyl.height = 0.14
	w_cyl.radial_segments = 28
	wave_plaza.mesh = w_cyl
	wave_plaza.material_override = _textured_mat("res://assets/textures/ground_stone.png", 5.5, Color(0.76, 0.74, 0.88))
	wave_plaza.position = wave_center
	wave_plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	env_root.add_child(wave_plaza)

	var wave_ring_outer := AssetLibrary.make_textured_ring(16.0, Color(0.75, 0.32, 1.0), 0.88)
	wave_ring_outer.position = wave_center + Vector3(0, 0.08, 0)
	env_root.add_child(wave_ring_outer)
	var wave_ring_inner := AssetLibrary.make_textured_ring(10.2, Color(1.0, 0.82, 0.22), 0.72)
	wave_ring_inner.position = wave_center + Vector3(0, 0.09, 0)
	env_root.add_child(wave_ring_inner)
	_add_ground_glow(env_root, wave_center, Color(0.75, 0.32, 1.0), 22.0)

	var wave_lbl := Label3D.new()
	wave_lbl.text = "حلبة الموجات اللانهائية"
	wave_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	wave_lbl.font_size = 56
	wave_lbl.pixel_size = 0.0075
	wave_lbl.outline_size = 12
	wave_lbl.modulate = Color(0.86, 0.56, 1.0)
	wave_lbl.position = wave_center + Vector3(0, 4.4, -17.5)
	env_root.add_child(wave_lbl)

	for i in 12:
		var ang := float(i) / 12.0 * TAU
		var ap := wave_center + Vector3(cos(ang) * 20.2, 0.0, sin(ang) * 20.2)
		if ap.z < 46.5 and absf(ap.x) < 9.5:
			continue
		var pil := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 4.1, 1.0, rad_to_deg(-ang + PI * 0.5), Color(0.72, 0.68, 0.96), 0.55)
		pil.position = ap
		env_root.add_child(pil)
		_add_cyl_collider(env_root, ap + Vector3(0, 1.8, 0), 0.95, 3.6)
		if i % 3 == 0:
			_spawn_glowing_crystal(env_root, ap + Vector3(-cos(ang) * 1.4, 0, -sin(ang) * 1.4), Color(0.78, 0.36, 1.0), 1.05)

	# 5C. Ancient Vault Secret Boss Chamber (NE Quadrant Center: 64, 0, -64)
	var vault_center := Vector3(64.0, 0.0, -64.0)
	var vault_plaza := MeshInstance3D.new()
	var v_cyl := CylinderMesh.new()
	v_cyl.top_radius = 19.8
	v_cyl.bottom_radius = 20.4
	v_cyl.height = 0.16
	v_cyl.radial_segments = 28
	vault_plaza.mesh = v_cyl
	vault_plaza.material_override = _textured_mat("res://assets/textures/ground_stone.png", 5.5, Color(0.42, 0.36, 0.52))
	vault_plaza.position = vault_center
	vault_plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	env_root.add_child(vault_plaza)

	var vault_ring_outer := AssetLibrary.make_textured_ring(16.2, Color(1.0, 0.84, 0.22), 0.90)
	vault_ring_outer.position = vault_center + Vector3(0.0, 0.09, 0.0)
	env_root.add_child(vault_ring_outer)
	var vault_ring_inner := AssetLibrary.make_textured_ring(10.5, Color(0.32, 0.92, 1.0), 0.78)
	vault_ring_inner.position = vault_center + Vector3(0.0, 0.10, 0.0)
	env_root.add_child(vault_ring_inner)
	_add_ground_glow(env_root, vault_center, Color(1.0, 0.78, 0.20), 22.0)

	var vault_lbl := Label3D.new()
	vault_lbl.text = "الخزنة القديمة — معقل أركون-أوميغا"
	vault_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vault_lbl.font_size = 56
	vault_lbl.pixel_size = 0.0075
	vault_lbl.outline_size = 12
	vault_lbl.modulate = Color(1.0, 0.86, 0.26)
	vault_lbl.position = vault_center + Vector3(0.0, 4.8, -17.5)
	env_root.add_child(vault_lbl)

	for i in 16:
		var vang := float(i) / 16.0 * TAU
		var vp := vault_center + Vector3(cos(vang) * 20.2, 0.0, sin(vang) * 20.2)
		var vrot := rad_to_deg(-vang + PI * 0.5)
		if i % 2 == 0:
			var vpil := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 4.6, 1.0, vrot, Color(1.0, 0.84, 0.34), 0.52)
			vpil.position = vp
			env_root.add_child(vpil)
			_add_cyl_collider(env_root, vp + Vector3(0.0, 2.0, 0.0), 1.05, 4.0)
		else:
			var vwall := AssetLibrary.spawn_prop_exact("res://assets/models/arena/wall_half.glb", Vector3(2.3, 0.65, 1.25), vrot, Color(0.68, 0.58, 0.42), 0.55)
			vwall.position = vp
			env_root.add_child(vwall)
			_add_cyl_collider(env_root, vp + Vector3(0.0, 1.2, 0.0), 1.75, 2.8)

	for off in [Vector3(-12.0, 0.0, -12.0), Vector3(12.0, 0.0, -12.0), Vector3(12.0, 0.0, 12.0), Vector3(-15.5, 0.0, 4.0)]:
		_spawn_glowing_crystal(env_root, vault_center + off, Color(1.0, 0.82, 0.22), 1.55)

	var vault_return_portal := VaultPortalScript.new()
	vault_return_portal.setup(Vector3(51.5, 0.0, -51.5), Vector3(0.0, 0.0, 10.0), true, 135.0)
	env_root.add_child(vault_return_portal)

	# 6C. Interactive Biome Hazards & Pylons
	var hazard_specs := [
		{"type": "solar_heal_pad", "pos": Vector3(46.0, 0.0, -14.0), "phase": 0.0},
		{"type": "solar_heal_pad", "pos": Vector3(64.0, 0.0, 14.0), "phase": 0.0},
		{"type": "solar_heal_pad", "pos": Vector3(64.0, 0.0, -14.0), "phase": 0.0},
		{"type": "solar_heal_pad", "pos": Vector3(56.0, 0.0, -72.0), "phase": 0.0},
		{"type": "crystal_nova_spire", "pos": Vector3(-18.0, 0.0, -48.0), "phase": 0.0},
		{"type": "crystal_nova_spire", "pos": Vector3(18.0, 0.0, -48.0), "phase": 3.0},
		{"type": "crystal_nova_spire", "pos": Vector3(-18.0, 0.0, -70.0), "phase": 6.0},
		{"type": "crystal_nova_spire", "pos": Vector3(18.0, 0.0, -70.0), "phase": 1.5},
		{"type": "crystal_nova_spire", "pos": Vector3(72.0, 0.0, -56.0), "phase": 4.5},
		{"type": "reactor_lava_vent", "pos": Vector3(-42.0, 0.0, 0.0), "phase": 0.0},
		{"type": "reactor_lava_vent", "pos": Vector3(-54.0, 0.0, -14.0), "phase": 2.2},
		{"type": "reactor_lava_vent", "pos": Vector3(-54.0, 0.0, 14.0), "phase": 4.4},
		{"type": "reactor_lava_vent", "pos": Vector3(-66.0, 0.0, -16.0), "phase": 1.2},
		{"type": "reactor_lava_vent", "pos": Vector3(-66.0, 0.0, 16.0), "phase": 3.6}
	]
	for hs in hazard_specs:
		var hz := BiomeHazardScript.new()
		hz.setup(str(hs["type"]), hs["pos"], float(hs["phase"]))
		env_root.add_child(hz)

	# 6. Outer Perimeter Barriers & Ground Physics Floor
	var bounds := [
		{"pos": Vector3(0, 2, -96), "size": Vector3(196, 5, 3)},
		{"pos": Vector3(0, 2, 88), "size": Vector3(196, 5, 3)},
		{"pos": Vector3(95, 2, -4), "size": Vector3(3, 5, 188)},
		{"pos": Vector3(-95, 2, -4), "size": Vector3(3, 5, 188)}
	]
	for b in bounds:
		_add_box_collider(env_root, b["pos"], b["size"])
	_add_box_collider(env_root, Vector3(0, -1.0, -4), Vector3(220, 2.0, 220))

	# 6B. Destructible Energy Barrels (15) & Treasure Chests (6)
	var barrel_coords: Array[Vector3] = [
		Vector3(38.0, 0.0, 8.0), Vector3(50.5, 0.0, -4.8), Vector3(61.0, 0.0, 9.0), Vector3(68.0, 0.0, -8.0),
		Vector3(-10.0, 0.0, -46.0), Vector3(10.0, 0.0, -52.0), Vector3(-13.0, 0.0, -68.0), Vector3(14.0, 0.0, -76.0),
		Vector3(-42.0, 0.0, -9.0), Vector3(-54.0, 0.0, 12.0), Vector3(-66.0, 0.0, -13.0), Vector3(-80.0, 0.0, 10.0),
		Vector3(-10.5, 0.0, 53.0), Vector3(10.5, 0.0, 53.0), Vector3(0.0, 0.0, 71.0)
	]
	for bp in barrel_coords:
		var barrel := EnergyBarrelScript.new()
		barrel.position = bp
		env_root.add_child(barrel)

	var chest_specs := [
		{"pos": Vector3(58.0, 0.0, -19.0), "scrap": 80, "mat": "energy_cell"},
		{"pos": Vector3(84.0, 0.0, 14.0), "scrap": 110, "mat": "energy_cell"},
		{"pos": Vector3(-20.0, 0.0, -58.0), "scrap": 125, "mat": "energy_cell"},
		{"pos": Vector3(19.0, 0.0, -82.0), "scrap": 150, "mat": "plasma_core"},
		{"pos": Vector3(-52.0, 0.0, -21.0), "scrap": 175, "mat": "plasma_core"},
		{"pos": Vector3(-86.0, 0.0, 14.0), "scrap": 220, "mat": "overlord_heart"}
	]
	for cs in chest_specs:
		var chest := TreasureChestScript.new()
		chest.setup(cs["pos"], int(cs["scrap"]), str(cs["mat"]))
		env_root.add_child(chest)

	return {
		"fountain": fountain,
		"npc_positions": {
			"quest_commander": Vector3(0.0, 0.0, -7.4),
			"weapon_forge": Vector3(9.4, 0.0, 2.8),
			"med_bay": Vector3(-9.4, 0.0, 2.8)
		}
	}

static func _textured_mat(tex_path: String, uv_scale: float, tint: Color = Color.WHITE) -> Material:
	return AssetLibrary.make_stylized_material(tint, AssetLibrary.get_tex(tex_path), Vector2(uv_scale, uv_scale), 0.0)

static func _add_textured_floor(parent: Node3D, pos: Vector3, size: Vector2, tex_path: String, tile_world_size: float, tint: Color = Color.WHITE) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var uvx := maxf(1.0, size.x / tile_world_size)
	var uvy := maxf(1.0, size.y / tile_world_size)
	mi.material_override = AssetLibrary.make_stylized_material(tint, AssetLibrary.get_tex(tex_path), Vector2(uvx, uvy), 0.0)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _spawn_foliage_cluster(parent: Node3D, pos: Vector3, include_bush: bool) -> void:
	var g1 := AssetLibrary.spawn_prop("res://assets/models/nature/grass_1.glb", 0.72, 1.0, randf() * 360.0)
	g1.position = pos
	parent.add_child(g1)

	var g2 := AssetLibrary.spawn_prop("res://assets/models/nature/grass_2.glb", 0.64, 1.0, randf() * 360.0)
	g2.position = pos + Vector3(0.75, 0, -0.55)
	parent.add_child(g2)

	if include_bush:
		var b_path := "res://assets/models/nature/bush_berries.glb" if randf() > 0.45 else "res://assets/models/nature/bush_1.glb"
		var b := AssetLibrary.spawn_prop(b_path, 1.25, 1.0, randf() * 360.0)
		b.position = pos + Vector3(-0.65, 0, 0.6)
		parent.add_child(b)
		AssetLibrary.add_contact_shadow(b, 0.95)
	else:
		var fl := AssetLibrary.spawn_prop("res://assets/models/nature/flowers.glb", 0.60, 1.0, randf() * 360.0)
		fl.position = pos + Vector3(-0.45, 0, 0.45)
		parent.add_child(fl)

static func _spawn_glowing_crystal(parent: Node3D, pos: Vector3, color: Color, scale_val: float) -> void:
	var clus := MechaMeshFactory.build_crystal_cluster(color, scale_val)
	clus.position = pos
	parent.add_child(clus)
	AssetLibrary.add_contact_shadow(clus, 1.05 * scale_val)
	_add_ground_glow(parent, pos, color, 7.5)

static func _add_ground_glow(parent: Node3D, pos: Vector3, color: Color, rng: float) -> void:
	var glow := AssetLibrary.make_ground_glow(rng * 0.36, color, 0.45)
	glow.position = Vector3(pos.x, 0.05, pos.z)
	parent.add_child(glow)

static func _add_gate_arch(parent: Node3D, pos: Vector3, rot_y: float, glow_col: Color, sign_text: String = "") -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot_y
	parent.add_child(g)

	var p1 := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 4.6, 1.0, 0.0, Color(1.0, 0.88, 0.72), 0.50)
	p1.position = Vector3(0, 0, -4.8)
	g.add_child(p1)
	var p2 := AssetLibrary.spawn_prop("res://assets/models/arena/pillar_decorated.glb", 4.6, 1.0, 0.0, Color(1.0, 0.88, 0.72), 0.50)
	p2.position = Vector3(0, 0, 4.8)
	g.add_child(p2)

	var glow := MechaMeshFactory.mat(glow_col, glow_col, 1.05, 0.25, 0.0)
	MechaMeshFactory.add_box(g, Vector3(0.65, 0.42, 10.6), Vector3(0, 4.45, 0), glow)
	_add_ground_glow(g, Vector3.ZERO, glow_col, 8.5)

	if not sign_text.is_empty():
		var lbl := Label3D.new()
		lbl.text = sign_text
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 52
		lbl.pixel_size = 0.0075
		lbl.outline_size = 12
		lbl.modulate = glow_col.lightened(0.35)
		lbl.position = Vector3(0, 5.55, 0)
		g.add_child(lbl)

	_add_cyl_collider(g, Vector3(0, 2.2, -4.8), 1.05, 4.4)
	_add_cyl_collider(g, Vector3(0, 2.2, 4.8), 1.05, 4.4)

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
