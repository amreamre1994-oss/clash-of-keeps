class_name WorldEffects
extends RefCounted

static func _unlit_mat(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func spawn_explosion(parent: Node, pos: Vector3, color: Color, scale_val: float = 1.0) -> void:
	if not is_instance_valid(parent):
		return
	var fx := Node3D.new()
	fx.position = pos
	parent.add_child(fx)

	# Glowing fiery core flash
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.65 * scale_val
	sm.height = 1.3 * scale_val
	core.mesh = sm
	var cm := _unlit_mat(Color(1.0, 0.85, 0.35).lerp(color, 0.45), 0.95)
	core.material_override = cm
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(core)

	# Expanding hollow shockwave ring
	var ring := MeshInstance3D.new()
	ring.mesh = MechaMeshFactory.make_ring_mesh(0.70 * scale_val, 0.88 * scale_val, 20)
	ring.scale.y = 0.25
	var rm := _unlit_mat(color.lightened(0.25), 0.85)
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)

	# Spark particles (CPUParticles3D - GL Compatibility safe)
	var parts := CPUParticles3D.new()
	parts.emitting = true
	parts.one_shot = true
	parts.explosiveness = 0.95
	parts.amount = int(clamp(16 * scale_val, 10, 32))
	parts.lifetime = 0.45
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3.ONE * (0.20 * scale_val)
	pmesh.material = _unlit_mat(color.lightened(0.3))
	parts.mesh = pmesh
	parts.direction = Vector3(0, 1, 0)
	parts.spread = 85.0
	parts.initial_velocity_min = 4.5 * scale_val
	parts.initial_velocity_max = 10.5 * scale_val
	parts.gravity = Vector3(0, -14.0, 0)
	parts.scale_amount_min = 0.7
	parts.scale_amount_max = 1.3
	fx.add_child(parts)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", Vector3.ONE * 2.1, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cm, "albedo_color:a", 0.0, 0.25)
	tw.tween_property(ring, "scale", Vector3(2.8, 1.0, 2.8), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rm, "albedo_color:a", 0.0, 0.34)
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
	parts.amount = 7
	parts.lifetime = 0.22
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.13
	bm.material = _unlit_mat(color.lightened(0.35))
	parts.mesh = bm
	parts.direction = Vector3(0, 0.8, 0)
	parts.spread = 110.0
	parts.initial_velocity_min = 3.0
	parts.initial_velocity_max = 7.0
	parts.gravity = Vector3(0, -10.0, 0)
	fx.add_child(parts)

	var tw := fx.create_tween()
	tw.tween_interval(0.30)
	tw.tween_callback(fx.queue_free)

static func spawn_muzzle_flash(parent: Node, pos: Vector3, color: Color) -> void:
	if not is_instance_valid(parent):
		return
	var flash := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.26
	sm.height = 0.52
	flash.mesh = sm
	var m := _unlit_mat(color.lightened(0.45), 0.9)
	flash.material_override = m
	flash.position = pos
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flash)

	var tw := flash.create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * 1.6, 0.08)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.09)
	tw.chain().tween_callback(flash.queue_free)

static func spawn_nova_ring(parent: Node, pos: Vector3, radius: float, color: Color) -> void:
	if not is_instance_valid(parent):
		return
	var ring := MeshInstance3D.new()
	ring.mesh = MechaMeshFactory.make_ring_mesh(0.84, 1.0, 28)
	ring.scale = Vector3(1.0, 0.25, 1.0)
	var m := _unlit_mat(color, 0.82)
	ring.material_override = m
	ring.position = pos + Vector3(0, 0.28, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 0.22, radius), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.38)
	tw.chain().tween_callback(ring.queue_free)

static func spawn_laser_beam(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color, duration: float = 0.14) -> void:
	if not is_instance_valid(parent):
		return
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 0.1:
		return
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = 0.08
	cm.height = dist
	cm.radial_segments = 8
	beam.mesh = cm
	var m := _unlit_mat(color, 0.9)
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
	lbl.text = ("+%d" % amount) if is_heal else str(amount)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 54 if is_crit else 42
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.05, 0.06, 0.10, 0.95)
	if is_heal:
		lbl.modulate = Color(0.32, 1.0, 0.52)
	elif is_crit:
		lbl.modulate = Color(1.0, 0.85, 0.15)
	else:
		lbl.modulate = Color(1.0, 1.0, 1.0)
	lbl.position = pos + Vector3(randf_range(-0.4, 0.4), 1.85, randf_range(-0.3, 0.3))
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.45, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)
