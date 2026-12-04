class_name LootPickup
extends Node3D

var item_type: String = "scrap" # "scrap", "material", "heal"
var material_id: String = ""
var amount: int = 1
var pickup_color: Color = Color(1.0, 0.85, 0.2)
var is_boss_relic: bool = false

var _mesh_holder: Node3D
var _age: float = 0.0
var _pop_vel: Vector3 = Vector3.ZERO
var _collected: bool = false

func setup_scrap(pos: Vector3, scrap_amount: int) -> void:
	position = pos + Vector3(0, 0.25, 0)
	item_type = "scrap"
	amount = scrap_amount
	pickup_color = Color(1.0, 0.82, 0.2)
	is_boss_relic = false
	_set_random_pop()

func setup_material(pos: Vector3, mat_id: String, count: int = 1) -> void:
	position = pos + Vector3(0, 0.25, 0)
	item_type = "material"
	material_id = mat_id
	amount = count
	var info: Dictionary = GameData.MATERIALS.get(mat_id, {})
	pickup_color = info.get("color", Color(0.25, 0.9, 1.0))
	is_boss_relic = bool(info.get("is_relic", false))
	_set_random_pop()

func setup_heal(pos: Vector3, heal_amount: int) -> void:
	position = pos + Vector3(0, 0.25, 0)
	item_type = "heal"
	amount = heal_amount
	pickup_color = Color(0.28, 0.96, 0.45)
	is_boss_relic = false
	_set_random_pop()

func _set_random_pop() -> void:
	var ang := randf() * TAU
	var spd := randf_range(2.2, 4.4)
	_pop_vel = Vector3(cos(ang) * spd, randf_range(4.2, 6.0), sin(ang) * spd)

func _ready() -> void:
	add_to_group("pickups")
	AssetLibrary.add_contact_shadow(self, 0.75 if is_boss_relic else 0.52)

	var model_path := "res://assets/models/loot/scrap_gear.glb"
	var h := 0.58
	if item_type == "heal":
		model_path = "res://assets/models/loot/heal_heart.glb"
		h = 0.62
	elif is_boss_relic:
		model_path = "res://assets/models/arena/chest_gold.glb"
		h = 0.95
	elif material_id == "energy_cell":
		model_path = "res://assets/models/loot/energy_tank.glb"
		h = 0.72
	elif item_type == "material":
		model_path = "res://assets/models/loot/chip_board.glb"
		h = 0.64

	var loaded := AssetLibrary.spawn_normalized_model(model_path, h, 0.0, pickup_color, 0.22 if is_boss_relic else 0.15)
	_mesh_holder = loaded["root"]
	_mesh_holder.position.y = 0.25
	add_child(_mesh_holder)

	var ring := AssetLibrary.make_textured_ring(0.95 if is_boss_relic else 0.58, pickup_color, 0.75)
	ring.position.y = 0.06
	add_child(ring)

	if is_boss_relic:
		# Tall glowing golden relic beacon beam
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 0.26
		cm.height = 5.5
		cm.radial_segments = 12
		beam.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.albedo_color = Color(pickup_color.r, pickup_color.g, pickup_color.b, 0.45)
		beam.material_override = bm
		beam.position = Vector3(0, 2.8, 0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)

		var mat_info: Dictionary = GameData.MATERIALS.get(material_id, {})
		var lbl := Label3D.new()
		lbl.text = mat_info.get("name_ar", "")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 46
		lbl.pixel_size = 0.007
		lbl.outline_size = 10
		lbl.modulate = pickup_color.lightened(0.25)
		lbl.position = Vector3(0, 1.85, 0)
		add_child(lbl)

func _process(delta: float) -> void:
	if _collected:
		return
	_age += delta

	# Pop physics
	if position.y > 0.05 or _pop_vel.y > 0.0:
		position += _pop_vel * delta
		_pop_vel.y -= 16.0 * delta
		if position.y <= 0.04:
			position.y = 0.04
			_pop_vel = Vector3.ZERO

	# Spin & bob
	if is_instance_valid(_mesh_holder):
		_mesh_holder.rotation.y += delta * 2.2
		_mesh_holder.position.y = 0.24 + sin(_age * 3.5) * 0.12

	# Magnetic pull & collection by player
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and _age > 0.35:
		var diff := player.global_position - global_position
		diff.y = 0.0
		var dist := diff.length()
		var bonus_mag := float(GameState.call("get_magnet_bonus_radius")) if GameState.has_method("get_magnet_bonus_radius") else 0.0
		var magnet_range := (5.5 if is_boss_relic else 4.2) + bonus_mag
		if dist < magnet_range and dist > 0.05:
			var pull_speed := lerpf(7.0, 18.0, 1.0 - dist / magnet_range)
			global_position += diff.normalized() * pull_speed * delta
		if dist < 1.35:
			collect()

	if not is_boss_relic and _age > 50.0:
		queue_free()

func collect() -> void:
	if _collected:
		return
	_collected = true
	SoundFX.play("loot", -5.0)
	match item_type:
		"scrap":
			var scrap_mult := float(GameState.call("get_scrap_bonus_multiplier")) if GameState.has_method("get_scrap_bonus_multiplier") else 1.0
			var final_scrap := int(roundf(float(amount) * scrap_mult))
			GameState.add_scrap(final_scrap)
			GameState.toast_message.emit("+%d خردة" % final_scrap, pickup_color)
		"material":
			GameState.add_material(material_id, amount)
			var mat_info: Dictionary = GameData.MATERIALS.get(material_id, {})
			var mname: String = mat_info.get("name_ar", material_id)
			var prefix := "غنيمة زعيم! " if is_boss_relic else ""
			GameState.toast_message.emit("%s+%d %s" % [prefix, amount, mname], pickup_color)
		"heal":
			GameState.heal(float(amount))
			WorldEffects.spawn_damage_number(get_parent(), global_position, amount, false, true)
	queue_free()
