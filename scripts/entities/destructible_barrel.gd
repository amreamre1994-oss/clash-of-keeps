class_name EnergyBarrel
extends StaticBody3D

const RESPAWN_TIME := 25.0
const BLAST_RADIUS := 6.2

var _exploded: bool = false
var _respawn_timer: float = 0.0
var _visual: Node3D
var _ring: MeshInstance3D
var _shadow: MeshInstance3D
var _cs: CollisionShape3D

func _ready() -> void:
	add_to_group("destructibles")
	collision_layer = 1 | 4
	collision_mask = 0

	_cs = CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.65
	cyl.height = 1.5
	_cs.shape = cyl
	_cs.position = Vector3(0, 0.75, 0)
	add_child(_cs)

	_shadow = AssetLibrary.add_contact_shadow(self, 0.95)
	_ring = AssetLibrary.make_textured_ring(1.05, Color(1.0, 0.36, 0.12), 0.72)
	_ring.position = Vector3(0, 0.06, 0)
	add_child(_ring)

	var barrel_palette := {
		"main": {"color": Color(0.98, 0.32, 0.12)},
		"light": {"color": Color(1.0, 0.82, 0.18), "emission": Color(1.0, 0.62, 0.10), "energy": 0.85}
	}
	_visual = AssetLibrary.spawn_prop(
		"res://assets/models/loot/energy_tank.glb",
		1.45,
		1.0,
		0.0,
		Color(1.0, 0.42, 0.18),
		0.35,
		barrel_palette,
		0.18
	)
	add_child(_visual)

func take_damage(_amount: float, attacker: Node = null, _is_crit: bool = false) -> void:
	if _exploded:
		return
	_exploded = true
	_respawn_timer = RESPAWN_TIME
	_set_barrel_active(false)

	var parent_n := get_parent()
	if is_instance_valid(parent_n):
		WorldEffects.spawn_explosion(parent_n, global_position + Vector3(0, 0.8, 0), Color(1.0, 0.45, 0.12), 2.1)
		WorldEffects.spawn_nova_ring(parent_n, global_position, BLAST_RADIUS, Color(1.0, 0.38, 0.12))
	SoundFX.play("explosion", -4.0)

	var blast_dmg := 75.0 + float(GameState.level) * 12.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and not bool(node.get("is_dead")) and node.has_method("take_damage"):
			var d := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
			if d <= BLAST_RADIUS:
				node.take_damage(blast_dmg, attacker, true)

	for node in get_tree().get_nodes_in_group("destructibles"):
		if is_instance_valid(node) and node != self and node.has_method("take_damage"):
			var d2 := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z).length()
			if d2 <= 5.5:
				node.take_damage(blast_dmg, attacker, false)

	if is_instance_valid(parent_n):
		var drop := LootPickup.new()
		drop.setup_scrap(global_position, randi_range(10, 18))
		parent_n.add_child(drop)

func _process(delta: float) -> void:
	if _exploded:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_exploded = false
			_set_barrel_active(true)
			if is_instance_valid(get_parent()):
				WorldEffects.spawn_hit_spark(get_parent(), global_position + Vector3(0, 0.7, 0), Color(1.0, 0.55, 0.15))

func _set_barrel_active(active: bool) -> void:
	if is_instance_valid(_visual):
		_visual.visible = active
	if is_instance_valid(_ring):
		_ring.visible = active
	if is_instance_valid(_shadow):
		_shadow.visible = active
	if is_instance_valid(_cs):
		_cs.set_deferred("disabled", not active)
