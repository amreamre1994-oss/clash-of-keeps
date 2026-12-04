class_name ForgeDialog
extends Control

var _scrap_lbl: Label
var _list_box: VBoxContainer

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.08, 0.72)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 540)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.08, 0.10, 0.16, 0.97), Color(1.0, 0.58, 0.18), 18, 3))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 46)
	vbox.add_child(header)

	var close_btn := UIThemeHelper.make_btn("إغلاق ✕", Color(0.55, 0.16, 0.18), Color(1.0, 0.35, 0.35), Vector2(110, 42), 18)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_dialog)
	header.add_child(close_btn)

	_scrap_lbl = UIThemeHelper.make_lbl("الخردة: 0", 20, Color(1.0, 0.84, 0.22), HORIZONTAL_ALIGNMENT_CENTER)
	_scrap_lbl.custom_minimum_size = Vector2(180, 40)
	header.add_child(_scrap_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	header.add_child(UIThemeHelper.make_lbl("مصنع وتطوير الأسلحة — الحداد طارق", 25, Color(1.0, 0.68, 0.26)))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(780, 430)
	vbox.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_box)

func open_dialog() -> void:
	refresh()
	visible = true

func close_dialog() -> void:
	visible = false

func refresh() -> void:
	_scrap_lbl.text = "الخردة: %d" % GameState.scrap
	for ch in _list_box.get_children():
		ch.queue_free()

	for wid in GameData.WEAPON_ORDER:
		var w: Dictionary = GameData.WEAPONS[wid]
		var owned := GameState.owned_weapons.has(wid)
		var wlvl := int(GameState.owned_weapons.get(wid, 1))
		var equipped: bool = (GameState.equipped_weapon_id == str(wid))
		var wcol: Color = w["color"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(
			Color(0.11, 0.18, 0.26, 0.95) if equipped else Color(0.09, 0.12, 0.19, 0.94),
			wcol if equipped else Color(0.32, 0.38, 0.48),
			14, 2
		))
		_list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		# Action buttons column
		var btn_col := VBoxContainer.new()
		btn_col.add_theme_constant_override("separation", 6)
		row.add_child(btn_col)

		if owned:
			var eq_btn := UIThemeHelper.make_btn(
				"مجهّز ✓" if equipped else "تجهيز السلاح",
				Color(0.16, 0.56, 0.30) if equipped else Color(0.14, 0.44, 0.72),
				Color(0.36, 1.0, 0.58) if equipped else Color(0.35, 0.88, 1.0),
				Vector2(170, 42), 16
			)
			eq_btn.disabled = equipped
			eq_btn.pressed.connect(func():
				GameState.equip_weapon(wid)
				refresh()
			)
			btn_col.add_child(eq_btn)

			var max_l := int(w["max_level"])
			var up_cost := GameData.weapon_upgrade_cost(wid, wlvl)
			var up_btn := UIThemeHelper.make_btn(
				"أقصى مستوى" if wlvl >= max_l else "تطوير (%d خردة)" % up_cost,
				Color(0.75, 0.42, 0.12),
				Color(1.0, 0.76, 0.25),
				Vector2(170, 42), 15
			)
			up_btn.disabled = not GameState.can_upgrade_weapon(wid)
			up_btn.pressed.connect(func():
				GameState.upgrade_weapon(wid)
				refresh()
			)
			btn_col.add_child(up_btn)
		else:
			var can_unlock := GameState.can_unlock_weapon(wid)
			var craft_btn := UIThemeHelper.make_btn(
				"صناعة السلاح" if can_unlock else "غير متاح بعد",
				Color(0.68, 0.38, 0.10),
				Color(1.0, 0.78, 0.22),
				Vector2(170, 56), 17
			)
			craft_btn.disabled = not can_unlock
			craft_btn.pressed.connect(func():
				GameState.unlock_weapon(wid)
				refresh()
			)
			btn_col.add_child(craft_btn)

		# Info column
		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_v)

		var lvl_tag := (" [مستوى %d/%d]" % [wlvl, int(w["max_level"])]) if owned else " [مقفل]"
		info_v.add_child(UIThemeHelper.make_lbl("%s%s  —  %s" % [w["name_ar"], lvl_tag, w["trait_ar"]], 20, wcol.lightened(0.25)))
		info_v.add_child(UIThemeHelper.make_lbl(w["desc_ar"], 15, Color(0.84, 0.88, 0.96), HORIZONTAL_ALIGNMENT_RIGHT, true))

		var stats := GameData.weapon_stats(wid, wlvl if owned else 1, GameState.level)
		info_v.add_child(UIThemeHelper.make_lbl("الضرر: %d  •  المدى: %.1f  •  السرعة: %.2f ث" % [int(stats["damage"]), float(stats["range"]), float(stats["cooldown"])], 15, Color(0.55, 0.92, 1.0)))

		if not owned:
			var req_parts: Array[String] = ["%d خردة" % int(w["unlock_scrap"])]
			var req_mats: Dictionary = w["unlock_materials"]
			for mid in req_mats.keys():
				var mname: String = GameData.MATERIALS.get(mid, {}).get("name_ar", mid)
				var have := int(GameState.materials.get(mid, 0))
				var need := int(req_mats[mid])
				req_parts.append("%s (%d/%d)" % [mname, have, need])
			info_v.add_child(UIThemeHelper.make_lbl("المتطلبات: " + "  +  ".join(req_parts), 15, Color(1.0, 0.80, 0.28)))
