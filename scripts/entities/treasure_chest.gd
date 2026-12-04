class_name TreasureChest
extends Node3D

const RESPAWN_TIME := 60.0

var scrap_reward: int = 75
var material_id: String = "energy_cell"

var _opened: bool = false
var _respawn_timer: float = 0.0
var _time: float = 0.0
var _visual: Node3D
var _ring: MeshInstance3D
var _shadow: MeshInstance3D
var _lbl: Label3D

func setup(p_pos: Vector3, p_scrap: int = 75, p_mat: String = "energy_cell") -> void:
	position = p_pos
	scrap_reward = p_scrap
	material_id = p_mat

func _ready() -> void:
	add_to_group("chests")
	_shadow = AssetLibrary.add_contact_shadow(self, 1.05)
	_ring = AssetLibrary.make_textured_ring(1.45, Color(1.0, 0.84, 0.18), 0.82)
	_ring.position = Vector3(0, 0.06, 0)
	add_child(_ring)

	_visual = AssetLibrary.spawn_prop(
		"res://assets/models/arena/chest_gold.glb",
		1.25,
		1.0,
		0.0,
		Color(1.0, 0.92, 0.55),
		0.15,
		{},
		0.22
	)
	add_child(_visual)

	_lbl = Label3D.new()
	_lbl.text = "كنز"
	_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl.font_size = 46
	_lbl.pixel_size = 0.007
	_lbl.outline_size = 10
	_lbl.modulate = Color(1.0, 0.88, 0.24)
	_lbl.position = Vector3(0, 1.95, 0)
	add_child(_lbl)

func _process(delta: float) -> void:
	_time += delta
	if _opened:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_opened = false
			_set_chest_active(true)
		return

	if is_instance_valid(_ring):
		var sc := 1.0 + sin(_time * 3.5) * 0.08
		_ring.scale = Vector3(sc, 1.0, sc)

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if is_instance_valid(player):
		var d := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
		if d <= 2.4:
			_open_chest()

func _open_chest() -> void:
	if _opened:
		return
	_opened = true
	_respawn_timer = RESPAWN_TIME
	_set_chest_active(false)

	GameState.add_scrap(scrap_reward)
	if not material_id.is_empty():
		GameState.add_material(material_id, 1)
	GameState.heal(25.0)
	SoundFX.play("quest_complete", -5.0)
	if is_instance_valid(get_parent()):
		WorldEffects.spawn_nova_ring(get_parent(), global_position, 3.6, Color(1.0, 0.86, 0.22))
		WorldEffects.spawn_damage_number(get_parent(), global_position, scrap_reward, true, false)
	GameState.toast_message.emit("فتحت صندوق كنز! +%d خردة" % scrap_reward, Color(1.0, 0.86, 0.24))

func _set_chest_active(active: bool) -> void:
	if is_instance_valid(_visual):
		_visual.visible = active
	if is_instance_valid(_ring):
		_ring.visible = active
	if is_instance_valid(_shadow):
		_shadow.visible = active
	if is_instance_valid(_lbl):
		_lbl.visible = active
