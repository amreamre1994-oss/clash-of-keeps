class_name GameHUD
extends CanvasLayer

signal interact_requested
signal open_quests_requested
signal open_inventory_requested
signal open_talents_requested
signal open_menu_requested
signal recall_hub_requested

var player: PlayerController = null
var modal_open: bool = false

# UI Nodes
var _root: Control
var _touch_draw: TouchPadOverlay
var _radar: RadarOverlay
var _talents_btn: Button

# Top-Right Hero Card
var _lvl_lbl: Label
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _xp_bar: ProgressBar
var _scrap_lbl: Label
var _zone_lbl: Label
var _weapon_lbl: Label

# Top-Left Quest Card
var _quest_title_lbl: Label
var _quest_obj_lbl: Label

# Top-Center Wave, Boss Bar & Toast
var _wave_panel: PanelContainer
var _wave_lbl: Label
var _boss_panel: PanelContainer
var _boss_name_lbl: Label
var _boss_hp_bar: ProgressBar
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

# Contextual Interact Button
var _interact_btn: Button

# Touch tracking
var _move_finger: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_vec: Vector2 = Vector2.ZERO
var _aim_finger: int = -1
var _aim_origin: Vector2 = Vector2.ZERO
var _aim_vec: Vector2 = Vector2.ZERO

class TouchPadOverlay extends Control:
	var joy_default_center: Vector2 = Vector2(145, 580)
	var joy_center: Vector2 = Vector2(145, 580)
	var joy_vec: Vector2 = Vector2.ZERO
	var joy_active: bool = false

	var fire_center: Vector2 = Vector2(1130, 575)
	var aim_vec: Vector2 = Vector2.ZERO
	var aim_active: bool = false

	var dash_center: Vector2 = Vector2(975, 605)
	var dash_cd_ratio: float = 0.0
	var dash_cd_sec: float = 0.0

	var nova_center: Vector2 = Vector2(1025, 465)
	var nova_charge: float = 100.0
	var pulse_t: float = 0.0
	var auto_center: Vector2 = Vector2(1178, 468)
	var auto_fire_on: bool = false

	var font: Font

	func _draw() -> void:
		var vp := get_viewport_rect().size
		joy_default_center = Vector2(150.0, vp.y - 140.0)
		if not joy_active:
			joy_center = joy_default_center
		fire_center = Vector2(vp.x - 145.0, vp.y - 140.0)
		dash_center = Vector2(vp.x - 295.0, vp.y - 105.0)
		nova_center = Vector2(vp.x - 245.0, vp.y - 245.0)
		auto_center = Vector2(vp.x - 102.0, vp.y - 252.0)

		# 1. Left Joystick
		draw_circle(joy_center, 74.0, Color(0.05, 0.08, 0.14, 0.48))
		draw_arc(joy_center, 74.0, 0.0, TAU, 36, Color(0.25, 0.88, 1.0, 0.78 if joy_active else 0.45), 3.0)
		var knob_pos := joy_center + joy_vec * 48.0
		draw_circle(knob_pos, 30.0, Color(0.22, 0.88, 1.0, 0.85 if joy_active else 0.62))
		draw_arc(knob_pos, 30.0, 0.0, TAU, 24, Color.WHITE, 2.0)

		# 2. Fire Button (Auto-Aim Press & Hold)
		var fire_r := 62.0 if aim_active else 58.0
		var fire_col := Color(1.0, 0.44, 0.18, 0.94) if aim_active else Color(0.95, 0.34, 0.18, 0.72)
		draw_circle(fire_center, 70.0 if aim_active else 68.0, Color(0.12, 0.05, 0.05, 0.60))
		draw_circle(fire_center, fire_r, fire_col)
		draw_arc(fire_center, 72.0 if aim_active else 68.0, 0.0, TAU, 36, Color(1.0, 0.88, 0.35, 0.98 if aim_active else 0.9), 4.5 if aim_active else 3.5)
		if font:
			draw_string(font, fire_center + Vector2(-45, 7), "إطلاق", HORIZONTAL_ALIGNMENT_CENTER, 90, 21 if aim_active else 20, Color.WHITE)

		# 3. Dash Button
		var dash_ready := dash_cd_sec <= 0.05
		draw_circle(dash_center, 44.0, Color(0.08, 0.34, 0.50, 0.82) if dash_ready else Color(0.12, 0.14, 0.20, 0.72))
		if not dash_ready:
			draw_arc(dash_center, 44.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - dash_cd_ratio), 28, Color(0.25, 0.88, 1.0), 4.5)
		else:
			draw_arc(dash_center, 44.0, 0.0, TAU, 28, Color(0.32, 0.92, 1.0), 3.0)
		if font:
			var d_txt := "داش" if dash_ready else ("%.1f" % dash_cd_sec)
			draw_string(font, dash_center + Vector2(-36, 7), d_txt, HORIZONTAL_ALIGNMENT_CENTER, 72, 17, Color.WHITE)

		# 4. Overcharge Nova Button
		var nova_ready := nova_charge >= 99.9
		var glow_pulse := 1.0 + sin(pulse_t * 6.0) * 0.08 if nova_ready else 1.0
		var nr := 48.0 * glow_pulse
		draw_circle(nova_center, nr, Color(0.66, 0.22, 0.82, 0.9) if nova_ready else Color(0.14, 0.12, 0.22, 0.72))
		draw_arc(nova_center, nr, -PI * 0.5, -PI * 0.5 + TAU * (nova_charge / 100.0), 32, Color(1.0, 0.84, 0.22) if nova_ready else Color(0.85, 0.42, 0.98), 4.5)
		if font:
			var n_txt := "نوفا!" if nova_ready else ("%d%%" % int(nova_charge))
			draw_string(font, nova_center + Vector2(-40, 7), n_txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 17, Color(1.0, 0.94, 0.45) if nova_ready else Color(0.9, 0.9, 0.95))

		# 5. Auto-Fire 1-Tap Toggle Button
		var af_bg := Color(0.14, 0.54, 0.26, 0.92) if auto_fire_on else Color(0.12, 0.16, 0.24, 0.78)
		var af_border := Color(0.45, 1.0, 0.55) if auto_fire_on else Color(0.50, 0.65, 0.82, 0.80)
		draw_circle(auto_center, 36.0, af_bg)
		draw_arc(auto_center, 36.0, 0.0, TAU, 28, af_border, 3.0)
		if font:
			draw_string(font, auto_center + Vector2(-32, 6), "تلقائي", HORIZONTAL_ALIGNMENT_CENTER, 64, 15, Color.WHITE)

class RadarOverlay extends Control:
	var player_pos: Vector3 = Vector3.ZERO
	var quest_target: Dictionary = {}
	var enemies_pts: Array = []

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.48
		draw_circle(c, r, Color(0.05, 0.09, 0.15, 0.88))
		draw_arc(c, r, 0.0, TAU, 36, Color(0.25, 0.85, 1.0, 0.85), 2.5)

		var map_scale := r / 96.0
		# Zone color quadrants
		draw_circle(c + Vector2(60, 0) * map_scale, 18.0, Color(0.25, 0.82, 0.35, 0.22))
		draw_circle(c + Vector2(0, -60) * map_scale, 18.0, Color(0.95, 0.62, 0.22, 0.22))
		draw_circle(c + Vector2(-60, 0) * map_scale, 18.0, Color(0.95, 0.28, 0.25, 0.22))
		draw_circle(c + Vector2(0, 58) * map_scale, 16.0, Color(0.75, 0.32, 1.0, 0.24))
		var vpt := c + Vector2(54, -54) * map_scale
		var vault_open := GameState.has_method("is_vault_unlocked") and bool(GameState.call("is_vault_unlocked"))
		draw_circle(vpt, 13.0, Color(1.0, 0.84, 0.22, 0.34 if vault_open else 0.16))
		draw_arc(vpt, 13.0, 0.0, TAU, 18, Color(1.0, 0.86, 0.28, 0.88) if vault_open else Color(0.65, 0.56, 0.32, 0.42), 1.4)
		# Hub safe circle
		draw_arc(c, 26.0 * map_scale, 0.0, TAU, 24, Color(0.22, 0.88, 1.0, 0.75), 1.8)

		# Enemies
		for ep in enemies_pts:
			var pt := c + Vector2(ep["pos"].x, ep["pos"].z) * map_scale
			if pt.distance_to(c) <= r - 3.0:
				if ep["boss"]:
					draw_circle(pt, 5.0, Color(1.0, 0.78, 0.15))
					draw_arc(pt, 5.5, 0.0, TAU, 12, Color(1.0, 0.2, 0.2), 1.5)
				else:
					draw_circle(pt, 2.6, Color(1.0, 0.30, 0.28))

		# Quest beacon
		if quest_target.get("active", false):
			var qpos: Vector3 = quest_target["pos"]
			var qpt := c + Vector2(qpos.x, qpos.z) * map_scale
			var qoff := qpt - c
			if qoff.length() > r - 6.0:
				qpt = c + qoff.normalized() * (r - 6.0)
			var qcol := Color(0.32, 1.0, 0.48) if quest_target.get("ready", false) else Color(1.0, 0.86, 0.18)
			draw_circle(qpt, 4.5, qcol)
			draw_arc(qpt, 7.5, 0.0, TAU, 16, qcol, 1.5)

		# Player dot
		var ppt := c + Vector2(player_pos.x, player_pos.z) * map_scale
		draw_circle(ppt, 4.2, Color.WHITE)
		draw_arc(ppt, 5.0, 0.0, TAU, 14, Color(0.18, 0.92, 1.0), 2.0)

func _ready() -> void:
	layer = 5
	_build_ui()
	GameState.stats_changed.connect(_refresh_all)
	GameState.quest_updated.connect(_refresh_all)
	GameState.weapon_changed.connect(_refresh_all)
	GameState.toast_message.connect(show_toast)
	_refresh_all()

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Touch Pad Overlay (lowest HUD draw layer)
	_touch_draw = TouchPadOverlay.new()
	_touch_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_draw.font = ThemeDB.fallback_font
	var custom_f := load("res://assets/fonts/Tajawal-Bold.ttf") as Font
	if custom_f:
		_touch_draw.font = custom_f
	_root.add_child(_touch_draw)

	# 1. Top-Right Hero Card
	var hero_card := PanelContainer.new()
	hero_card.anchor_left = 1.0
	hero_card.anchor_right = 1.0
	hero_card.anchor_top = 0.0
	hero_card.anchor_bottom = 0.0
	hero_card.offset_left = -335
	hero_card.offset_right = -14
	hero_card.offset_top = 12
	hero_card.offset_bottom = 144
	hero_card.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.06, 0.09, 0.15, 0.88), Color(0.22, 0.84, 1.0, 0.85), 14, 2))
	_root.add_child(hero_card)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 5)
	hero_card.add_child(hv)

	var top_r := HBoxContainer.new()
	hv.add_child(top_r)
	_scrap_lbl = UIThemeHelper.make_lbl("خردة: 50", 16, Color(1.0, 0.84, 0.22), HORIZONTAL_ALIGNMENT_LEFT)
	top_r.add_child(_scrap_lbl)
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(hsp)
	_lvl_lbl = UIThemeHelper.make_lbl("المستوى 1", 19, Color(0.32, 0.94, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	top_r.add_child(_lvl_lbl)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	hv.add_child(hp_row)
	_hp_lbl = UIThemeHelper.make_lbl("120 / 120", 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_hp_lbl.custom_minimum_size = Vector2(78, 18)
	hp_row.add_child(_hp_lbl)
	_hp_bar = ProgressBar.new()
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar.custom_minimum_size = Vector2(180, 18)
	UIThemeHelper.style_progress_bar(_hp_bar, Color(0.24, 0.88, 0.44))
	hp_row.add_child(_hp_bar)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(260, 8)
	UIThemeHelper.style_progress_bar(_xp_bar, Color(0.24, 0.72, 1.0))
	hv.add_child(_xp_bar)

	var bot_r := HBoxContainer.new()
	hv.add_child(bot_r)
	_zone_lbl = UIThemeHelper.make_lbl("مدينة الآليين", 14, Color(0.65, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	bot_r.add_child(_zone_lbl)
	var bsp := Control.new()
	bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_r.add_child(bsp)
	_weapon_lbl = UIThemeHelper.make_lbl("مسدس البلازما Lv1", 14, Color(1.0, 0.78, 0.30), HORIZONTAL_ALIGNMENT_RIGHT)
	bot_r.add_child(_weapon_lbl)

	# 2. Top-Left Quest Tracker Card
	var quest_card := PanelContainer.new()
	quest_card.anchor_left = 0.0
	quest_card.anchor_right = 0.0
	quest_card.anchor_top = 0.0
	quest_card.anchor_bottom = 0.0
	quest_card.offset_left = 14
	quest_card.offset_right = 345
	quest_card.offset_top = 12
	quest_card.offset_bottom = 112
	quest_card.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.06, 0.09, 0.15, 0.88), Color(1.0, 0.78, 0.22, 0.85), 14, 2))
	_root.add_child(quest_card)

	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 4)
	quest_card.add_child(qv)
	_quest_title_lbl = UIThemeHelper.make_lbl("المهمة النشطة", 17, Color(1.0, 0.88, 0.28))
	qv.add_child(_quest_title_lbl)
	_quest_obj_lbl = UIThemeHelper.make_lbl("توجّه للقائد راشد", 15, Color(0.92, 0.96, 1.0))
	qv.add_child(_quest_obj_lbl)

	# Quick action buttons row under Quest Card
	var quick_row := HBoxContainer.new()
	quick_row.anchor_left = 0.0
	quick_row.anchor_top = 0.0
	quick_row.offset_left = 14
	quick_row.offset_right = 468
	quick_row.offset_top = 120
	quick_row.offset_bottom = 158
	quick_row.add_theme_constant_override("separation", 6)
	_root.add_child(quick_row)

	var menu_btn := UIThemeHelper.make_btn("القائمة", Color(0.16, 0.22, 0.34, 0.9), Color(0.45, 0.65, 0.90), Vector2(80, 36), 14)
	menu_btn.pressed.connect(func(): open_menu_requested.emit())
	quick_row.add_child(menu_btn)

	var inv_btn := UIThemeHelper.make_btn("الحقيبة", Color(0.14, 0.38, 0.32, 0.9), Color(0.35, 0.92, 0.62), Vector2(80, 36), 14)
	inv_btn.pressed.connect(func(): open_inventory_requested.emit())
	quick_row.add_child(inv_btn)

	_talents_btn = UIThemeHelper.make_btn("التطوير", Color(0.16, 0.40, 0.68, 0.92), Color(0.34, 0.90, 1.0), Vector2(102, 36), 14)
	_talents_btn.pressed.connect(func(): open_talents_requested.emit())
	quick_row.add_child(_talents_btn)

	var quests_btn := UIThemeHelper.make_btn("المهام", Color(0.14, 0.36, 0.62, 0.9), Color(0.32, 0.85, 1.0), Vector2(78, 36), 14)
	quests_btn.pressed.connect(func(): open_quests_requested.emit())
	quick_row.add_child(quests_btn)

	var hub_btn := UIThemeHelper.make_btn("المدينة", Color(0.42, 0.28, 0.56, 0.9), Color(0.75, 0.52, 1.0), Vector2(78, 36), 14)
	hub_btn.pressed.connect(func(): recall_hub_requested.emit())
	quick_row.add_child(hub_btn)

	# 3. Top-Center Mini-Map Radar
	var radar_holder := Control.new()
	radar_holder.anchor_left = 0.5
	radar_holder.anchor_right = 0.5
	radar_holder.anchor_top = 0.0
	radar_holder.offset_left = -66
	radar_holder.offset_right = 66
	radar_holder.offset_top = 10
	radar_holder.offset_bottom = 142
	radar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(radar_holder)

	_radar = RadarOverlay.new()
	_radar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar_holder.add_child(_radar)

	# 4A. Endless Wave Banner (below Radar)
	_wave_panel = PanelContainer.new()
	_wave_panel.anchor_left = 0.5
	_wave_panel.anchor_right = 0.5
	_wave_panel.anchor_top = 0.0
	_wave_panel.offset_left = -225
	_wave_panel.offset_right = 225
	_wave_panel.offset_top = 148
	_wave_panel.offset_bottom = 190
	_wave_panel.visible = false
	_wave_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.14, 0.06, 0.22, 0.92), Color(0.80, 0.40, 1.0), 12, 2))
	_root.add_child(_wave_panel)

	_wave_lbl = UIThemeHelper.make_lbl("الموجة 1", 16, Color(0.92, 0.78, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_wave_panel.add_child(_wave_lbl)

	# 4. Boss HP Bar (below Radar / Wave Banner)
	_boss_panel = PanelContainer.new()
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.anchor_top = 0.0
	_boss_panel.offset_left = -210
	_boss_panel.offset_right = 210
	_boss_panel.offset_top = 148
	_boss_panel.offset_bottom = 204
	_boss_panel.visible = false
	_boss_panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.16, 0.05, 0.06, 0.90), Color(1.0, 0.28, 0.22), 12, 2))
	_root.add_child(_boss_panel)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(bv)
	_boss_name_lbl = UIThemeHelper.make_lbl("الزعيم", 16, Color(1.0, 0.85, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	bv.add_child(_boss_name_lbl)
	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(360, 14)
	UIThemeHelper.style_progress_bar(_boss_hp_bar, Color(1.0, 0.26, 0.22))
	bv.add_child(_boss_hp_bar)

	# 5. Toast Banner
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.offset_left = -230
	_toast_panel.offset_right = 230
	_toast_panel.offset_top = 212
	_toast_panel.offset_bottom = 256
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.05, 0.09, 0.16, 0.92), Color(0.32, 0.92, 1.0), 12, 2))
	_root.add_child(_toast_panel)

	_toast_lbl = UIThemeHelper.make_lbl("", 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_toast_lbl)

	# 6. Contextual NPC Interact Button
	_interact_btn = UIThemeHelper.make_btn("تفاعل", Color(0.14, 0.62, 0.34, 0.95), Color(0.38, 1.0, 0.58), Vector2(260, 56), 19)
	_interact_btn.anchor_left = 0.5
	_interact_btn.anchor_right = 0.5
	_interact_btn.anchor_top = 1.0
	_interact_btn.anchor_bottom = 1.0
	_interact_btn.offset_left = -130
	_interact_btn.offset_right = 130
	_interact_btn.offset_top = -84
	_interact_btn.offset_bottom = -24
	_interact_btn.visible = false
	_interact_btn.pressed.connect(func(): interact_requested.emit())
	_root.add_child(_interact_btn)

func set_player(p: PlayerController) -> void:
	player = p
	player.nearby_npc_changed.connect(_on_nearby_npc_changed)
	player.active_boss_changed.connect(_on_active_boss_changed)

func _on_nearby_npc_changed(npc: HubNPC) -> void:
	if is_instance_valid(npc):
		_interact_btn.text = "%s: %s" % [npc.display_name_ar, npc.action_hint_ar]
		_interact_btn.visible = true
	else:
		_interact_btn.visible = false

func _on_active_boss_changed(boss: Node3D) -> void:
	if is_instance_valid(boss) and not boss.get("is_dead"):
		_boss_panel.visible = true
		_boss_name_lbl.text = str(boss.get("display_name_ar"))
		_boss_hp_bar.max_value = float(boss.get("max_hp"))
		_boss_hp_bar.value = float(boss.get("hp"))
	else:
		_boss_panel.visible = false

func update_wave_banner(active: bool, wave_num: int, remaining: int, best_wave: int) -> void:
	if is_instance_valid(_wave_panel):
		_wave_panel.visible = active
		if active:
			_wave_lbl.text = "الموجة %d  •  متبقي: %d  •  الأفضل: %d" % [wave_num, remaining, best_wave]
	if is_instance_valid(_boss_panel):
		_boss_panel.offset_top = 196 if active else 148
		_boss_panel.offset_bottom = 252 if active else 204

func show_toast(text: String, color: Color = Color.WHITE) -> void:
	_toast_lbl.text = text
	_toast_lbl.add_theme_color_override("font_color", color)
	_toast_panel.visible = true
	_toast_timer = 2.6

func _refresh_all() -> void:
	_lvl_lbl.text = "المستوى %d" % GameState.level
	_scrap_lbl.text = "خردة: %d" % GameState.scrap
	if is_instance_valid(_talents_btn):
		var t_pts := int(GameState.get("talent_points"))
		_talents_btn.text = ("التطوير (+%d)" % t_pts) if t_pts > 0 else "التطوير"
	_hp_bar.max_value = GameState.max_hp
	_hp_bar.value = GameState.hp
	_hp_lbl.text = "%d / %d" % [int(ceil(GameState.hp)), int(round(GameState.max_hp))]
	_xp_bar.max_value = GameState.get_xp_to_next()
	_xp_bar.value = GameState.xp

	var wstats := GameState.get_current_weapon_stats()
	_weapon_lbl.text = "%s (Lv%d)" % [wstats["name_ar"], int(wstats["weapon_level"])]

	var aq := GameState.active_quest_id
	if aq.is_empty() or not GameData.QUESTS.has(aq):
		_quest_title_lbl.text = "لا توجد مهمة نشطة"
		_quest_obj_lbl.text = "تحدّث إلى القائد راشد في المدينة!"
	else:
		var q: Dictionary = GameData.QUESTS[aq]
		_quest_title_lbl.text = q["title_ar"]
		if GameState.is_quest_ready_to_turn_in():
			_quest_obj_lbl.text = "✓ اكتملت! عد إلى القائد راشد لتسليمها"
			_quest_obj_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55))
		else:
			var parts: Array[String] = []
			for obj in q["objectives"]:
				var cur := GameState.get_objective_progress(aq, obj)
				parts.append("%s: %d/%d" % [obj["label_ar"], cur, int(obj["count"])])
			_quest_obj_lbl.text = "  •  ".join(parts)
			_quest_obj_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if is_instance_valid(player):
		var zinfo: Dictionary = GameData.ZONES.get(player.current_zone, {})
		_zone_lbl.text = zinfo.get("name_ar", "")
		_touch_draw.dash_cd_sec = player.dash_cooldown_left
		_touch_draw.dash_cd_ratio = player.dash_cooldown_left / maxf(0.01, player.dash_cooldown_max)
		_touch_draw.nova_charge = player.special_charge
		_touch_draw.auto_fire_on = bool(GameState.get("auto_fire_enabled"))
		_touch_draw.pulse_t += delta
		_touch_draw.queue_redraw()

		# Update radar
		_radar.player_pos = player.global_position
		_radar.quest_target = GameState.get_quest_target_position(player.hub_npc_pos)
		var pts: Array = []
		for node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(node) and not node.get("is_dead"):
				pts.append({"pos": node.global_position, "boss": bool(node.get("is_boss"))})
		_radar.enemies_pts = pts
		_radar.queue_redraw()

func _input(event: InputEvent) -> void:
	if modal_open:
		_clear_touches()
		return

	var vp := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			# Ignore touches on top bars/quick buttons or bottom-center interact button
			if st.position.y < vp.y * 0.34:
				return
			if _interact_btn.visible and _interact_btn.get_global_rect().has_point(st.position):
				return

			if st.position.x < vp.x * 0.45:
				if _move_finger == -1:
					_move_finger = st.index
					_joy_origin = Vector2(clampf(st.position.x, 95.0, vp.x * 0.35), clampf(st.position.y, vp.y * 0.48, vp.y - 95.0))
					_touch_draw.joy_center = _joy_origin
					_touch_draw.joy_active = true
					_update_move_drag(st.position)
			else:
				if st.position.distance_to(_touch_draw.dash_center) <= 56.0:
					if is_instance_valid(player):
						player.trigger_dash()
				elif st.position.distance_to(_touch_draw.nova_center) <= 60.0:
					if is_instance_valid(player):
						player.trigger_special()
				elif st.position.distance_to(_touch_draw.auto_center) <= 46.0:
					var next_af := not bool(GameState.get("auto_fire_enabled"))
					if "auto_fire_enabled" in GameState:
						GameState.set("auto_fire_enabled", next_af)
						GameState.save_game()
					_touch_draw.auto_fire_on = next_af
					_touch_draw.queue_redraw()
					SoundFX.play("ui_click", -6.0)
					GameState.toast_message.emit(
						"الإطلاق التلقائي: مفعّل" if next_af else "الإطلاق التلقائي: متوقف",
						Color(0.35, 1.0, 0.55) if next_af else Color(0.85, 0.85, 0.90)
					)
				elif st.position.distance_to(_touch_draw.fire_center) <= 95.0 and _aim_finger == -1:
					_aim_finger = st.index
					_aim_origin = _touch_draw.fire_center
					_aim_vec = Vector2.ZERO
					_touch_draw.aim_vec = Vector2.ZERO
					_touch_draw.aim_active = true
					if is_instance_valid(player):
						player.set_aim_input(true, Vector2.ZERO)
		else:
			if st.index == _move_finger:
				_move_finger = -1
				_joy_vec = Vector2.ZERO
				_touch_draw.joy_vec = Vector2.ZERO
				_touch_draw.joy_active = false
				if is_instance_valid(player):
					player.set_move_input(Vector2.ZERO)
			elif st.index == _aim_finger:
				_aim_finger = -1
				_aim_vec = Vector2.ZERO
				_touch_draw.aim_vec = Vector2.ZERO
				_touch_draw.aim_active = false
				if is_instance_valid(player):
					player.set_aim_input(false, Vector2.ZERO)

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _move_finger:
			_update_move_drag(sd.position)
		elif sd.index == _aim_finger:
			_update_aim_drag(sd.position)

func _update_move_drag(pos: Vector2) -> void:
	var delta_v := (pos - _joy_origin) / 68.0
	_joy_vec = delta_v.limit_length(1.0)
	_touch_draw.joy_vec = _joy_vec
	if is_instance_valid(player):
		player.set_move_input(_joy_vec)

func _update_aim_drag(_pos: Vector2) -> void:
	_aim_vec = Vector2.ZERO
	_touch_draw.aim_vec = Vector2.ZERO
	if is_instance_valid(player):
		player.set_aim_input(true, Vector2.ZERO)

func _clear_touches() -> void:
	_move_finger = -1
	_aim_finger = -1
	_joy_vec = Vector2.ZERO
	_aim_vec = Vector2.ZERO
	if is_instance_valid(_touch_draw):
		_touch_draw.joy_active = false
		_touch_draw.aim_active = false
		_touch_draw.joy_vec = Vector2.ZERO
		_touch_draw.aim_vec = Vector2.ZERO
	if is_instance_valid(player):
		player.set_move_input(Vector2.ZERO)
		player.set_aim_input(false, Vector2.ZERO)
