class_name Projectile
extends Area3D

var direction: Vector3 = Vector3.FORWARD
var speed: float = 25.0
var damage: float = 20.0
var max_range: float = 15.0
var from_player: bool = true
var pierce: bool = false
var aoe_radius: float = 0.0
var color: Color = Color(0.2, 0.9, 1.0)
var proj_scale: float = 1.0
var is_crit: bool = false
var source_node: Node = null

var _traveled: float = 0.0
var _hit_ids: Dictionary = {}
var _expired: bool = false

func setup(p_pos: Vector3, p_dir: Vector3, p_speed: float, p_damage: float, p_range: float, p_from_player: bool, p_color: Color, p_pierce: bool = false, p_aoe: float = 0.0, p_scale: float = 1.0, p_source: Node = null, p_crit: bool = false) -> void:
	position = p_pos
	direction = Vector3(p_dir.x, 0.0, p_dir.z).normalized()
	if direction.length_squared() < 0.001:
		direction = Vector3.FORWARD
	speed = p_speed
	damage = p_damage
	max_range = p_range
	from_player = p_from_player
	color = p_color
	pierce = p_pierce
	aoe_radius = p_aoe
	proj_scale = p_scale
	source_node = p_source
	is_crit = p_crit

func _ready() -> void:
	monitoring = true
	monitorable = false
	if from_player:
		collision_layer = 8
		collision_mask = 1 | 4
	else:
		collision_layer = 16
		collision_mask = 1 | 2

	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.36 * proj_scale
	cs.shape = sh
	add_child(cs)

	var comet_col := Color(1.0, 0.56, 0.14).lerp(color, 0.40)

	# Elongated hot comet core
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = (0.12 if pierce else 0.15) * proj_scale
	cm.height = (1.45 if pierce else 0.52) * proj_scale
	mi.mesh = cm
	mi.rotation_degrees.x = 90.0

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(1.0, 0.92, 0.65).lerp(color, 0.30)
	mi.material_override = core_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Outer fiery plasma fireball halo
	var glow := Sprite3D.new()
	glow.texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	glow.pixel_size = 0.013 * proj_scale
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gmat.albedo_texture = glow.texture
	gmat.albedo_color = comet_col
	gmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gmat.billboard_keep_scale = true
	glow.material_override = gmat
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)

	# Crisp plasma-fire comet tail
	var trail := CPUParticles3D.new()
	trail.emitting = true
	trail.amount = 14
	trail.lifetime = 0.22
	var qm := QuadMesh.new()
	qm.size = Vector2(0.24 * proj_scale, 0.24 * proj_scale)
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tmat.albedo_texture = glow.texture
	tmat.albedo_color = Color(1.0, 0.45, 0.10).lerp(color, 0.45)
	tmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	tmat.billboard_keep_scale = true
	qm.material = tmat
	trail.mesh = qm
	trail.direction = Vector3(0, 0, 1)
	trail.spread = 14.0
	trail.initial_velocity_min = 2.0
	trail.initial_velocity_max = 5.0
	trail.gravity = Vector3.ZERO
	add_child(trail)

	look_at(position + direction, Vector3.UP)
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _expired:
		return
	var step := speed * delta
	position += direction * step
	_traveled += step
	if _traveled >= max_range:
		if aoe_radius > 0.0 and from_player:
			_trigger_aoe()
		_expire()

func _on_body_entered(body: Node3D) -> void:
	if _expired:
		return
	if body == source_node:
		return
	var bid := body.get_instance_id()
	if _hit_ids.has(bid):
		return
	_hit_ids[bid] = true

	if from_player and body.is_in_group("enemies"):
		if aoe_radius > 0.0:
			_trigger_aoe()
			_expire()
			return
		if body.has_method("take_damage"):
			body.take_damage(damage, source_node, is_crit)
		WorldEffects.spawn_hit_spark(get_parent(), global_position, color)
		if not pierce:
			_expire()
	elif from_player and body.is_in_group("destructibles"):
		if body.has_method("take_damage"):
			body.take_damage(damage, source_node, is_crit)
		WorldEffects.spawn_hit_spark(get_parent(), global_position, color)
		if not pierce:
			_expire()
	elif not from_player and body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		WorldEffects.spawn_hit_spark(get_parent(), global_position, color)
		_expire()
	elif body is StaticBody3D:
		if aoe_radius > 0.0 and from_player:
			_trigger_aoe()
		else:
			WorldEffects.spawn_hit_spark(get_parent(), global_position, color)
		_expire()

func _trigger_aoe() -> void:
	WorldEffects.spawn_explosion(get_parent(), global_position, color, max(1.1, aoe_radius * 0.4))
	SoundFX.play("explosion", -8.0)
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node.has_method("take_damage"):
			var d := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
			if d <= aoe_radius:
				node.take_damage(damage, source_node, is_crit)
	for node in get_tree().get_nodes_in_group("destructibles"):
		if is_instance_valid(node) and node.has_method("take_damage"):
			var d2 := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
			if d2 <= aoe_radius:
				node.take_damage(damage, source_node, is_crit)

func _expire() -> void:
	_expired = true
	queue_free()
