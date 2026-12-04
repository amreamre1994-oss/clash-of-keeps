class_name TalentsDialog
extends Control

var _pts_lbl: Label
var _scrap_lbl: Label
var _summary_lbl: Label
var _grid: GridContainer

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.08, 0.74)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 540)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.07, 0.10, 0.16, 0.97), Color(0.28, 0.88, 1.0), 18, 3))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 46)
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var close_btn := UIThemeHelper.make_btn("إغلاق ✕", Color(0.55, 0.16, 0.18), Color(1.0, 0.35, 0.35), Vector2(110, 42), 18)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_dialog)
	header.add_child(close_btn)

	var pts_pill := PanelContainer.new()
	pts_pill.custom_minimum_size = Vector2(178, 40)
	pts_pill.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.18, 0.14, 0.04, 0.96), Color(1.0, 0.84, 0.22), 10, 2))
	header.add_child(pts_pill)
	_pts_lbl = UIThemeHelper.make_lbl("نقاط التطوير: 0", 16, Color(1.0, 0.90, 0.32), HORIZONTAL_ALIGNMENT_CENTER)
	pts_pill.add_child(_pts_lbl)

	_scrap_lbl = UIThemeHelper.make_lbl("الخردة: 0", 18, Color(1.0, 0.84, 0.22), HORIZONTAL_ALIGNMENT_CENTER)
	_scrap_lbl.custom_minimum_size = Vector2(145, 40)
	header.add_child(_scrap_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(sp)

	header.add_child(UIThemeHelper.make_lbl("شجرة تطوير قدرات البطل", 24, Color(0.32, 0.94, 1.0)))

	_summary_lbl = UIThemeHelper.make_lbl("", 15, Color(0.76, 0.90, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_summary_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(820, 408)
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)

func open_dialog() -> void:
	refresh()
	visible = true

func close_dialog() -> void:
	visible = false

func refresh() -> void:
	var pts := int(GameState.get("talent_points"))
	_pts_lbl.text = "نقاط التطوير: %d" % pts
	_scrap_lbl.text = "الخردة: %d" % GameState.scrap

	var crit_pct := int(roundf(GameState.get_crit_chance() * 100.0)) if GameState.has_method("get_crit_chance") else 18
	var spd_pct := int(roundf((GameState.get_move_speed_multiplier() - 1.0) * 100.0)) if GameState.has_method("get_move_speed_multiplier") else 0
	var mag_m := 4.2 + (GameState.get_magnet_bonus_radius() if GameState.has_method("get_magnet_bonus_radius") else 0.0)
	var total_r := GameState.get_total_talent_ranks() if GameState.has_method("get_total_talent_ranks") else 0
	_summary_lbl.text = "المجموع: %d/30  •  فرصة حرج: %d%%  •  سرعة: +%d%%  •  الصحة: %d  •  المغناطيس: %.1fم" % [
		total_r, crit_pct, spd_pct, int(round(GameState.max_hp)), mag_m
	]

	for ch in _grid.get_children():
		ch.queue_free()

	for tid in GameData.TALENT_ORDER:
		var t: Dictionary = GameData.TALENTS[tid]
		var rank := GameState.get_talent_rank(tid) if GameState.has_method("get_talent_rank") else 0
		var max_r := int(t["max_rank"])
		var tcol: Color = t["color"]
		var cost := GameData.talent_scrap_cost(tid, rank)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(396, 130)
		card.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(
			Color(0.10, 0.14, 0.22, 0.96) if rank > 0 else Color(0.08, 0.11, 0.18, 0.94),
			tcol if rank > 0 else Color(0.32, 0.40, 0.52),
			14, 2
		))
		_grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var top_row := HBoxContainer.new()
		cv.add_child(top_row)
		top_row.add_child(UIThemeHelper.make_lbl("المستوى %d / %d" % [rank, max_r], 15, Color(1.0, 0.88, 0.35) if rank >= max_r else Color(0.84, 0.90, 0.98), HORIZONTAL_ALIGNMENT_LEFT))
		var tsp := Control.new()
		tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(tsp)
		top_row.add_child(UIThemeHelper.make_lbl(t["name_ar"], 18, tcol.lightened(0.22)))

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 10)
		bar.max_value = float(max_r)
		bar.value = float(rank)
		bar.show_percentage = false
		UIThemeHelper.style_progress_bar(bar, tcol)
		cv.add_child(bar)

		var desc_lbl := UIThemeHelper.make_lbl(t["desc_ar"], 13, Color(0.84, 0.90, 0.96), HORIZONTAL_ALIGNMENT_RIGHT, true)
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(desc_lbl)

		var btn_txt := "مكتمل"
		var btn_bg := Color(0.16, 0.42, 0.28)
		var btn_border := Color(0.42, 1.0, 0.58)
		if rank < max_r:
			if pts > 0:
				btn_txt = "ترقية مجانية (1 نقطة)"
				btn_bg = Color(0.16, 0.56, 0.30)
				btn_border = Color(0.45, 1.0, 0.55)
			else:
				btn_txt = "ترقية (%d خردة)" % cost
				btn_bg = Color(0.14, 0.44, 0.72)
				btn_border = tcol

		var up_btn := UIThemeHelper.make_btn(btn_txt, btn_bg, btn_border, Vector2(0, 36), 15)
		up_btn.disabled = not (GameState.has_method("can_upgrade_talent") and GameState.can_upgrade_talent(tid))
		up_btn.pressed.connect(func():
			if GameState.has_method("upgrade_talent") and GameState.upgrade_talent(tid):
				refresh()
		)
		cv.add_child(up_btn)
