class_name WorldEffects
extends RefCounted

static func _glow_mat(color: Color, alpha: float = 1.0, use_billboard: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if use_billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
	return m

static func _unlit_solid(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

static func spawn_explosion(parent: Node, pos: Vector3, color: Color, scale_val: float = 1.0) -> void:
	if not is_instance_valid(parent):
		return
	var fx := Node3D.new()
	fx.position = pos
	parent.add_child(fx)

	# 1. Vibrant fiery orange-red additive halo
	var halo := Sprite3D.new()
	halo.texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	halo.pixel_size = 0.013 * scale_val
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.albedo_texture = halo.texture
	hmat.albedo_color = Color(1.0, 0.36, 0.10, 0.90).lerp(color, 0.25)
	hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hmat.billboard_keep_scale = true
	halo.material_override = hmat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(halo)

	# 2. Hot golden-white starburst core
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.40 * scale_val
	sm.height = 0.80 * scale_val
	core.mesh = sm
	var cm := _unlit_solid(Color(1.0, 0.94, 0.62), 0.96)
	core.material_override = cm
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(core)

	# 3. Tight sharp shockwave ring
	var ring := AssetLibrary.make_textured_ring(0.88 * scale_val, Color(1.0, 0.62, 0.18).lerp(color, 0.35), 0.88)
	ring.position = Vector3(0, -pos.y + 0.10, 0)
	fx.add_child(ring)
	var rm := ring.material_override as StandardMaterial3D

	# 4. Crisp faceted stylized ember sparks (orange, yellow, magenta-red shards)
	var shard_colors := [
		Color(1.0, 0.78, 0.16),
		Color(1.0, 0.36, 0.12),
		Color(0.98, 0.18, 0.42)
	]
	for idx in shard_colors.size():
		var parts := CPUParticles3D.new()
		parts.emitting = true
		parts.one_shot = true
		parts.explosiveness = 0.96
		parts.amount = int(clamp(9 * scale_val, 6, 16))
		parts.lifetime = 0.42
		var bm := BoxMesh.new()
		bm.size = Vector3(0.13 * scale_val, 0.13 * scale_val, 0.16 * scale_val)
		bm.material = _unlit_solid(shard_colors[idx], 1.0)
		parts.mesh = bm
		parts.direction = Vector3(0, 0.85, 0)
		parts.spread = 95.0
		parts.initial_velocity_min = 4.5 * scale_val
		parts.initial_velocity_max = 9.5 * scale_val
		parts.angular_velocity_min = -180.0
		parts.angular_velocity_max = 180.0
		parts.gravity = Vector3(0, -14.0, 0)
		parts.scale_amount_min = 0.6
		parts.scale_amount_max = 1.25
		fx.add_child(parts)

	# 5. Soft glow dust quad burst
	var glow_parts := CPUParticles3D.new()
	glow_parts.emitting = true
	glow_parts.one_shot = true
	glow_parts.explosiveness = 0.92
	glow_parts.amount = int(clamp(12 * scale_val, 8, 18))
	glow_parts.lifetime = 0.38
	var qm := QuadMesh.new()
	qm.size = Vector2(0.28 * scale_val, 0.28 * scale_val)
	qm.material = _glow_mat(Color(1.0, 0.40, 0.08).lerp(color, 0.25), 0.72, true)
	glow_parts.mesh = qm
	glow_parts.direction = Vector3(0, 1, 0)
	glow_parts.spread = 90.0
	glow_parts.initial_velocity_min = 4.0 * scale_val
	glow_parts.initial_velocity_max = 9.0 * scale_val
	glow_parts.gravity = Vector3(0, -10.0, 0)
	glow_parts.scale_amount_min = 0.5
	glow_parts.scale_amount_max = 1.05
	fx.add_child(glow_parts)

	# 6. Expanding 3D shockwave dome
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.60 * scale_val
	dm.height = 1.20 * scale_val
	dome.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.albedo_color = Color(1.0, 0.65, 0.20, 0.46).lerp(color, 0.30)
	dome.material_override = dmat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(dome)

	# 7. Dark metallic shrapnel chunks
	var shrap := CPUParticles3D.new()
	shrap.emitting = true
	shrap.one_shot = true
	shrap.explosiveness = 0.96
	shrap.amount = int(clamp(8 * scale_val, 5, 14))
	shrap.lifetime = 0.48
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.16 * scale_val, 0.08 * scale_val, 0.22 * scale_val)
	sbm.material = _unlit_solid(Color(0.24, 0.28, 0.36), 1.0)
	shrap.mesh = sbm
	shrap.direction = Vector3(0, 1.0, 0)
	shrap.spread = 85.0
	shrap.initial_velocity_min = 5.0 * scale_val
	shrap.initial_velocity_max = 10.5 * scale_val
	shrap.angular_velocity_min = -320.0
	shrap.angular_velocity_max = 320.0
	shrap.gravity = Vector3(0, -18.0, 0)
	fx.add_child(shrap)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", Vector3.ONE * 1.95, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cm, "albedo_color:a", 0.0, 0.24)
	tw.tween_property(halo, "scale", Vector3.ONE * 1.9, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(hmat, "albedo_color:a", 0.0, 0.28)
	tw.tween_property(ring, "scale", Vector3(2.3, 1.0, 2.3), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rm, "albedo_color:a", 0.0, 0.34)
	tw.tween_property(dome, "scale", Vector3.ONE * 2.6, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(dmat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_interval(0.35)
	tw.chain().tween_callback(fx.queue_free)

static func spawn_hit_spark(parent: Node, pos: Vector3, color: Color) -> void:
	if not is_instance_valid(parent):
		return
	var fx := Node3D.new()
	fx.position = pos
	parent.add_child(fx)

	var parts := CPUParticles3D.new()
	parts.emitting = true
	parts.one_shot = true
	parts.explosiveness = 1.0
	parts.amount = 10
	parts.lifetime = 0.24
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.32)
	qm.material = _glow_mat(color.lightened(0.35), 0.95, true)
	parts.mesh = qm
	parts.direction = Vector3(0, 0.8, 0)
	parts.spread = 115.0
	parts.initial_velocity_min = 3.5
	parts.initial_velocity_max = 8.0
	parts.gravity = Vector3(0, -9.0, 0)
	fx.add_child(parts)

	var tw := fx.create_tween()
	tw.tween_interval(0.28)
	tw.tween_callback(fx.queue_free)

static func spawn_crit_burst(parent: Node, pos: Vector3) -> void:
	if not is_instance_valid(parent):
		return
	var fx := Node3D.new()
	fx.position = pos
	parent.add_child(fx)

	var star_col := Color(1.0, 0.88, 0.22)
	var smat := _unlit_solid(Color(1.0, 0.96, 0.65), 0.95)
	for ang in [45.0, -45.0]:
		var arm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.55, 0.14, 0.14)
		arm.mesh = bm
		arm.material_override = smat
		arm.rotation_degrees.z = ang
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(arm)

	var ring := AssetLibrary.make_textured_ring(0.75, star_col, 0.92)
	ring.rotation_degrees.x = 20.0
	fx.add_child(ring)
	var rmat := ring.material_override as StandardMaterial3D

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector3.ONE * 1.85, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(smat, "albedo_color:a", 0.0, 0.22)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(fx.queue_free)

static func spawn_muzzle_flash(parent: Node, pos: Vector3, color: Color) -> void:
	if not is_instance_valid(parent):
		return
	var flash := Sprite3D.new()
	flash.texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	flash.pixel_size = 0.013
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = flash.texture
	m.albedo_color = Color(1.0, 0.85, 0.38).lerp(color, 0.35)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	flash.material_override = m
	flash.position = pos
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flash)

	var tw := flash.create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * 1.65, 0.09)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.10)
	tw.chain().tween_callback(flash.queue_free)

static func spawn_nova_ring(parent: Node, pos: Vector3, radius: float, color: Color) -> void:
	if not is_instance_valid(parent):
		return
	var ring := AssetLibrary.make_textured_ring(1.0, color.lightened(0.2), 0.95)
	ring.position = pos + Vector3(0, 0.14, 0)
	parent.add_child(ring)
	var m := ring.material_override as StandardMaterial3D

	var inner_ring := AssetLibrary.make_textured_ring(0.7, Color.WHITE, 0.85)
	inner_ring.position = pos + Vector3(0, 0.16, 0)
	parent.add_child(inner_ring)
	var im := inner_ring.material_override as StandardMaterial3D

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.40)
	tw.tween_property(inner_ring, "scale", Vector3(radius * 0.85, 1.0, radius * 0.85), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(im, "albedo_color:a", 0.0, 0.34)
	tw.chain().tween_callback(func():
		ring.queue_free()
		inner_ring.queue_free()
	)

static func spawn_laser_beam(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color, duration: float = 0.14) -> void:
	if not is_instance_valid(parent):
		return
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 0.1:
		return
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.09
	cm.height = dist
	cm.radial_segments = 8
	beam.mesh = cm
	var m := _unlit_solid(color, 0.92)
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(beam)

	var mid := (from_pos + to_pos) * 0.5
	beam.global_position = mid
	var up_dir := diff.normalized()
	if abs(up_dir.y) < 0.99:
		beam.look_at(to_pos, Vector3.UP)
		beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)

	var tw := beam.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, duration)
	tw.tween_callback(beam.queue_free)

static func spawn_damage_number(parent: Node, pos: Vector3, amount: int, is_crit: bool = false, is_heal: bool = false) -> void:
	if not is_instance_valid(parent):
		return
	var lbl := Label3D.new()
	if is_heal:
		lbl.text = "+%d" % amount
	elif is_crit:
		lbl.text = "%d!" % amount
	else:
		lbl.text = str(amount)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 62 if is_crit else 44
	lbl.outline_size = 12
	lbl.outline_modulate = Color(0.05, 0.06, 0.10, 0.95)
	if is_heal:
		lbl.modulate = Color(0.32, 1.0, 0.52)
	elif is_crit:
		lbl.modulate = Color(1.0, 0.88, 0.16)
		lbl.scale = Vector3.ONE * 1.38
	else:
		lbl.modulate = Color(1.0, 1.0, 1.0)
	lbl.position = pos + Vector3(randf_range(-0.4, 0.4), 2.15, randf_range(-0.3, 0.3))
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.45, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_crit:
		tw.tween_property(lbl, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)

static func spawn_dash_wing_trail(parent: Node, pos: Vector3, facing_dir: Vector3, color: Color) -> void:
	if not is_instance_valid(parent):
		return
	var fwd := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if fwd.length_squared() < 0.01:
		fwd = Vector3.FORWARD
	else:
		fwd = fwd.normalized()
	var right_v := Vector3(-fwd.z, 0.0, fwd.x).normalized()
	var wing_col := Color(0.24, 0.92, 1.0).lerp(color, 0.35)

	for side in [-0.68, 0.68]:
		var trail := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.16, 0.12, 0.95)
		trail.mesh = bm
		var tmat := _unlit_solid(wing_col, 0.82)
		trail.material_override = tmat
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(trail)
		trail.global_position = pos + Vector3(0, 1.55, 0) + right_v * side - fwd * 0.45
		trail.look_at(trail.global_position + fwd, Vector3.UP)

		var puff := Sprite3D.new()
		puff.texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
		puff.pixel_size = 0.009
		var pmat := _glow_mat(Color(1.0, 0.72, 0.22), 0.72, true)
		puff.material_override = pmat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(puff)
		puff.global_position = pos + Vector3(0, 1.55, 0) + right_v * side - fwd * 0.25

		var tw := trail.create_tween()
		tw.set_parallel(true)
		tw.tween_property(trail, "scale", Vector3(0.2, 0.2, 1.35), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(tmat, "albedo_color:a", 0.0, 0.26)
		tw.tween_property(puff, "scale", Vector3.ONE * 0.25, 0.26)
		tw.tween_property(pmat, "albedo_color:a", 0.0, 0.26)
		tw.chain().tween_callback(func():
			if is_instance_valid(trail):
				trail.queue_free()
			if is_instance_valid(puff):
				puff.queue_free()
		)
