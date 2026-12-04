class_name HubNPC
extends Node3D

var npc_role: String = "quest_commander"
var display_name_ar: String = "القائد راشد"
var action_hint_ar: String = "المهام"

var _mesh: Node3D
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
	_mesh = MechaMeshFactory.build_npc_mesh(npc_role)
	add_child(_mesh)

	# Glowing hollow interaction ring on floor
	_ring = MeshInstance3D.new()
	_ring.mesh = MechaMeshFactory.make_ring_mesh(2.35, 2.65, 28)
	_ring.scale.y = 0.2
	var ring_col := Color(0.25, 0.85, 1.0)
	if npc_role == "weapon_forge":
		ring_col = Color(1.0, 0.55, 0.18)
	elif npc_role == "med_bay":
		ring_col = Color(0.25, 0.95, 0.55)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.65)
	rm.emission_enabled = true
	rm.emission = ring_col
	rm.emission_energy_multiplier = 1.5
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = rm
	_ring.position = Vector3(0, 0.06, 0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	var name_lbl := Label3D.new()
	name_lbl.text = display_name_ar
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_lbl.font_size = 56
	name_lbl.pixel_size = 0.0072
	name_lbl.outline_size = 12
	name_lbl.modulate = Color(1.0, 1.0, 1.0)
	name_lbl.position = Vector3(0, 2.55, 0)
	add_child(name_lbl)

	_badge_label = Label3D.new()
	_badge_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge_label.font_size = 64
	_badge_label.outline_size = 12
	_badge_label.position = Vector3(0, 3.25, 0)
	add_child(_badge_label)

	GameState.quest_updated.connect(_refresh_badge)
	GameState.stats_changed.connect(_refresh_badge)
	_refresh_badge()

func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_badge_label):
		_badge_label.position.y = 3.22 + sin(_time * 3.2) * 0.14
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var look_pos := Vector3(player.global_position.x, global_position.y, player.global_position.z)
		if look_pos.distance_to(global_position) < 9.0 and look_pos.distance_to(global_position) > 0.3:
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
