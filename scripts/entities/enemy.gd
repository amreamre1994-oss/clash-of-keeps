class_name EnemyBot
extends CharacterBody3D

signal defeated(enemy_id: String, is_boss: bool, anchor_pos: Vector3)

const ENEMY_MODEL_CONFIG := {
	"scout_bot": {
		"path": "res://assets/models/enemies/scout_bot.glb",
		"scale": Vector3(2.15, 2.15, 2.15),
		"bar_h": 2.25,
		"coll_r": 0.65,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {
			"main": {"color": Color(0.92, 0.16, 0.16)},
			"main2": {"color": Color(0.72, 0.20, 0.24)},
			"edge": {"color": Color(0.84, 0.86, 0.90)},
			"dark": {"color": Color(0.15, 0.17, 0.24)},
			"grey": {"color": Color(0.32, 0.36, 0.42)},
			"lightgrey": {"color": Color(0.66, 0.70, 0.76)},
			"eye": {"color": Color(1.0, 0.85, 0.18), "emission": Color(1.0, 0.78, 0.12), "energy": 0.85}
		}
	},
	"hover_drone": {
		"path": "res://assets/models/enemies/hover_drone.glb",
		"scale": Vector3(1.90, 1.90, 1.90),
		"bar_h": 2.15,
		"coll_r": 0.60,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {
			"material.001": {"color": Color(0.14, 0.74, 0.96)},
			"material.002": {"color": Color(0.22, 0.44, 0.68)},
			"material.004": {"color": Color(0.84, 0.90, 0.96)},
			"material.003": {"color": Color(0.14, 0.18, 0.26)},
			"material": {"color": Color(1.0, 0.88, 0.20), "emission": Color(1.0, 0.85, 0.15), "energy": 0.85},
			"main": {"color": Color(0.14, 0.74, 0.96)},
			"main2": {"color": Color(0.22, 0.44, 0.68)},
			"edge": {"color": Color(0.84, 0.90, 0.96)},
			"grey": {"color": Color(0.28, 0.34, 0.42)},
			"lightgrey": {"color": Color(0.68, 0.76, 0.84)}
		}
	},
	"sniper_bot": {
		"path": "res://assets/models/enemies/sniper_bot.glb",
		"scale": Vector3(2.30, 2.30, 2.30),
		"bar_h": 2.35,
		"coll_r": 0.65,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {
			"main": {"color": Color(0.96, 0.44, 0.10)},
			"main2": {"color": Color(0.68, 0.28, 0.12)},
			"edge": {"color": Color(0.88, 0.86, 0.80)},
			"dark": {"color": Color(0.15, 0.17, 0.22)},
			"eye": {"color": Color(1.0, 0.22, 0.18), "emission": Color(1.0, 0.20, 0.15), "energy": 0.85}
		}
	},
	"charger_bot": {
		"path": "res://assets/models/enemies/charger_bot.glb",
		"scale": Vector3(2.05, 2.05, 2.05),
		"bar_h": 2.25,
		"coll_r": 0.76,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {
			"main": {"color": Color(0.56, 0.18, 0.94)},
			"main2": {"color": Color(0.40, 0.20, 0.74)},
			"edge": {"color": Color(0.88, 0.78, 0.98)},
			"dark": {"color": Color(0.14, 0.14, 0.22)},
			"eye": {"color": Color(1.0, 0.65, 0.12), "emission": Color(1.0, 0.60, 0.10), "energy": 0.85}
		}
	},
	"heavy_gunner": {
		"path": "res://assets/models/enemies/heavy_gunner.glb",
		"scale": Vector3(2.05, 2.05, 2.05),
		"bar_h": 2.65,
		"coll_r": 0.82,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {
			"orange": {"color": Color(0.92, 0.26, 0.14)},
			"main": {"color": Color(0.92, 0.26, 0.14)},
			"main2": {"color": Color(0.68, 0.22, 0.14)},
			"grey": {"color": Color(0.28, 0.30, 0.36)},
			"lightgrey": {"color": Color(0.62, 0.66, 0.72)},
			"edge": {"color": Color(0.86, 0.84, 0.82)},
			"dark": {"color": Color(0.14, 0.16, 0.22)},
			"lightgreen": {"color": Color(0.45, 1.0, 0.22), "emission": Color(0.40, 1.0, 0.20), "energy": 0.75},
			"eye": {"color": Color(1.0, 0.82, 0.16), "emission": Color(1.0, 0.80, 0.15), "energy": 0.85}
		}
	},
	"core_guard": {
		"path": "res://assets/models/enemies/core_guard.glb",
		"scale": Vector3(0.60, 0.60, 0.60),
		"bar_h": 3.20,
		"coll_r": 0.85,
		"tint": Color(1.0, 0.88, 0.64),
		"str": 0.22,
		"palette": {}
	},
	"boss_sentinel": {
		"path": "res://assets/models/bosses/boss_sentinel_atlas.glb",
		"scale": Vector3(0.22, 0.22, 0.22),
		"bar_h": 4.65,
		"coll_r": 1.30,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {}
	},
	"boss_stalker": {
		"path": "res://assets/models/bosses/boss_stalker_ronin.glb",
		"scale": Vector3(0.24, 0.24, 0.24),
		"bar_h": 4.65,
		"coll_r": 1.25,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {}
	},
	"boss_overlord": {
		"path": "res://assets/models/bosses/boss_overlord_titan.glb",
		"scale": Vector3(0.23, 0.23, 0.23),
		"bar_h": 5.05,
		"coll_r": 1.45,
		"tint": Color.WHITE,
		"str": 0.0,
		"palette": {}
	},
	"boss_archon": {
		"path": "res://assets/models/characters/hero_seraph.glb",
		"scale": Vector3(0.26, 0.26, 0.26),
		"bar_h": 5.45,
		"coll_r": 1.45,
		"tint": Color(1.0, 0.74, 0.18),
		"str": 0.58,
		"palette": {}
	}
}

var enemy_id: String = "scout_bot"
var anchor_pos: Vector3 = Vector3.ZERO
var is_boss: bool = false
var is_dead: bool = false
var wave_mode: bool = false
var display_name_ar: String = "روبوت"

var max_hp: float = 60.0
var hp: float = 60.0
var speed: float = 4.0
var damage: float = 8.0
var fire_cd: float = 1.6
var attack_range: float = 10.5
var aggro_range: float = 16.0
var enemy_color: Color = Color.RED

var _mesh_root: Node3D
var _anim: AnimationPlayer
var _hp_bar_root: Node3D
var _hp_fill: MeshInstance3D
var _telegraph_line: MeshInstance3D
var _slam_ring: MeshInstance3D

var _cd_timer: float = 0.8
var _patrol_target: Vector3 = Vector3.ZERO
var _patrol_timer: float = 0.0
var _sniper_charge: float = 0.0
var _sniper_aim_dir: Vector3 = Vector3.FORWARD
var _charge_windup: float = 0.0
var _charge_burst: float = 0.0
var _charge_dir: Vector3 = Vector3.FORWARD
var _boss_pattern: int = 0
var _archon_enraged: bool = false
var _bob_t: float = 0.0
var _attack_anim_timer: float = 0.0
var _flash_meshes: Array[MeshInstance3D] = []

func setup(p_enemy_id: String, p_anchor: Vector3) -> void:
	enemy_id = p_enemy_id
	anchor_pos = p_anchor
	position = p_anchor
	var info: Dictionary = GameData.ENEMIES.get(enemy_id, GameData.ENEMIES["scout_bot"])
	display_name_ar = info["name_ar"]
	is_boss = bool(info["is_boss"])
	max_hp = float(info["max_hp"])
	hp = max_hp
	speed = float(info["speed"])
	damage = float(info["damage"])
	fire_cd = float(info["fire_cd"])
	attack_range = float(info["range"])
	aggro_range = float(info["aggro_range"])
	enemy_color = info["color"]

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2

	var cfg: Dictionary = ENEMY_MODEL_CONFIG.get(enemy_id, ENEMY_MODEL_CONFIG["scout_bot"])
	var model_h: float = float(cfg["bar_h"])
	var sc := model_h / 2.25
	var coll_r: float = float(cfg.get("coll_r", 0.65))

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = coll_r
	cap.height = model_h
	cs.shape = cap
	cs.position = Vector3(0, model_h * 0.5, 0)
	add_child(cs)

	AssetLibrary.add_contact_shadow(self, 1.35 * sc)
	if enemy_id == "boss_archon":
		var arch_aura := AssetLibrary.make_textured_ring(2.25, Color(1.0, 0.84, 0.20), 0.88)
		arch_aura.position = Vector3(0, 0.06, 0)
		add_child(arch_aura)
	elif is_boss:
		var aura := AssetLibrary.make_textured_ring(2.75, enemy_color, 0.82)
		aura.position = Vector3(0, 0.06, 0)
		add_child(aura)
	elif enemy_id == "charger_bot":
		var charge_aura := AssetLibrary.make_textured_ring(1.25, Color(0.68, 0.25, 1.0), 0.78)
		charge_aura.position = Vector3(0, 0.06, 0)
		add_child(charge_aura)

	var rim_v := 0.55 if enemy_id == "boss_archon" else (0.28 if is_boss else 0.45)
	var rim_c := Color(1.0, 0.86, 0.24) if enemy_id == "boss_archon" else (Color(1.0, 0.96, 0.86) if is_boss else enemy_color.lightened(0.35))
	var spec_v := 0.50 if enemy_id == "boss_archon" else (0.26 if is_boss else 0.46)
	var loaded := AssetLibrary.spawn_character_model(
		cfg["path"],
		cfg["scale"],
		180.0,
		cfg["palette"],
		cfg["tint"],
		float(cfg["str"]),
		[],
		rim_v,
		rim_c,
		spec_v
	)
	_mesh_root = loaded["root"]
	_anim = loaded["anim"]
	_flash_meshes = loaded["meshes"]
	add_child(_mesh_root)
	if enemy_id == "hover_drone":
		var jet := CPUParticles3D.new()
		jet.emitting = true
		jet.amount = 10
		jet.lifetime = 0.28
		var jqm := QuadMesh.new()
		jqm.size = Vector2(0.24, 0.24)
		var jmat := StandardMaterial3D.new()
		jmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		jmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		jmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		jmat.albedo_texture = AssetLibrary.get_tex("res://assets/textures/vfx_glow.png")
		jmat.albedo_color = Color(0.25, 0.90, 1.0, 0.85)
		jmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		jmat.billboard_keep_scale = true
		jqm.material = jmat
		jet.mesh = jqm
		jet.position = Vector3(0.0, 0.35, 0.0)
		jet.direction = Vector3(0, -1, 0)
		jet.spread = 22.0
		jet.initial_velocity_min = 2.5
		jet.initial_velocity_max = 4.5
		jet.gravity = Vector3.ZERO
		_mesh_root.add_child(jet)
	AssetLibrary.play_best_anim(_anim, ["sentinel", "idle"])

	_build_overhead_bar(model_h, sc)
	_build_telegraphs(sc)

	_patrol_target = anchor_pos
	_cd_timer = randf_range(0.5, fire_cd)

func _build_overhead_bar(model_h: float, sc: float) -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0, model_h + 0.45, 0)
	add_child(_hp_bar_root)

	var w := 1.65 * minf(1.65, sc)
	var bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(w, 0.18, 0.06)
	bg.mesh = bgm
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.08, 0.10, 0.14, 0.92)
	bg.material_override = bg_mat
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(bg)

	_hp_fill = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(w - 0.08, 0.13, 0.08)
	_hp_fill.mesh = fm
	var f_mat := StandardMaterial3D.new()
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_mat.albedo_color = Color(1.0, 0.72, 0.15) if is_boss else Color(0.96, 0.25, 0.25)
	_hp_fill.material_override = f_mat
	_hp_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(_hp_fill)
	_hp_bar_root.visible = false

func _build_telegraphs(sc: float) -> void:
	_telegraph_line = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.14, 0.04, 16.0)
	_telegraph_line.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(1.0, 0.2, 0.2, 0.85)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_line.material_override = lmat
	_telegraph_line.visible = false
	_telegraph_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_telegraph_line)

	var slam_r := 4.8 * minf(1.4, sc)
	_slam_ring = AssetLibrary.make_textured_ring(slam_r, Color(1.0, 0.24, 0.18), 0.9)
	_slam_ring.position = Vector3(0, 0.08, 0)
	_slam_ring.visible = false
	add_child(_slam_ring)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_bob_t += delta
	_cd_timer -= delta
	_attack_anim_timer = max(0.0, _attack_anim_timer - delta)

	if is_instance_valid(_hp_bar_root):
		var cam := get_viewport().get_camera_3d()
		if cam:
			_hp_bar_root.look_at(cam.global_position, Vector3.UP)

	var player := get_tree().get_first_node_in_group("player") as Node3D
	var dist_to_player := 999.0
	var dir_to_player := Vector3.FORWARD
	var player_in_hub := false

	if player:
		var diff := player.global_position - global_position
		diff.y = 0.0
		dist_to_player = diff.length()
		if dist_to_player > 0.05:
			dir_to_player = diff / dist_to_player
		player_in_hub = Vector2(player.global_position.x, player.global_position.z).length() < 26.5

	var info: Dictionary = GameData.ENEMIES.get(enemy_id, GameData.ENEMIES["scout_bot"])
	var ai_type := str(info["ai"])

	var dist_anchor := Vector2(global_position.x - anchor_pos.x, global_position.z - anchor_pos.z).length()
	if player_in_hub or (not wave_mode and (dist_to_player > aggro_range or dist_anchor > 28.0)):
		_telegraph_line.visible = false
		_slam_ring.visible = false
		_sniper_charge = 0.0
		_charge_windup = 0.0
		_patrol_timer -= delta
		if _patrol_timer <= 0.0:
			_patrol_timer = randf_range(2.2, 4.0)
			var ang := randf() * TAU
			_patrol_target = anchor_pos + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(1.5, 5.0)
		var p_diff := _patrol_target - global_position
		p_diff.y = 0.0
		if p_diff.length() > 0.6:
			velocity = p_diff.normalized() * (speed * 0.55)
			_face_dir(p_diff.normalized(), delta)
		else:
			velocity = Vector3.ZERO
		_move_and_clamp()
		_update_anim(ai_type)
		return

	_face_dir(dir_to_player, delta)

	match ai_type:
		"sniper":
			if _sniper_charge > 0.0:
				velocity = Vector3.ZERO
				_sniper_charge -= delta
				_telegraph_line.visible = true
				_telegraph_line.global_position = global_position + _sniper_aim_dir * 8.0 + Vector3(0, 1.0, 0)
				_telegraph_line.look_at(_telegraph_line.global_position + _sniper_aim_dir, Vector3.UP)
				if _sniper_charge <= 0.0:
					_telegraph_line.visible = false
					_fire_shot(_sniper_aim_dir, 36.0, true)
			else:
				if dist_to_player > attack_range * 0.85:
					velocity = dir_to_player * speed
				elif dist_to_player < 7.0:
					velocity = -dir_to_player * (speed * 0.75)
				else:
					velocity = Vector3.ZERO
				if _cd_timer <= 0.0 and dist_to_player <= attack_range:
					_sniper_charge = 0.65
					_sniper_aim_dir = dir_to_player
					_cd_timer = fire_cd

		"charger":
			if _charge_burst > 0.0:
				_charge_burst -= delta
				velocity = _charge_dir * (speed * 3.1)
				if dist_to_player < 1.75 and player.has_method("take_damage"):
					player.take_damage(damage)
					_charge_burst = 0.0
			elif _charge_windup > 0.0:
				velocity = Vector3.ZERO
				_charge_windup -= delta
				_telegraph_line.visible = true
				_telegraph_line.global_position = global_position + _charge_dir * 4.5 + Vector3(0, 0.15, 0)
				_telegraph_line.look_at(_telegraph_line.global_position + _charge_dir, Vector3.UP)
				if _charge_windup <= 0.0:
					_telegraph_line.visible = false
					_charge_burst = 0.42
					_attack_anim_timer = 0.4
			else:
				velocity = dir_to_player * speed
				if _cd_timer <= 0.0 and dist_to_player <= attack_range:
					_charge_windup = 0.48
					_charge_dir = dir_to_player
					_cd_timer = fire_cd

		"boss_archon":
			if not _archon_enraged and hp <= max_hp * 0.5:
				_archon_enraged = true
				speed = 5.4
				fire_cd = 0.65
				WorldEffects.spawn_nova_ring(get_parent(), global_position, 7.5, Color(1.0, 0.86, 0.22))
				SoundFX.play("level_up")
				GameState.toast_message.emit("أركون-أوميغا يدخل طور الغضب الذهبي!", Color(1.0, 0.84, 0.20))
			if _charge_windup > 0.0:
				velocity = Vector3.ZERO
				_charge_windup -= delta
				_slam_ring.visible = true
				if _charge_windup <= 0.0:
					_slam_ring.visible = false
					WorldEffects.spawn_nova_ring(get_parent(), global_position, 6.2, enemy_color)
					SoundFX.play("explosion", -6.0)
					if dist_to_player <= 6.2 and player.has_method("take_damage"):
						player.take_damage(damage * 1.45)
			else:
				if dist_to_player > 7.5:
					velocity = dir_to_player * speed
				else:
					var strafe := Vector3(-dir_to_player.z, 0.0, dir_to_player.x)
					velocity = strafe * (speed * 0.72)
				if _cd_timer <= 0.0 and dist_to_player <= attack_range:
					_cd_timer = fire_cd
					_execute_archon_pattern(dir_to_player, dist_to_player)

		"boss":
			if _charge_windup > 0.0:
				velocity = Vector3.ZERO
				_charge_windup -= delta
				_slam_ring.visible = true
				if _charge_windup <= 0.0:
					_slam_ring.visible = false
					WorldEffects.spawn_nova_ring(get_parent(), global_position, 5.4, enemy_color)
					SoundFX.play("explosion", -7.0)
					if dist_to_player <= 5.4 and player.has_method("take_damage"):
						player.take_damage(damage * 1.35)
			else:
				if dist_to_player > 7.5:
					velocity = dir_to_player * speed
				else:
					var strafe := Vector3(-dir_to_player.z, 0.0, dir_to_player.x)
					velocity = strafe * (speed * 0.65)
				if _cd_timer <= 0.0 and dist_to_player <= attack_range:
					_cd_timer = fire_cd
					_execute_boss_pattern(dir_to_player, dist_to_player)

		_:
			var preferred := 6.5 if ai_type == "hover" else 7.8
			if dist_to_player > preferred:
				velocity = dir_to_player * speed
			else:
				var strafe_sign := 1.0 if int(_bob_t * 0.6) % 2 == 0 else -1.0
				var strafe := Vector3(-dir_to_player.z, 0.0, dir_to_player.x) * strafe_sign
				velocity = strafe * (speed * 0.55)
			if _cd_timer <= 0.0 and dist_to_player <= attack_range:
				_cd_timer = fire_cd
				if ai_type == "gunner":
					for off in [-0.18, 0.0, 0.18]:
						_fire_shot(dir_to_player.rotated(Vector3.UP, off), 18.0, false)
				else:
					_fire_shot(dir_to_player, 17.5, false)

	_move_and_clamp()
	_update_anim(ai_type)

func _update_anim(ai_type: String) -> void:
	if ai_type == "hover" and is_instance_valid(_mesh_root):
		_mesh_root.position.y = 0.45 + sin(_bob_t * 5.0) * 0.18
	if _attack_anim_timer > 0.0:
		AssetLibrary.play_best_anim(_anim, ["kneelfire", "chestbeam", "swordslash", "punchcombo", "shoot", "attack", "punch"])
	elif Vector2(velocity.x, velocity.z).length() > 0.45:
		AssetLibrary.play_best_anim(_anim, ["run", "walk"])
	else:
		AssetLibrary.play_best_anim(_anim, ["sentinel", "idle"])

func _execute_boss_pattern(dir: Vector3, dist_to_player: float) -> void:
	_boss_pattern = (_boss_pattern + 1) % 3
	_attack_anim_timer = 0.45
	match _boss_pattern:
		0:
			for off in [-0.24, 0.0, 0.24]:
				_fire_shot(dir.rotated(Vector3.UP, off), 19.5, false)
		1:
			for i in 8:
				var ang := float(i) / 8.0 * TAU + _bob_t * 0.5
				_fire_shot(Vector3(cos(ang), 0.0, sin(ang)), 15.5, false)
		2:
			if dist_to_player < 7.0:
				_charge_windup = 0.65
			else:
				for off in [-0.12, 0.12]:
					_fire_shot(dir.rotated(Vector3.UP, off), 22.0, false)

func _execute_archon_pattern(dir: Vector3, dist_to_player: float) -> void:
	_boss_pattern = (_boss_pattern + 1) % 4
	_attack_anim_timer = 0.45
	match _boss_pattern:
		0:
			for off in [-0.36, -0.18, 0.0, 0.18, 0.36]:
				_fire_shot(dir.rotated(Vector3.UP, off), 21.5, true)
		1:
			for i in 12:
				var ang := float(i) / 12.0 * TAU + _bob_t * 0.65
				_fire_shot(Vector3(cos(ang), 0.0, sin(ang)), 16.5, false)
		2:
			if dist_to_player < 11.0:
				_charge_windup = 0.65
				if is_instance_valid(_slam_ring):
					_slam_ring.scale = Vector3.ONE * 1.15
			else:
				for off in [-0.10, 0.0, 0.10]:
					_fire_shot(dir.rotated(Vector3.UP, off), 24.0, false)
		3:
			var count := 8 if _archon_enraged else 4
			for i in count:
				var ang := float(i) / float(count) * TAU + (0.0 if _archon_enraged else _bob_t * 0.35)
				_fire_shot(Vector3(cos(ang), 0.0, sin(ang)), 18.0, false)

func _fire_shot(dir: Vector3, spd: float, is_pierce: bool) -> void:
	_attack_anim_timer = 0.35
	var p := Projectile.new()
	var origin := global_position + Vector3(0, 1.15, 0) + dir * 1.05
	p.setup(origin, dir, spd, damage, attack_range + 3.0, false, enemy_color, is_pierce, 0.0, 1.2 if is_boss else 0.95, self)
	get_parent().add_child(p)
	WorldEffects.spawn_muzzle_flash(get_parent(), origin, enemy_color)

func _face_dir(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.01:
		return
	var yaw := atan2(-dir.x, -dir.z)
	_mesh_root.rotation.y = lerp_angle(_mesh_root.rotation.y, yaw, min(1.0, delta * 10.0))

func _move_and_clamp() -> void:
	velocity.y = 0.0
	move_and_slide()
	position.y = 0.0
	var p2 := Vector2(global_position.x, global_position.z)
	if not wave_mode and p2.length() < 28.0:
		var push := p2.normalized()
		if push.length_squared() < 0.01:
			push = Vector2.RIGHT
		global_position.x = push.x * 28.2
		global_position.z = push.y * 28.2

func take_damage(amount: float, attacker: Node = null, is_crit: bool = false) -> void:
	if is_dead:
		return
	hp = max(0.0, hp - amount)
	if attacker and attacker.has_method("on_hit_enemy"):
		attacker.on_hit_enemy()
	if is_crit:
		SoundFX.play("crit", -5.0)
		WorldEffects.spawn_crit_burst(get_parent(), global_position + Vector3(0.0, 1.65, 0.0))
	else:
		SoundFX.play("hit", -11.0)
	WorldEffects.spawn_damage_number(get_parent(), global_position, int(round(amount)), is_crit or amount >= 45.0, false)

	_hp_bar_root.visible = not is_boss
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	_hp_fill.scale.x = max(0.02, ratio)

	var flash_col := Color(1.0, 0.84, 0.22) if is_crit else Color(1.0, 0.96, 0.92)
	_set_hit_flash(1.0, flash_col)
	var ftw := create_tween()
	ftw.tween_method(_set_hit_flash.bind(flash_col), 1.0, 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if is_instance_valid(_mesh_root):
		_mesh_root.scale = Vector3.ONE * 1.08
	var tw := create_tween()
	tw.tween_interval(0.07)
	tw.tween_callback(func():
		if is_instance_valid(_mesh_root):
			_mesh_root.scale = Vector3.ONE
	)

	if hp <= 0.0:
		_die()

func _set_hit_flash(val: float, flash_col: Color) -> void:
	var c := Vector3(flash_col.r, flash_col.g, flash_col.b)
	for mi in _flash_meshes:
		if not is_instance_valid(mi):
			continue
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			sm.set_shader_parameter("hit_flash", val)
			sm.set_shader_parameter("hit_flash_color", c)
		var scount := mi.get_surface_override_material_count()
		for i in range(scount):
			var mat := mi.get_surface_override_material(i)
			if mat is ShaderMaterial:
				var sm2 := mat as ShaderMaterial
				sm2.set_shader_parameter("hit_flash", val)
				sm2.set_shader_parameter("hit_flash_color", c)

func _die() -> void:
	if is_dead:
		return
	is_dead = true
	var info: Dictionary = GameData.ENEMIES.get(enemy_id, GameData.ENEMIES["scout_bot"])
	WorldEffects.spawn_explosion(get_parent(), global_position + Vector3(0, 1.0, 0), enemy_color, 1.9 if is_boss else 1.15)
	SoundFX.play("explosion", -4.0 if is_boss else -8.0)

	var scrap_amt := randi_range(int(info["scrap_min"]), int(info["scrap_max"]))
	var scrap_drop := LootPickup.new()
	scrap_drop.setup_scrap(global_position, scrap_amt)
	get_parent().add_child(scrap_drop)

	var mat_id := str(info.get("drop_material", ""))
	var chance := float(info.get("drop_chance", 0.0))
	if not mat_id.is_empty() and randf() <= chance:
		var mat_drop := LootPickup.new()
		mat_drop.setup_material(global_position + Vector3(0.4, 0, 0.4), mat_id, 1)
		get_parent().add_child(mat_drop)

	if is_boss or randf() < 0.22:
		var heal_drop := LootPickup.new()
		heal_drop.setup_heal(global_position + Vector3(-0.4, 0, -0.3), 35 if is_boss else 18)
		get_parent().add_child(heal_drop)

	GameState.add_xp(int(info["xp"]))
	GameState.record_enemy_kill(enemy_id)
	defeated.emit(enemy_id, is_boss, anchor_pos)
	queue_free()
