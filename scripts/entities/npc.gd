class_name HubNPC
extends Node3D

var npc_role: String = "quest_commander"
var display_name_ar: String = "القائد راشد"
var action_hint_ar: String = "المهام"

var _mesh: Node3D
var _anim: AnimationPlayer
var _badge_label: Label3D
var _ring: MeshInstance3D
var _time: float = 0.0

func setup(role: String, pos: Vector3) -> void:
	npc_role = role
	position = pos
	match role:
		"quest_commander":
			display_name_ar = "القائد راشد"
			action_hint_ar = "المهام والأوامر"
		"weapon_forge":
			display_name_ar = "الحداد طارق"
			action_hint_ar = "مصنع وتطوير الأسلحة"
		"med_bay":
			display_name_ar = "منصة الصيانة"
			action_hint_ar = "شحن الدرع بالكامل"

func _ready() -> void:
	add_to_group("hub_npcs")
	AssetLibrary.add_contact_shadow(self, 1.35)

	var ring_col := Color(0.25, 0.88, 1.0)
	match npc_role:
		"quest_commander":
			var loaded := AssetLibrary.spawn_character_model(
				"res://assets/models/characters/npc_commander_vanguard.glb",
				Vector3.ONE * 0.145,
				180.0,
				{},
				Color.WHITE,
				0.0,
				[],
				0.28,
				Color(0.55, 0.90, 1.0),
				0.25
			)
			_mesh = loaded["root"]
			_anim = loaded["anim"]
			_mesh.rotation.y = PI
			add_child(_mesh)
			AssetLibrary.play_best_anim(_anim, ["sentinel", "idle"])
			var comp := AssetLibrary.spawn_prop("res://assets/models/scifi/computer_large.glb", 1.80, 1.0, 210.0)
			comp.position = Vector3(-1.85, 0, -0.45)
			add_child(comp)
			AssetLibrary.add_contact_shadow(comp, 1.1)
		"weapon_forge":
			ring_col = Color(1.0, 0.58, 0.16)
			var loaded := AssetLibrary.spawn_character_model(
				"res://assets/models/characters/npc_forge_aether.glb",
				Vector3.ONE * 0.145,
				180.0,
				{},
				Color(1.0, 0.88, 0.72),
				0.20,
				[],
				0.34,
				Color(1.0, 0.78, 0.38),
				0.35
			)
			_mesh = loaded["root"]
			_anim = loaded["anim"]
			_mesh.rotation.y = deg_to_rad(135.0)
			add_child(_mesh)
			AssetLibrary.play_best_anim(_anim, ["sentinel", "idle"])

			var ped := Node3D.new()
			ped.position = Vector3(-2.15, 0.0, -1.65)
			add_child(ped)
			var ped_ring := AssetLibrary.make_textured_ring(0.95, ring_col, 0.85)
			ped_ring.position.y = 0.06
			ped.add_child(ped_ring)
			var ped_base := MechaMeshFactory.add_cyl(
				ped, 0.68, 0.84, 0.42, Vector3(0.0, 0.21, 0.0),
				MechaMeshFactory.mat(Color(0.16, 0.19, 0.26), Color.BLACK, 0.0, 0.45, 0.6), 8
			)
			ped_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var ped_plate := MechaMeshFactory.add_cyl(
				ped, 0.56, 0.56, 0.08, Vector3(0.0, 0.44, 0.0),
				MechaMeshFactory.mat(Color(1.0, 0.62, 0.14), Color(1.0, 0.52, 0.10), 1.4, 0.2, 0.0), 8
			)
			ped_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var holo_palette := {
				"main": {"color": Color(1.0, 0.56, 0.14), "emission": Color(1.0, 0.52, 0.10), "energy": 0.95},
				"white": {"color": Color(1.0, 0.90, 0.64), "emission": Color(1.0, 0.78, 0.28), "energy": 0.55},
				"grey": {"color": Color(0.28, 0.32, 0.40)},
				"black": {"color": Color(0.12, 0.14, 0.20)}
			}
			var holo_wpn := AssetLibrary.spawn_prop_exact(
				"res://assets/models/weapons/weapon_hypernova.glb",
				Vector3.ONE * 0.82,
				0.0,
				Color.WHITE,
				0.0,
				holo_palette,
				0.45
			)
			holo_wpn.position = Vector3(0.0, 1.05, 0.0)
			holo_wpn.name = "HoloWeapon"
			if holo_wpn.get_child_count() > 0:
				(holo_wpn.get_child(0) as Node3D).rotation_degrees = Vector3(0.0, 0.0, 14.0)
			ped.add_child(holo_wpn)

			var forge_sparks := CPUParticles3D.new()
			forge_sparks.emitting = true
			forge_sparks.amount = 10
			forge_sparks.lifetime = 0.85
			var fqm := QuadMesh.new()
			fqm.size = Vector2(0.16, 0.16)
			var fmat := StandardMaterial3D.new()
			fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			fmat.albedo_texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
			fmat.albedo_color = Color(1.0, 0.62, 0.16, 0.88)
			fmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			fmat.billboard_keep_scale = true
			fqm.material = fmat
			forge_sparks.mesh = fqm
			forge_sparks.position = Vector3(0.0, 0.50, 0.0)
			forge_sparks.direction = Vector3(0, 1, 0)
			forge_sparks.spread = 35.0
			forge_sparks.initial_velocity_min = 0.8
			forge_sparks.initial_velocity_max = 1.6
			forge_sparks.gravity = Vector3.ZERO
			ped.add_child(forge_sparks)
		"med_bay":
			ring_col = Color(0.25, 0.96, 0.55)
			var med_palette := {
				"orange": {"color": Color(0.22, 0.95, 0.56), "emission": Color(0.20, 0.90, 0.50), "energy": 0.45},
				"grey": {"color": Color(0.46, 0.52, 0.60)},
				"lightgrey": {"color": Color(0.76, 0.82, 0.88)},
				"black": {"color": Color(0.24, 0.28, 0.36)}
			}
			_mesh = AssetLibrary.spawn_prop_exact(
				"res://assets/models/scifi/turret_teleporter.glb",
				Vector3(2.0, 1.9, 2.0),
				0.0,
				Color.WHITE,
				0.0,
				med_palette,
				0.14
			)
			add_child(_mesh)
			var glow := AssetLibrary.make_ground_glow(2.2, ring_col, 0.28)
			add_child(glow)
			var scan_ring := AssetLibrary.make_textured_ring(1.35, ring_col, 0.80)
			scan_ring.position = Vector3(0.0, 0.65, 0.0)
			scan_ring.name = "ScannerRing"
			add_child(scan_ring)
			var heart := AssetLibrary.spawn_prop("res://assets/models/loot/heal_heart.glb", 0.72, 1.0, 0.0)
			heart.position = Vector3(0, 1.25, 0)
			heart.name = "FloatingHeart"
			add_child(heart)
			var med_parts := CPUParticles3D.new()
			med_parts.emitting = true
			med_parts.amount = 8
			med_parts.lifetime = 1.1
			var mqm := QuadMesh.new()
			mqm.size = Vector2(0.18, 0.18)
			var mmat := StandardMaterial3D.new()
			mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mmat.albedo_texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
			mmat.albedo_color = Color(0.30, 1.0, 0.58, 0.80)
			mmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mmat.billboard_keep_scale = true
			mqm.material = mmat
			med_parts.mesh = mqm
			med_parts.position = Vector3(0, 0.2, 0)
			med_parts.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			med_parts.emission_ring_radius = 1.15
			med_parts.emission_ring_inner_radius = 0.75
			med_parts.emission_ring_height = 0.1
			med_parts.direction = Vector3(0, 1, 0)
			med_parts.spread = 10.0
			med_parts.initial_velocity_min = 0.8
			med_parts.initial_velocity_max = 1.4
			med_parts.gravity = Vector3.ZERO
			add_child(med_parts)

	# Glowing textured interaction floor ring
	_ring = AssetLibrary.make_textured_ring(2.35, ring_col, 0.78)
	_ring.position = Vector3(0, 0.06, 0)
	add_child(_ring)

	var name_lbl := Label3D.new()
	name_lbl.text = display_name_ar
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_lbl.font_size = 56
	name_lbl.pixel_size = 0.0072
	name_lbl.outline_size = 12
	name_lbl.modulate = Color(1.0, 1.0, 1.0)
	name_lbl.position = Vector3(0, 2.75, 0)
	add_child(name_lbl)

	_badge_label = Label3D.new()
	_badge_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge_label.font_size = 68
	_badge_label.pixel_size = 0.0075
	_badge_label.outline_size = 14
	_badge_label.position = Vector3(0, 3.45, 0)
	add_child(_badge_label)

	GameState.quest_updated.connect(_refresh_badge)
	GameState.stats_changed.connect(_refresh_badge)
	_refresh_badge()

func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_badge_label):
		_badge_label.position.y = 3.45 + sin(_time * 3.2) * 0.14
	var heart := get_node_or_null("FloatingHeart") as Node3D
	if heart:
		heart.rotation.y += delta * 2.0
		heart.position.y = 1.35 + sin(_time * 2.8) * 0.12
	var scan_ring := get_node_or_null("ScannerRing") as Node3D
	if scan_ring:
		scan_ring.position.y = 0.72 + sin(_time * 2.4) * 0.48
		scan_ring.rotation.y -= delta * 1.4
	var holo_wpn := find_child("HoloWeapon", true, false) as Node3D
	if holo_wpn:
		holo_wpn.rotation.y += delta * 1.8
		holo_wpn.position.y = 1.05 + sin(_time * 2.5) * 0.12

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and is_instance_valid(_mesh) and npc_role != "med_bay":
		var look_pos := Vector3(player.global_position.x, global_position.y, player.global_position.z)
		var d := look_pos.distance_to(global_position)
		if d < 10.0 and d > 0.3:
			_mesh.look_at(look_pos, Vector3.UP)

func _refresh_badge() -> void:
	if not is_instance_valid(_badge_label):
		return
	if npc_role == "quest_commander":
		if GameState.is_quest_ready_to_turn_in():
			_badge_label.text = "؟"
			_badge_label.modulate = Color(0.32, 1.0, 0.45)
		elif GameState.active_quest_id.is_empty() and GameState.get_available_quests().size() > 0:
			_badge_label.text = "!"
			_badge_label.modulate = Color(1.0, 0.85, 0.15)
		else:
			_badge_label.text = "★"
			_badge_label.modulate = Color(0.30, 0.88, 1.0)
	elif npc_role == "weapon_forge":
		var can_craft := false
		for wid in GameData.WEAPON_ORDER:
			if GameState.can_unlock_weapon(wid):
				can_craft = true
				break
		_badge_label.text = "⚒"
		_badge_label.modulate = Color(1.0, 0.72, 0.18) if can_craft else Color(0.95, 0.55, 0.25)
	else:
		_badge_label.text = "+"
		_badge_label.modulate = Color(0.28, 1.0, 0.55)
