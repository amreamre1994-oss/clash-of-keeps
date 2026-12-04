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
			var commander_palette := {
				"main": {"color": Color(0.88, 0.91, 0.96)},
				"accent": {"color": Color(0.98, 0.76, 0.16)},
				"accent_dark": {"color": Color(0.78, 0.54, 0.10)},
				"black": {"color": Color(0.16, 0.24, 0.36)},
				"blade": {"color": Color(0.20, 0.90, 1.0), "emission": Color(0.20, 0.90, 1.0), "energy": 0.75},
				"blade_edge": {"color": Color(0.70, 0.98, 1.0), "emission": Color(0.55, 0.96, 1.0), "energy": 0.90},
				"material": {"color": Color(0.20, 0.92, 1.0), "emission": Color(0.20, 0.92, 1.0), "energy": 0.70}
			}
			var loaded := AssetLibrary.spawn_character_model(
				"res://assets/models/characters/npc_cyber.glb",
				Vector3(1.55, 1.48, 1.55),
				180.0,
				commander_palette,
				Color.WHITE,
				0.0,
				[],
				0.20
			)
			_mesh = loaded["root"]
			_anim = loaded["anim"]
			add_child(_mesh)
			AssetLibrary.play_best_anim(_anim, ["idle_sword", "idle_neutral"])
			var comp := AssetLibrary.spawn_prop("res://assets/models/scifi/computer_large.glb", 1.80, 1.0, 210.0)
			comp.position = Vector3(-1.65, 0, -0.45)
			add_child(comp)
			AssetLibrary.add_contact_shadow(comp, 1.1)
		"weapon_forge":
			ring_col = Color(1.0, 0.58, 0.16)
			var loaded := AssetLibrary.spawn_character_model(
				"res://assets/models/characters/npc_forge.glb",
				Vector3(1.08, 1.08, 1.08),
				180.0,
				{},
				Color(1.0, 0.90, 0.76),
				0.16,
				["badge_shield", "rectangle_shield", "spike_shield", "1h_sword_offhand"],
				0.20
			)
			_mesh = loaded["root"]
			_anim = loaded["anim"]
			add_child(_mesh)
			AssetLibrary.play_best_anim(_anim, ["idle"])
			var box := AssetLibrary.spawn_prop("res://assets/models/loot/boss_lootbox.glb", 1.05, 1.0, -30.0)
			box.position = Vector3(1.55, 0, 0.25)
			add_child(box)
			AssetLibrary.add_contact_shadow(box, 0.85)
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
			var heart := AssetLibrary.spawn_prop("res://assets/models/loot/heal_heart.glb", 0.72, 1.0, 0.0)
			heart.position = Vector3(0, 1.25, 0)
			heart.name = "FloatingHeart"
			add_child(heart)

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
