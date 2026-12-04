class_name VaultPortal
extends Node3D

var target_pos: Vector3 = Vector3(53.5, 0.0, -53.5)
var is_return_portal: bool = false

var _portal_yaw_deg: float = 0.0
var _seal_orbs: Array[MeshInstance3D] = []
var _vortex_ring: MeshInstance3D
var _inner_glow: MeshInstance3D
var _particles: CPUParticles3D
var _label: Label3D
var _toast_cd: float = 0.0
var _teleport_lock_t: float = 0.0

func setup(p_pos: Vector3, p_target_pos: Vector3, p_is_return: bool = false, p_yaw_deg: float = 0.0) -> void:
	position = p_pos
	target_pos = p_target_pos
	is_return_portal = p_is_return
	_portal_yaw_deg = p_yaw_deg

func set_teleport_cooldown(sec: float) -> void:
	_teleport_lock_t = sec

func _ready() -> void:
	add_to_group("vault_portals")

	var arch_root := Node3D.new()
	arch_root.rotation_degrees.y = _portal_yaw_deg
	add_child(arch_root)

	var p_col := Color(0.32, 0.88, 1.0) if is_return_portal else Color(1.0, 0.82, 0.24)
	for side in [-2.15, 2.15]:
		var pil := AssetLibrary.spawn_prop(
			"res://assets/models/arena/pillar_decorated.glb", 4.3, 1.0, 0.0, p_col, 0.48
		)
		pil.position = Vector3(side, 0.0, 0.0)
		arch_root.add_child(pil)

	var lintel_mat := MechaMeshFactory.mat(Color(0.18, 0.16, 0.24), Color(1.0, 0.78, 0.20), 0.75 if is_return_portal else 0.55, 0.3, 0.65)
	MechaMeshFactory.add_box(arch_root, Vector3(5.0, 0.48, 0.92), Vector3(0.0, 4.25, 0.0), lintel_mat)

	var ring_col := Color(0.28, 0.92, 1.0) if is_return_portal else Color(1.0, 0.84, 0.22)
	_vortex_ring = AssetLibrary.make_textured_ring(2.35, ring_col, 0.90)
	_vortex_ring.position.y = 0.10
	add_child(_vortex_ring)

	_inner_glow = AssetLibrary.make_ground_glow(2.6, ring_col, 0.42)
	_inner_glow.position.y = 0.08
	add_child(_inner_glow)

	_particles = CPUParticles3D.new()
	_particles.emitting = true
	_particles.amount = 16
	_particles.lifetime = 1.25
	var qm := QuadMesh.new()
	qm.size = Vector2(0.24, 0.24)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.albedo_texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	pmat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.88)
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.billboard_keep_scale = true
	qm.material = pmat
	_particles.mesh = qm
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_particles.emission_ring_radius = 1.85
	_particles.emission_ring_inner_radius = 1.25
	_particles.emission_ring_height = 0.15
	_particles.direction = Vector3(0, 1, 0)
	_particles.spread = 10.0
	_particles.initial_velocity_min = 1.2
	_particles.initial_velocity_max = 2.4
	_particles.gravity = Vector3.ZERO
	_particles.position = Vector3(0.0, 0.25, 0.0)
	add_child(_particles)

	if not is_return_portal:
		for ox in [-1.1, 0.0, 1.1]:
			var orb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.28
			sm.height = 0.56
			orb.mesh = sm
			orb.position = Vector3(ox, 4.75, 0.0)
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arch_root.add_child(orb)
			_seal_orbs.append(orb)

	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 54
	_label.pixel_size = 0.0072
	_label.outline_size = 12
	_label.position = Vector3(0.0, 4.85 if is_return_portal else 5.55, 0.0)
	add_child(_label)

	GameState.stats_changed.connect(_refresh_state)
	_refresh_state()

func _refresh_state() -> void:
	if not is_instance_valid(_label):
		return
	if is_return_portal:
		_label.text = "العودة إلى مدينة الآليين"
		_label.modulate = Color(0.32, 0.94, 1.0)
		return

	var boss_ids := ["boss_sentinel", "boss_stalker", "boss_overlord"]
	var orb_cols := [
		Color(1.0, 0.80, 0.18),
		Color(0.95, 0.30, 0.90),
		Color(1.0, 0.28, 0.24)
	]
	for i in range(_seal_orbs.size()):
		var orb := _seal_orbs[i]
		var lit: bool = (boss_ids[i] in GameState.defeated_bosses)
		var col: Color = orb_cols[i] if lit else Color(0.24, 0.26, 0.32)
		orb.material_override = MechaMeshFactory.mat(col, col, 1.6 if lit else 0.1, 0.2, 0.2)

	var unlocked := GameState.is_vault_unlocked() if GameState.has_method("is_vault_unlocked") else false
	var seals := GameState.get_vault_seal_count() if GameState.has_method("get_vault_seal_count") else 0
	if unlocked:
		_label.text = "بوابة الخزنة القديمة — مفتوحة!"
		_label.modulate = Color(1.0, 0.88, 0.25)
		if is_instance_valid(_vortex_ring) and _vortex_ring.material_override is StandardMaterial3D:
			(_vortex_ring.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.22, 0.95)
		if is_instance_valid(_inner_glow) and _inner_glow.material_override is StandardMaterial3D:
			(_inner_glow.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.82, 0.20, 0.55)
		if is_instance_valid(_particles):
			_particles.emitting = true
	else:
		_label.text = "بوابة الخزنة القديمة (%d/3)" % seals
		_label.modulate = Color(0.75, 0.70, 0.55)
		if is_instance_valid(_vortex_ring) and _vortex_ring.material_override is StandardMaterial3D:
			(_vortex_ring.material_override as StandardMaterial3D).albedo_color = Color(0.55, 0.45, 0.25, 0.42)
		if is_instance_valid(_inner_glow) and _inner_glow.material_override is StandardMaterial3D:
			(_inner_glow.material_override as StandardMaterial3D).albedo_color = Color(0.45, 0.38, 0.22, 0.16)
		if is_instance_valid(_particles):
			_particles.emitting = false

func _process(delta: float) -> void:
	_toast_cd = maxf(0.0, _toast_cd - delta)
	_teleport_lock_t = maxf(0.0, _teleport_lock_t - delta)
	if is_instance_valid(_vortex_ring):
		_vortex_ring.rotation.y += delta * (1.8 if (is_return_portal or (GameState.has_method("is_vault_unlocked") and GameState.is_vault_unlocked())) else 0.45)

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(player):
		return
	var d := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
	if d <= 2.35 and _teleport_lock_t <= 0.0:
		if is_return_portal or (GameState.has_method("is_vault_unlocked") and GameState.is_vault_unlocked()):
			get_tree().call_group("vault_portals", "set_teleport_cooldown", 2.0)
			player.global_position = target_pos
			if "velocity" in player:
				player.velocity = Vector3.ZERO
			var col := Color(0.28, 0.92, 1.0) if is_return_portal else Color(1.0, 0.86, 0.22)
			WorldEffects.spawn_nova_ring(get_parent(), target_pos, 3.8, col)
			SoundFX.play("heal" if is_return_portal else "level_up")
			GameState.toast_message.emit(
				"عدت إلى مدينة الآليين" if is_return_portal else "دخلت الخزنة القديمة — واجه الحارس الأسطوري أركون-أوميغا!",
				col
			)
		elif _toast_cd <= 0.0:
			_toast_cd = 3.5
			var seals := GameState.get_vault_seal_count()
			var missing := GameState.get_missing_vault_boss_names()
			GameState.toast_message.emit(
				"بوابة الخزنة مغلقة (%d/3) — اهزم: %s" % [seals, "، ".join(missing)],
				Color(1.0, 0.65, 0.24)
			)
