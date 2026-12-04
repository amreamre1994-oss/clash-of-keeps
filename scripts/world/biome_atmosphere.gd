class_name BiomeAtmosphere
extends Node3D

const BIOME_PRESETS := {
	"hub": {
		"sun_color": Color(1.0, 0.96, 0.88),
		"sun_energy": 0.96,
		"ambient_color": Color(0.55, 0.78, 0.95),
		"ambient_energy": 0.03,
		"sky_top": Color(0.22, 0.54, 0.90),
		"sky_horizon": Color(0.84, 0.88, 0.92),
		"fog_color": Color(0.68, 0.82, 0.94),
		"fog_density": 0.0008,
		"particle_color": Color(0.45, 0.92, 1.0, 0.65),
		"particle_dir": Vector3(0.15, 0.5, -0.1)
	},
	"solar_meadow": {
		"sun_color": Color(1.0, 0.93, 0.78),
		"sun_energy": 1.00,
		"ambient_color": Color(0.85, 0.92, 0.55),
		"ambient_energy": 0.04,
		"sky_top": Color(0.24, 0.60, 0.92),
		"sky_horizon": Color(0.95, 0.88, 0.68),
		"fog_color": Color(0.86, 0.86, 0.64),
		"fog_density": 0.0011,
		"particle_color": Color(1.0, 0.90, 0.35, 0.72),
		"particle_dir": Vector3(0.4, 0.35, 0.1)
	},
	"crystal_canyon": {
		"sun_color": Color(0.84, 0.88, 1.0),
		"sun_energy": 0.90,
		"ambient_color": Color(0.48, 0.52, 0.92),
		"ambient_energy": 0.07,
		"sky_top": Color(0.16, 0.24, 0.56),
		"sky_horizon": Color(0.58, 0.64, 0.88),
		"fog_color": Color(0.48, 0.52, 0.82),
		"fog_density": 0.0016,
		"particle_color": Color(0.45, 0.88, 1.0, 0.78),
		"particle_dir": Vector3(0.0, 0.65, 0.0)
	},
	"crimson_reactor": {
		"sun_color": Color(1.0, 0.72, 0.58),
		"sun_energy": 0.92,
		"ambient_color": Color(0.82, 0.26, 0.22),
		"ambient_energy": 0.07,
		"sky_top": Color(0.32, 0.10, 0.12),
		"sky_horizon": Color(0.76, 0.32, 0.22),
		"fog_color": Color(0.58, 0.22, 0.18),
		"fog_density": 0.0018,
		"particle_color": Color(1.0, 0.42, 0.16, 0.82),
		"particle_dir": Vector3(0.1, 1.0, 0.1)
	},
	"wave_arena": {
		"sun_color": Color(0.92, 0.84, 1.0),
		"sun_energy": 0.92,
		"ambient_color": Color(0.56, 0.28, 0.92),
		"ambient_energy": 0.06,
		"sky_top": Color(0.16, 0.12, 0.36),
		"sky_horizon": Color(0.62, 0.42, 0.84),
		"fog_color": Color(0.44, 0.28, 0.68),
		"fog_density": 0.0015,
		"particle_color": Color(0.86, 0.48, 1.0, 0.82),
		"particle_dir": Vector3(0.0, 0.8, 0.0)
	},
	"ancient_vault": {
		"sun_color": Color(1.0, 0.88, 0.58),
		"sun_energy": 0.94,
		"ambient_color": Color(0.76, 0.56, 0.22),
		"ambient_energy": 0.07,
		"sky_top": Color(0.10, 0.08, 0.22),
		"sky_horizon": Color(0.56, 0.40, 0.18),
		"fog_color": Color(0.36, 0.26, 0.16),
		"fog_density": 0.0017,
		"particle_color": Color(1.0, 0.86, 0.28, 0.86),
		"particle_dir": Vector3(0.0, 0.72, 0.0)
	}
}

var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _player: Node3D
var _particles: CPUParticles3D
var _pmat: StandardMaterial3D
var _target_zone: String = "hub"
var _wave_flash: float = 0.0

func setup(we: WorldEnvironment, sun: DirectionalLight3D, player: Node3D) -> void:
	_world_env = we
	_sun = sun
	_player = player

func _ready() -> void:
	add_to_group("biome_atmosphere")
	_build_particles()
	if is_instance_valid(_world_env) and _world_env.environment != null:
		var env := _world_env.environment
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	apply_zone_immediate("hub")

func _build_particles() -> void:
	_particles = CPUParticles3D.new()
	_particles.emitting = true
	_particles.amount = 28
	_particles.lifetime = 3.0
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = Vector3(14.0, 4.5, 12.0)

	var qm := QuadMesh.new()
	qm.size = Vector2(0.24, 0.24)
	_pmat = StandardMaterial3D.new()
	_pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_pmat.albedo_texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	_pmat.albedo_color = Color(0.45, 0.92, 1.0, 0.65)
	_pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_pmat.billboard_keep_scale = true
	qm.material = _pmat
	_particles.mesh = qm
	_particles.direction = Vector3(0.15, 0.5, -0.1)
	_particles.spread = 35.0
	_particles.initial_velocity_min = 0.8
	_particles.initial_velocity_max = 1.9
	_particles.gravity = Vector3.ZERO
	_particles.position = Vector3(0.0, 2.2, 0.0)
	add_child(_particles)

func apply_zone_immediate(zone_id: String) -> void:
	_target_zone = zone_id if BIOME_PRESETS.has(zone_id) else "hub"
	var p: Dictionary = BIOME_PRESETS[_target_zone]
	_apply_values(p, 1.0)
	if is_instance_valid(_player):
		global_position = Vector3(_player.global_position.x, 0.0, _player.global_position.z)

func trigger_wave_pulse() -> void:
	_wave_flash = 1.0

func _process(delta: float) -> void:
	if is_instance_valid(_player):
		var pz: String = str(_player.get("current_zone"))
		if BIOME_PRESETS.has(pz):
			_target_zone = pz
		global_position = global_position.lerp(Vector3(_player.global_position.x, 0.0, _player.global_position.z), minf(1.0, delta * 5.0))

	if _wave_flash > 0.0:
		_wave_flash = maxf(0.0, _wave_flash - delta * 1.8)

	var p: Dictionary = BIOME_PRESETS.get(_target_zone, BIOME_PRESETS["hub"])
	_apply_values(p, minf(1.0, delta * 2.5))

func _apply_values(p: Dictionary, w: float) -> void:
	if is_instance_valid(_sun):
		_sun.light_color = _sun.light_color.lerp(p["sun_color"], w)
		var target_energy := float(p["sun_energy"]) + _wave_flash * 0.10
		_sun.light_energy = lerpf(_sun.light_energy, target_energy, w)

	if is_instance_valid(_world_env) and _world_env.environment != null:
		var env := _world_env.environment
		var tgt_amb_col: Color = (p["ambient_color"] as Color).lerp(Color(0.88, 0.45, 1.0), _wave_flash * 0.55)
		env.ambient_light_color = env.ambient_light_color.lerp(tgt_amb_col, w)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, float(p["ambient_energy"]) + _wave_flash * 0.06, w)
		env.fog_light_color = env.fog_light_color.lerp(p["fog_color"], w)
		env.fog_density = lerpf(env.fog_density, float(p["fog_density"]), w)
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sm := env.sky.sky_material as ProceduralSkyMaterial
			sm.sky_top_color = sm.sky_top_color.lerp(p["sky_top"], w)
			sm.sky_horizon_color = sm.sky_horizon_color.lerp(p["sky_horizon"], w)

	if is_instance_valid(_pmat):
		_pmat.albedo_color = _pmat.albedo_color.lerp(p["particle_color"], w)
	if is_instance_valid(_particles):
		_particles.direction = _particles.direction.lerp(p["particle_dir"], w)
