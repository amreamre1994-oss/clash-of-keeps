class_name PlayerController
extends CharacterBody3D

signal nearby_npc_changed(npc: HubNPC)
signal active_boss_changed(boss: Node3D)

const BASE_SPEED := 8.8
const DASH_SPEED := 22.0
const DASH_DURATION := 0.20
const DASH_COOLDOWN := 2.4

const WEAPON_MODEL_PATHS := {
	"plasma_pistol": "res://assets/models/weapons/weapon_pistol.glb",
	"twin_pulse": "res://assets/models/weapons/weapon_smg.glb",
	"laser_rifle": "res://assets/models/weapons/weapon_laser.glb",
	"arc_cannon": "res://assets/models/weapons/weapon_arc.glb",
	"hypernova_cannon": "res://assets/models/weapons/weapon_hypernova.glb",
	"aegis_prism": "res://assets/models/weapons/weapon_hypernova.glb"
}

var move_input: Vector2 = Vector2.ZERO
var aim_active: bool = false
var aim_manual_dir: Vector2 = Vector2.ZERO

var dash_cooldown_left: float = 0.0
var dash_cooldown_max: float = DASH_COOLDOWN
var special_charge: float = 100.0
var camera_shake: float = 0.0
var current_zone: String = "hub"
var nearest_npc: HubNPC = null
var hub_npc_pos: Vector3 = Vector3(0.0, 0.0, -8.8)

var _mesh_rig: Node3D
var _weapon_mount: Node3D
var _anim: AnimationPlayer
var _hero_meshes: Array[MeshInstance3D] = []
var _aim_line: MeshInstance3D
var _aim_core: MeshInstance3D
var _target_ring: MeshInstance3D
var _quest_arrow: Node3D
var _foot_ring: MeshInstance3D
var _wing_glow_l: Sprite3D
var _wing_glow_r: Sprite3D
var _vfx_t: float = 0.0

var _fire_cd: float = 0.0
var _dash_time: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _invuln_time: float = 0.0
var _facing_dir: Vector3 = Vector3.FORWARD
var _hub_heal_accum: float = 0.0
var _shoot_anim_timer: float = 0.0
var _recoil_z: float = 0.0
var _dash_trail_accum: float = 0.0
var _combat_regen_accum: float = 0.0

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.52
	cap.height = 1.9
	cs.shape = cap
	cs.position = Vector3(0, 0.95, 0)
	add_child(cs)

	AssetLibrary.add_contact_shadow(self, 1.35)

	var loaded := AssetLibrary.spawn_character_model(
		"res://assets/models/characters/hero_seraph.glb",
		Vector3.ONE * 0.140,
		180.0,
		{},
		Color.WHITE,
		0.0,
		[],
		0.24
	)
	_mesh_rig = loaded["root"]
	_anim = loaded["anim"]
	_hero_meshes = loaded["meshes"]
	add_child(_mesh_rig)

	var gtex := AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
	for side in [-1.0, 1.0]:
		var sp := Sprite3D.new()
		sp.texture = gtex
		sp.pixel_size = 0.0115
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.modulate = Color(0.25, 0.90, 1.0, 0.78)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		smat.vertex_color_use_as_albedo = true
		smat.albedo_texture = gtex
		smat.albedo_color = Color.WHITE
		sp.material_override = smat
		sp.position = Vector3(side * 0.68, 1.54, 0.40)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh_rig.add_child(sp)
		if side < 0.0:
			_wing_glow_l = sp
		else:
			_wing_glow_r = sp

	_weapon_mount = Node3D.new()
	_weapon_mount.name = "WeaponMount"
	_weapon_mount.position = Vector3(0.32, 0.68, -1.18)
	_weapon_mount.visible = false
	_mesh_rig.add_child(_weapon_mount)

	AssetLibrary.play_best_anim(_anim, ["sentinel", "idle"])

	_build_ground_indicators()
	_refresh_weapon_visual()
	GameState.weapon_changed.connect(_refresh_weapon_visual)

func _build_ground_indicators() -> void:
	# Sleek glowing cyan foot ring
	_foot_ring = AssetLibrary.make_textured_ring(1.18, Color(0.20, 0.90, 1.0), 0.78)
	_foot_ring.position = Vector3(0, 0.06, 0)
	add_child(_foot_ring)

	# Dual-layer laser aim sight (outer color sheath + bright core)
	_aim_line = MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.24, 0.03, 7.5)
	_aim_line.mesh = am
	var amat := StandardMaterial3D.new()
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.albedo_color = Color(0.25, 0.96, 1.0, 0.55)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_aim_line.material_override = amat
	_aim_line.visible = false
	_aim_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aim_line)

	_aim_core = MeshInstance3D.new()
	var acm := BoxMesh.new()
	acm.size = Vector3(0.07, 0.04, 7.5)
	_aim_core.mesh = acm
	var acmat := StandardMaterial3D.new()
	acmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	acmat.albedo_color = Color(1.0, 0.98, 0.90, 0.92)
	acmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	acmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_aim_core.material_override = acmat
	_aim_core.position = Vector3(0.0, 0.01, 0.0)
	_aim_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim_line.add_child(_aim_core)

	# Hollow Target lock ring + 4 rotating lock-on corner brackets (world space)
	_target_ring = AssetLibrary.make_textured_ring(1.65, Color(1.0, 0.32, 0.22), 0.90)
	_target_ring.visible = false
	_target_ring.top_level = true
	add_child(_target_ring)

	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.80, 0.24, 0.94)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for corner in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(-1.0, -1.0), Vector2(1.0, -1.0)]:
		var cp := Node3D.new()
		cp.position = Vector3(corner.x * 1.66, 0.03, corner.y * 1.66)
		_target_ring.add_child(cp)
		var arm_x := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.46, 0.04, 0.09)
		arm_x.mesh = bx
		arm_x.position = Vector3(-corner.x * 0.20, 0.0, 0.0)
		arm_x.material_override = bmat
		arm_x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(arm_x)
		var arm_z := MeshInstance3D.new()
		var bz := BoxMesh.new()
		bz.size = Vector3(0.09, 0.04, 0.46)
		arm_z.mesh = bz
		arm_z.position = Vector3(0.0, 0.0, -corner.y * 0.20)
		arm_z.material_override = bmat
		arm_z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.add_child(arm_z)

	# 3D Golden Quest Guide Arrow orbiting player
	_quest_arrow = Node3D.new()
	_quest_arrow.name = "QuestGuideArrow"
	add_child(_quest_arrow)
	var arrow_mesh := MechaMeshFactory.add_cyl(
		_quest_arrow,
		0.02, 0.28, 0.68,
		Vector3(0, 0.20, -1.65),
		MechaMeshFactory.mat(Color(1.0, 0.88, 0.20), Color(1.0, 0.76, 0.1), 1.6, 0.2, 0.0),
		6,
		Vector3(-90, 0, 0)
	)
	arrow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _refresh_weapon_visual() -> void:
	var wstats := GameState.get_current_weapon_stats()
	var col: Color = wstats["color"]
	var w_lvl := int(wstats.get("weapon_level", 1))
	if is_instance_valid(_foot_ring) and _foot_ring.material_override is StandardMaterial3D:
		(_foot_ring.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.85)
	if is_instance_valid(_aim_line) and _aim_line.material_override is StandardMaterial3D:
		(_aim_line.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.55)
	for wg in [_wing_glow_l, _wing_glow_r]:
		if is_instance_valid(wg):
			wg.modulate = Color(col.r, col.g, col.b, 0.72)

	if is_instance_valid(_weapon_mount):
		for ch in _weapon_mount.get_children():
			ch.queue_free()
		var core_scale := clampf(0.95 + float(w_lvl - 1) * 0.05, 0.95, 1.35)
		var core := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.11 * core_scale
		sph.height = 0.22 * core_scale
		core.mesh = sph
		core.material_override = MechaMeshFactory.mat(col, col, 1.35, 0.0, 0.1)
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_weapon_mount.add_child(core)

		var ring := AssetLibrary.make_textured_ring(0.24 * core_scale, col, 0.85)
		ring.rotation_degrees.x = 90.0
		_weapon_mount.add_child(ring)

func set_move_input(v: Vector2) -> void:
	move_input = v.limit_length(1.0)

func set_aim_input(active: bool, _manual_dir: Vector2 = Vector2.ZERO) -> void:
	aim_active = active
	aim_manual_dir = Vector2.ZERO

func trigger_dash() -> void:
	if dash_cooldown_left > 0.0 or _dash_time > 0.0:
		return
	var dir := _get_move_vector_3d()
	if dir.length_squared() < 0.05:
		dir = _facing_dir
	_dash_dir = dir.normalized()
	_dash_time = DASH_DURATION
	var cd_mult := float(GameState.call("get_dash_cooldown_multiplier")) if GameState.has_method("get_dash_cooldown_multiplier") else 1.0
	dash_cooldown_max = DASH_COOLDOWN * cd_mult
	dash_cooldown_left = dash_cooldown_max
	_invuln_time = max(_invuln_time, 0.34)
	_dash_trail_accum = 0.0
	SoundFX.play("dash", -6.0)
	WorldEffects.spawn_hit_spark(get_parent(), global_position + Vector3(0, 0.7, 0), Color(0.25, 0.92, 1.0))
	WorldEffects.spawn_dash_wing_trail(get_parent(), global_position, _dash_dir, Color(0.22, 0.90, 1.0))

func trigger_special() -> void:
	if special_charge < 100.0:
		return
	special_charge = 0.0
	var wstats := GameState.get_current_weapon_stats()
	var nova_dmg_mult := float(GameState.call("get_nova_damage_multiplier")) if GameState.has_method("get_nova_damage_multiplier") else 1.0
	var nova_rad := 9.5 + (float(GameState.call("get_nova_bonus_radius")) if GameState.has_method("get_nova_bonus_radius") else 0.0)
	var nova_dmg := maxf(85.0, float(wstats["damage"]) * 3.2) * nova_dmg_mult
	var col: Color = wstats["color"]
	SoundFX.play("nova", -4.0)
	camera_shake = max(camera_shake, 0.45)
	WorldEffects.spawn_nova_ring(get_parent(), global_position, nova_rad, col)

	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node.has_method("take_damage"):
			var d := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
			if d <= nova_rad:
				node.take_damage(nova_dmg, self)

	for i in 12:
		var ang := float(i) / 12.0 * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		_spawn_projectile(global_position + Vector3(0, 1.0, 0) + dir * 0.7, dir, wstats, 0.65 * nova_dmg_mult)

func _get_move_vector_3d() -> Vector3:
	var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var combined := move_input + kb
	if combined.length() > 1.0:
		combined = combined.normalized()
	return Vector3(combined.x, 0.0, combined.y)

func _physics_process(delta: float) -> void:
	var cd_mult := float(GameState.call("get_dash_cooldown_multiplier")) if GameState.has_method("get_dash_cooldown_multiplier") else 1.0
	dash_cooldown_max = DASH_COOLDOWN * cd_mult
	dash_cooldown_left = max(0.0, dash_cooldown_left - delta)
	_fire_cd = max(0.0, _fire_cd - delta)
	_invuln_time = max(0.0, _invuln_time - delta)
	_shoot_anim_timer = max(0.0, _shoot_anim_timer - delta)
	camera_shake = max(0.0, camera_shake - delta * 1.8)
	var nova_chg_mult := float(GameState.call("get_nova_charge_multiplier")) if GameState.has_method("get_nova_charge_multiplier") else 1.0
	special_charge = min(100.0, special_charge + delta * 3.0 * nova_chg_mult)

	_vfx_t += delta
	var w_pulse := 1.0 + sin(_vfx_t * 6.0) * 0.14
	if is_instance_valid(_wing_glow_l):
		_wing_glow_l.scale = Vector3.ONE * w_pulse
	if is_instance_valid(_wing_glow_r):
		_wing_glow_r.scale = Vector3.ONE * w_pulse

	_recoil_z = lerpf(_recoil_z, 0.0, minf(1.0, delta * 14.0))
	if is_instance_valid(_weapon_mount):
		_weapon_mount.position.z = -1.18 + _recoil_z

	var move_vec := _get_move_vector_3d()
	if _dash_time > 0.0:
		_dash_time -= delta
		velocity = _dash_dir * DASH_SPEED
		_dash_trail_accum += delta
		if _dash_trail_accum >= 0.045:
			_dash_trail_accum = 0.0
			WorldEffects.spawn_dash_wing_trail(get_parent(), global_position, _dash_dir, Color(0.22, 0.90, 1.0))
	else:
		var spd_mult := float(GameState.call("get_move_speed_multiplier")) if GameState.has_method("get_move_speed_multiplier") else 1.0
		velocity = move_vec * (BASE_SPEED * spd_mult)
	velocity.y = 0.0
	move_and_slide()
	position.y = 0.0

	var new_zone := GameData.get_zone_at_position(global_position)
	if new_zone != current_zone:
		current_zone = new_zone
		var zinfo: Dictionary = GameData.ZONES.get(current_zone, {})
		GameState.toast_message.emit("دخلت: %s" % zinfo.get("name_ar", current_zone), zinfo.get("color", Color.WHITE))
	if current_zone == "hub" and GameState.hp < GameState.max_hp:
		_hub_heal_accum += delta * 22.0
		if _hub_heal_accum >= 2.0:
			var h := floorf(_hub_heal_accum)
			_hub_heal_accum -= h
			GameState.heal(h)
	elif current_zone != "hub" and GameState.hp < GameState.max_hp:
		var combat_regen := float(GameState.call("get_combat_hp_regen")) if GameState.has_method("get_combat_hp_regen") else 0.0
		if combat_regen > 0.0:
			_combat_regen_accum += delta * combat_regen
			if _combat_regen_accum >= 1.0:
				var hr := floorf(_combat_regen_accum)
				_combat_regen_accum -= hr
				GameState.heal(hr)

	if Input.is_action_just_pressed("dash"):
		trigger_dash()
	if Input.is_action_just_pressed("special"):
		trigger_special()
	if Input.is_action_just_pressed("interact") and is_instance_valid(nearest_npc):
		get_tree().call_group("game_world_controller", "interact_with_npc", nearest_npc)

	var wstats := GameState.get_current_weapon_stats()
	var w_range := float(wstats["range"])
	var lock_range := maxf(w_range * 1.35, 20.0)
	var locked_enemy: Node3D = _find_nearest_enemy(lock_range) if current_zone != "hub" else null
	var aim_dir := _facing_dir
	var target_dist := w_range * 0.65

	if is_instance_valid(locked_enemy):
		var diff := locked_enemy.global_position - global_position
		diff.y = 0.0
		target_dist = diff.length()
		if diff.length_squared() > 0.01:
			aim_dir = diff.normalized()
		_target_ring.visible = true
		_target_ring.global_position = Vector3(locked_enemy.global_position.x, 0.08, locked_enemy.global_position.z)
		_target_ring.rotation.y += delta * 2.2
	else:
		_target_ring.visible = false
		if move_vec.length_squared() > 0.04:
			aim_dir = move_vec.normalized()

	var auto_firing := bool(GameState.get("auto_fire_enabled")) and current_zone != "hub" and is_instance_valid(locked_enemy) and target_dist <= w_range * 1.15
	var firing := aim_active or Input.is_action_pressed("fire") or auto_firing

	if firing:
		var line_len := clampf(target_dist, 1.5, w_range) if is_instance_valid(locked_enemy) else (w_range * 0.65)
		_aim_line.visible = true
		_aim_line.scale.z = line_len / 7.5
		_aim_line.global_position = global_position + aim_dir * (line_len * 0.5) + Vector3(0, 0.14, 0)
		_aim_line.look_at(_aim_line.global_position + aim_dir, Vector3.UP)

		if _fire_cd <= 0.0:
			_fire_weapon(aim_dir, wstats)
			_fire_cd = float(wstats["cooldown"])
		_facing_dir = aim_dir
	else:
		_aim_line.visible = false
		if move_vec.length_squared() > 0.04:
			_facing_dir = move_vec.normalized()
		elif is_instance_valid(locked_enemy):
			_facing_dir = aim_dir

	var target_yaw := atan2(-_facing_dir.x, -_facing_dir.z)
	_mesh_rig.rotation.y = lerp_angle(_mesh_rig.rotation.y, target_yaw, min(1.0, delta * 15.0))

	# Drive real skeletal animations (Seraph-03)
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var is_moving := horiz_speed > 0.5
	var is_shooting := firing or _shoot_anim_timer > 0.0
	if is_instance_valid(_weapon_mount):
		_weapon_mount.visible = is_shooting
	if _dash_time > 0.0:
		AssetLibrary.play_best_anim(_anim, ["flight", "run"])
	elif is_moving:
		AssetLibrary.play_best_anim(_anim, ["run", "walk"])
	elif is_shooting:
		AssetLibrary.play_best_anim(_anim, ["kneelfire", "sentinel"])
	else:
		AssetLibrary.play_best_anim(_anim, ["sentinel", "idle"])

	_update_quest_arrow()
	_update_nearby_npc_and_boss()

func _find_nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node.get("is_dead"):
			continue
		var d := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
		if d < best_d:
			best_d = d
			best = node
	return best

func _fire_weapon(dir: Vector3, wstats: Dictionary) -> void:
	_shoot_anim_timer = 0.25
	_recoil_z = 0.18
	var crit_chance := float(GameState.call("get_crit_chance")) if GameState.has_method("get_crit_chance") else 0.18
	var crit_bonus := float(GameState.call("get_crit_multiplier")) if GameState.has_method("get_crit_multiplier") else 1.75
	var is_crit := randf() < crit_chance
	var crit_mult := crit_bonus if is_crit else 1.0
	var count := int(wstats["proj_count"])
	var spread := deg_to_rad(float(wstats["spread_deg"]))
	var right_v := Vector3(-dir.z, 0.0, dir.x).normalized()
	var muzzle := global_position + Vector3(0, 1.15, 0) + dir * 1.25 + right_v * 0.42
	var col: Color = wstats["color"]

	WorldEffects.spawn_muzzle_flash(get_parent(), muzzle, col)
	SoundFX.play(str(wstats.get("sfx", "laser")), -8.0)
	camera_shake = max(camera_shake, 0.16 if is_crit else (0.08 if count == 1 else 0.13))

	if count == 2:
		for side in [-0.24, 0.24]:
			var off_dir := dir.rotated(Vector3.UP, side * 0.08)
			_spawn_projectile(muzzle + right_v * side, off_dir, wstats, crit_mult, is_crit)
	else:
		for i in count:
			var angle_off := 0.0
			if count > 1:
				angle_off = lerpf(-spread * 0.5, spread * 0.5, float(i) / float(count - 1))
			var shot_dir := dir.rotated(Vector3.UP, angle_off)
			_spawn_projectile(muzzle, shot_dir, wstats, crit_mult, is_crit)

func _spawn_projectile(pos: Vector3, dir: Vector3, wstats: Dictionary, dmg_mult: float = 1.0, is_crit: bool = false) -> void:
	var p := Projectile.new()
	p.setup(
		pos,
		dir,
		float(wstats["proj_speed"]),
		float(wstats["damage"]) * dmg_mult,
		float(wstats["range"]),
		true,
		wstats["color"],
		bool(wstats["pierce"]),
		float(wstats["aoe_radius"]),
		float(wstats["proj_scale"]),
		self,
		is_crit
	)
	get_parent().add_child(p)

func on_hit_enemy() -> void:
	var nova_chg_mult := float(GameState.call("get_nova_charge_multiplier")) if GameState.has_method("get_nova_charge_multiplier") else 1.0
	special_charge = min(100.0, special_charge + 9.5 * nova_chg_mult)

func take_damage(amount: float) -> void:
	if _invuln_time > 0.0 or current_zone == "hub":
		return
	_invuln_time = 0.22
	SoundFX.play("hit", -6.0)
	camera_shake = max(camera_shake, 0.25)
	WorldEffects.spawn_damage_number(get_parent(), global_position, int(round(amount)), false, false)
	var dead := GameState.take_damage(amount)
	if dead:
		_on_defeated()

func _on_defeated() -> void:
	WorldEffects.spawn_explosion(get_parent(), global_position + Vector3(0, 0.8, 0), Color(0.25, 0.88, 1.0), 1.4)
	SoundFX.play("explosion", -5.0)
	get_tree().call_group("game_world_controller", "on_player_defeated")
	GameState.toast_message.emit("تم إصلاح درعك وإعادتك إلى مدينة الآليين!", Color(1.0, 0.55, 0.25))
	respawn_to_hub()

func respawn_to_hub() -> void:
	global_position = Vector3(0.0, 0.0, 10.0)
	velocity = Vector3.ZERO
	_dash_time = 0.0
	_invuln_time = 1.2
	GameState.restore_full_hp()
	current_zone = "hub"

func _update_quest_arrow() -> void:
	var info := GameState.get_quest_target_position(hub_npc_pos)
	if not info["active"]:
		_quest_arrow.visible = false
		return
	var target: Vector3 = info["pos"]
	var diff := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if diff.length() < 4.5:
		_quest_arrow.visible = false
		return
	_quest_arrow.visible = true
	_quest_arrow.rotation.y = atan2(-diff.x, -diff.z)

func _update_nearby_npc_and_boss() -> void:
	var best_npc: HubNPC = null
	var best_d := 4.4
	for node in get_tree().get_nodes_in_group("hub_npcs"):
		var npc := node as HubNPC
		if npc:
			var d := Vector2(npc.global_position.x - global_position.x, npc.global_position.z - global_position.z).length()
			if d < best_d:
				best_d = d
				best_npc = npc
	if best_npc != nearest_npc:
		nearest_npc = best_npc
		nearby_npc_changed.emit(nearest_npc)

	var near_boss: Node3D = null
	var boss_d := 26.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and not node.get("is_dead") and bool(node.get("is_boss")):
			var d := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
			if d < boss_d:
				boss_d = d
				near_boss = node
	active_boss_changed.emit(near_boss)
