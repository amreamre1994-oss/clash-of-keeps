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
	_mesh_holder = MechaMeshFactory.build_loot_mesh(item_type, pickup_color, is_boss_relic)
	add_child(_mesh_holder)

	if is_boss_relic:
		var mat_info: Dictionary = GameData.MATERIALS.get(material_id, {})
		var lbl := Label3D.new()
		lbl.text = mat_info.get("name_ar", "")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 42
		lbl.outline_size = 8
		lbl.modulate = pickup_color.lightened(0.25)
		lbl.position = Vector3(0, 1.65, 0)
		add_child(lbl)

func _process(delta: float) -> void:
	if _collected:
		return
	_age += delta

	# Pop physics
	if position.y > 0.1 or _pop_vel.y > 0.0:
		position += _pop_vel * delta
		_pop_vel.y -= 16.0 * delta
		if position.y <= 0.08:
			position.y = 0.08
			_pop_vel = Vector3.ZERO

	# Spin & bob
	if is_instance_valid(_mesh_holder):
		_mesh_holder.rotation.y += delta * 2.4
		_mesh_holder.position.y = sin(_age * 3.5) * 0.12

	# Magnetic pull & collection by player
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and _age > 0.35:
		var diff := player.global_position - global_position
		diff.y = 0.0
		var dist := diff.length()
		var magnet_range := 5.5 if is_boss_relic else 4.2
		if dist < magnet_range and dist > 0.05:
			var pull_speed := lerpf(7.0, 18.0, 1.0 - dist / magnet_range)
			global_position += diff.normalized() * pull_speed * delta
		if dist < 1.35:
			collect()

	# Despawn regular drops after 50s (never despawn boss relics!)
	if not is_boss_relic and _age > 50.0:
		queue_free()

func collect() -> void:
	if _collected:
		return
	_collected = true
	SoundFX.play("loot", -5.0)
	match item_type:
		"scrap":
			GameState.add_scrap(amount)
			GameState.toast_message.emit("+%d خردة" % amount, pickup_color)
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
