class_name BiomeHazard
extends Node3D

var hazard_type: String = "solar_heal_pad"
var phase_offset: float = 0.0

var _t: float = 0.0
var _tick_cd: float = 0.0
var _pool_left: float = 60.0
var _recharge_timer: float = 0.0
var _erupting: bool = false
var _was_erupting: bool = false
var _was_in_heal: bool = false
var _preview_forced: bool = false
var _prev_cycle: float = 0.0

var _ring: MeshInstance3D
var _telegraph_ring: MeshInstance3D
var _column: MeshInstance3D
var _particles: CPUParticles3D
var _crystal: Node3D
var _lbl: Label3D

func setup(p_type: String, p_pos: Vector3, p_phase_offset: float = 0.0) -> void:
	hazard_type = p_type
	position = p_pos
	phase_offset = p_phase_offset

func force_active_preview() -> void:
	_preview_forced = true
	if is_instance_valid(_telegraph_ring):
		_telegraph_ring.visible = true
		_telegraph_ring.scale = Vector3.ONE * 0.95
	if is_instance_valid(_column):
		_column.visible = true
	if is_instance_valid(_particles):
		_particles.emitting = true

func _ready() -> void:
	add_to_group("biome_hazards")
	_t = phase_offset

	match hazard_type:
		"solar_heal_pad":
			_build_solar_heal_pad()
		"crystal_nova_spire":
			_build_crystal_nova_spire()
		"reactor_lava_vent":
			_build_reactor_lava_vent()

func _build_solar_heal_pad() -> void:
	var base := MechaMeshFactory.add_cyl(
		self, 1.55, 1.82, 0.14, Vector3(0.0, 0.07, 0.0),
		MechaMeshFactory.mat(Color(0.18, 0.34, 0.24), Color.BLACK, 0.0, 0.4, 0.45), 8
	)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var core_plate := MechaMeshFactory.add_cyl(
		self, 1.15, 1.15, 0.06, Vector3(0.0, 0.15, 0.0),
		MechaMeshFactory.mat(Color(0.32, 1.0, 0.56), Color(0.28, 0.95, 0.50), 1.3, 0.2, 0.0), 8
	)
	core_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_ring = AssetLibrary.make_textured_ring(2.55, Color(0.32, 1.0, 0.56), 0.85)
	_ring.position.y = 0.08
	add_child(_ring)
	var glow := AssetLibrary.make_ground_glow(2.7, Color(0.35, 1.0, 0.55), 0.35)
	glow.position.y = 0.06
	add_child(glow)

	_particles = _make_particles(Color(0.36, 1.0, 0.58, 0.85), 10, 1.1, 1.6)
	_particles.position = Vector3(0.0, 0.25, 0.0)
	add_child(_particles)

	_lbl = _make_label("شحن شمسي", Color(0.45, 1.0, 0.65), 2.3)
	add_child(_lbl)

func _build_crystal_nova_spire() -> void:
	_crystal = Node3D.new()
	add_child(_crystal)
	var cmat := MechaMeshFactory.mat(Color(0.35, 0.86, 1.0), Color(0.58, 0.32, 1.0), 1.25, 0.22, 0.2)
	var spire := MechaMeshFactory.add_cyl(_crystal, 0.04, 0.58, 3.2, Vector3(0.0, 1.6, 0.0), cmat, 6)
	spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for s in [-1.0, 1.0]:
		var side_shard := MechaMeshFactory.add_cyl(
			_crystal, 0.03, 0.34, 1.9, Vector3(s * 0.62, 0.95, 0.0), cmat, 6, Vector3(0.0, 0.0, -s * 22.0)
		)
		side_shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	_ring = AssetLibrary.make_textured_ring(4.3, Color(0.35, 0.85, 1.0), 0.72)
	_ring.position.y = 0.07
	add_child(_ring)

	_telegraph_ring = AssetLibrary.make_textured_ring(4.7, Color(0.95, 0.32, 1.0), 0.92)
	_telegraph_ring.position.y = 0.09
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_particles = _make_particles(Color(0.45, 0.88, 1.0, 0.82), 12, 1.15, 2.2)
	_particles.position = Vector3(0.0, 0.5, 0.0)
	add_child(_particles)

	_lbl = _make_label("بلورة نوفا", Color(0.48, 0.90, 1.0), 3.7)
	add_child(_lbl)

func _build_reactor_lava_vent() -> void:
	var base := MechaMeshFactory.add_cyl(
		self, 1.55, 1.85, 0.18, Vector3(0.0, 0.09, 0.0),
		MechaMeshFactory.mat(Color(0.16, 0.16, 0.22), Color.BLACK, 0.0, 0.45, 0.5), 8
	)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var magma_disc := MechaMeshFactory.add_cyl(
		self, 1.28, 1.28, 0.08, Vector3(0.0, 0.16, 0.0),
		MechaMeshFactory.mat(Color(1.0, 0.36, 0.08), Color(1.0, 0.32, 0.06), 1.65, 0.2, 0.0), 10
	)
	magma_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_ring = AssetLibrary.make_textured_ring(3.35, Color(1.0, 0.40, 0.14), 0.78)
	_ring.position.y = 0.08
	add_child(_ring)

	_telegraph_ring = AssetLibrary.make_textured_ring(3.4, Color(1.0, 0.84, 0.18), 0.95)
	_telegraph_ring.position.y = 0.10
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_column = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.05
	cm.bottom_radius = 1.35
	cm.height = 4.6
	cm.radial_segments = 14
	_column.mesh = cm
	var col_mat := StandardMaterial3D.new()
	col_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	col_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	col_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	col_mat.albedo_color = Color(1.0, 0.56, 0.14, 0.72)
	col_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_column.material_override = col_mat
	_column.position = Vector3(0.0, 2.35, 0.0)
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_column.visible = false
	add_child(_column)

	_particles = _make_particles(Color(1.0, 0.52, 0.14, 0.90), 14, 0.9, 2.8)
	_particles.position = Vector3(0.0, 0.35, 0.0)
	_particles.emitting = false
	add_child(_particles)

	_lbl = _make_label("فتحة حمم", Color(1.0, 0.54, 0.22), 2.5)
	add_child(_lbl)

func _make_particles(col: Color, amt: int, life: float, vel: float) -> CPUParticles3D:
	var parts := CPUParticles3D.new()
	parts.emitting = true
	parts.amount = amt
	parts.lifetime = life
	var qm := QuadMesh.new()
	qm.size = Vector2(0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	qm.material = m
	parts.mesh = qm
	parts.direction = Vector3(0, 1, 0)
	parts.spread = 22.0
	parts.initial_velocity_min = vel * 0.65
	parts.initial_velocity_max = vel * 1.15
	parts.gravity = Vector3.ZERO
	return parts

func _make_label(txt: String, col: Color, y_h: float) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 44
	lbl.pixel_size = 0.0068
	lbl.outline_size = 10
	lbl.modulate = col
	lbl.position = Vector3(0.0, y_h, 0.0)
	return lbl

func _process(delta: float) -> void:
	_t += delta
	_tick_cd = maxf(0.0, _tick_cd - delta)
	var player := get_tree().get_first_node_in_group("player") as Node3D

	match hazard_type:
		"solar_heal_pad":
			_process_solar_heal(delta, player)
		"crystal_nova_spire":
			_process_crystal_spire(delta, player)
		"reactor_lava_vent":
			_process_lava_vent(delta, player)

func _process_solar_heal(delta: float, player: Node3D) -> void:
	if is_instance_valid(_ring):
		_ring.rotation.y += delta * 1.2
	if _recharge_timer > 0.0:
		_recharge_timer = maxf(0.0, _recharge_timer - delta)
		if is_instance_valid(_particles):
			_particles.emitting = false
		if is_instance_valid(_ring) and _ring.material_override is StandardMaterial3D:
			(_ring.material_override as StandardMaterial3D).albedo_color = Color(0.25, 0.42, 0.30, 0.35)
		if is_instance_valid(_lbl):
			_lbl.text = "شحن شمسي (%dث)" % int(ceil(_recharge_timer))
		if _recharge_timer <= 0.0:
			_pool_left = 60.0
		return

	if is_instance_valid(_particles):
		_particles.emitting = true
	if is_instance_valid(_ring) and _ring.material_override is StandardMaterial3D:
		(_ring.material_override as StandardMaterial3D).albedo_color = Color(0.32, 1.0, 0.56, 0.85)
	if is_instance_valid(_lbl):
		_lbl.text = "شحن شمسي"

	if is_instance_valid(player):
		var d := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
		var in_pad := d <= 2.65
		if in_pad and GameState.hp < GameState.max_hp:
			if not _was_in_heal:
				SoundFX.play("heal", -7.0)
			if _tick_cd <= 0.0:
				_tick_cd = 0.5
				var heal_amt := minf(9.0, _pool_left)
				GameState.heal(heal_amt)
				_pool_left -= heal_amt
				WorldEffects.spawn_damage_number(get_parent(), player.global_position, int(round(heal_amt)), false, true)
				if _pool_left <= 0.0:
					_recharge_timer = 14.0
		_was_in_heal = in_pad

func _process_crystal_spire(delta: float, player: Node3D) -> void:
	if is_instance_valid(_crystal):
		_crystal.rotation.y += delta * 0.7
	if is_instance_valid(_ring):
		_ring.rotation.y -= delta * 1.1

	var player_dist := 999.0
	if is_instance_valid(player):
		player_dist = Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
		if player_dist <= 4.6 and "special_charge" in player:
			player.special_charge = minf(100.0, float(player.special_charge) + delta * 22.0)

	var cycle_t := fmod(_t, 9.0)
	if is_instance_valid(_telegraph_ring):
		var show_warn := _preview_forced or cycle_t >= 7.4
		_telegraph_ring.visible = show_warn
		if show_warn:
			var prog := 0.92 if _preview_forced else clampf((cycle_t - 7.4) / 1.6, 0.0, 1.0)
			_telegraph_ring.scale = Vector3.ONE * lerpf(0.60, 1.0, prog)

	if not _preview_forced and cycle_t < _prev_cycle:
		_trigger_crystal_storm(player, player_dist)
	_prev_cycle = cycle_t

func _trigger_crystal_storm(player: Node3D, player_dist: float) -> void:
	WorldEffects.spawn_nova_ring(get_parent(), global_position, 4.8, Color(0.88, 0.35, 1.0))
	if player_dist <= 24.0:
		SoundFX.play("explosion", -10.0)
	if is_instance_valid(player) and player_dist <= 4.8 and player.has_method("take_damage"):
		player.take_damage(16.0)
	for node in get_tree().get_nodes_in_group("enemies"):
		var bot := node as Node3D
		if is_instance_valid(bot) and not bool(bot.get("is_dead")):
			var bd := Vector2(bot.global_position.x - global_position.x, bot.global_position.z - global_position.z).length()
			if bd <= 4.8 and bot.has_method("take_damage"):
				bot.take_damage(24.0, null, false)

func _process_lava_vent(_delta: float, player: Node3D) -> void:
	var cycle_t := fmod(_t, 7.8)
	var warning := _preview_forced or (cycle_t >= 4.2 and cycle_t < 5.8)
	_erupting = _preview_forced or (cycle_t >= 5.8)

	if is_instance_valid(_telegraph_ring):
		_telegraph_ring.visible = warning or _erupting
		if warning and not _erupting:
			var prog := clampf((cycle_t - 4.2) / 1.6, 0.0, 1.0)
			_telegraph_ring.scale = Vector3.ONE * lerpf(0.55, 1.0, prog)
		elif _erupting:
			_telegraph_ring.scale = Vector3.ONE

	if is_instance_valid(_column):
		_column.visible = _erupting
		if _erupting:
			var pulse := 1.0 + sin(_t * 18.0) * 0.12
			_column.scale = Vector3(pulse, 1.0, pulse)
	if is_instance_valid(_particles):
		_particles.emitting = _erupting

	var player_dist := 999.0
	if is_instance_valid(player):
		player_dist = Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()

	if _erupting and not _was_erupting and not _preview_forced:
		WorldEffects.spawn_nova_ring(get_parent(), global_position, 3.5, Color(1.0, 0.42, 0.12))
		if player_dist <= 24.0:
			SoundFX.play("explosion", -9.0)

	if _erupting and not _preview_forced and _tick_cd <= 0.0:
		_tick_cd = 0.55
		if is_instance_valid(player) and player_dist <= 3.4 and player.has_method("take_damage"):
			player.take_damage(18.0)
		for node in get_tree().get_nodes_in_group("enemies"):
			var bot := node as Node3D
			if is_instance_valid(bot) and not bool(bot.get("is_dead")):
				var bd := Vector2(bot.global_position.x - global_position.x, bot.global_position.z - global_position.z).length()
				if bd <= 3.4 and bot.has_method("take_damage"):
					bot.take_damage(26.0, null, false)

	_was_erupting = _erupting
