class_name QuestDialog
extends Control

var _list_box: VBoxContainer
var _active_box: VBoxContainer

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
	panel.custom_minimum_size = Vector2(780, 520)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.07, 0.10, 0.17, 0.97), Color(0.24, 0.84, 1.0), 18, 3))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 46)
	vbox.add_child(header)
	var close_btn := UIThemeHelper.make_btn("إغلاق ✕", Color(0.55, 0.16, 0.18), Color(1.0, 0.35, 0.35), Vector2(110, 42), 18)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_dialog)
	header.add_child(close_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var title := UIThemeHelper.make_lbl("مركز القيادة والمهام — القائد راشد", 26, Color(0.32, 0.92, 1.0))
	header.add_child(title)

	# Active quest section
	_active_box = VBoxContainer.new()
	_active_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_active_box)

	var div := HSeparator.new()
	vbox.add_child(div)

	var avail_lbl := UIThemeHelper.make_lbl("المهام المتاحة والمستقبلية:", 20, Color(1.0, 0.85, 0.30))
	vbox.add_child(avail_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(740, 260)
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
	for ch in _active_box.get_children():
		ch.queue_free()
	for ch in _list_box.get_children():
		ch.queue_free()

	# 1. Active Quest Panel
	var aq_id := GameState.active_quest_id
	if not aq_id.is_empty() and GameData.QUESTS.has(aq_id):
		var q: Dictionary = GameData.QUESTS[aq_id]
		var card := PanelContainer.new()
		var ready := GameState.is_quest_ready_to_turn_in()
		card.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(
			Color(0.08, 0.22, 0.16, 0.95) if ready else Color(0.10, 0.16, 0.28, 0.95),
			Color(0.30, 1.0, 0.50) if ready else Color(0.30, 0.85, 1.0),
			12, 2
		))
		_active_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		if ready:
			var turn_btn := UIThemeHelper.make_btn("تسليم واستلام المكافأة ✓", Color(0.14, 0.62, 0.28), Color(0.35, 1.0, 0.55), Vector2(220, 52), 18)
			turn_btn.pressed.connect(func():
				GameState.turn_in_active_quest()
				refresh()
			)
			row.add_child(turn_btn)
		else:
			var status_lbl := UIThemeHelper.make_lbl("قيد التنفيذ...", 18, Color(0.55, 0.88, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
			status_lbl.custom_minimum_size = Vector2(150, 40)
			row.add_child(status_lbl)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_v)
		info_v.add_child(UIThemeHelper.make_lbl("المهمة الحالية: %s" % q["title_ar"], 21, Color(1.0, 0.92, 0.35)))
		info_v.add_child(UIThemeHelper.make_lbl(q["desc_ar"], 16, Color(0.88, 0.92, 0.98), HORIZONTAL_ALIGNMENT_RIGHT, true))

		var prog_parts: Array[String] = []
		for obj in q["objectives"]:
			var cur := GameState.get_objective_progress(aq_id, obj)
			prog_parts.append("%s: %d / %d" % [obj["label_ar"], cur, int(obj["count"])])
		info_v.add_child(UIThemeHelper.make_lbl("التقدم: " + "  |  ".join(prog_parts), 17, Color(0.45, 1.0, 0.68)))
	else:
		_active_box.add_child(UIThemeHelper.make_lbl("لا توجد مهمة نشطة حالياً — اختر مهمة جديدة بالأسفل!", 19, Color(1.0, 0.85, 0.35)))

	# 2. All Quests List
	for qid in GameData.QUEST_ORDER:
		var q: Dictionary = GameData.QUESTS[qid]
		var is_completed: bool = (not bool(q["repeatable"])) and GameState.completed_quests.has(qid)
		if is_completed:
			continue
		var is_active: bool = (GameState.active_quest_id == str(qid))
		var prereq_ok: bool = str(q["prereq"]).is_empty() or GameState.completed_quests.has(q["prereq"])
		var lvl_ok: bool = GameState.level >= int(q["min_level"])
		var can_take: bool = (not is_active) and prereq_ok and lvl_ok

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(
			Color(0.09, 0.13, 0.21, 0.92),
			Color(0.28, 0.85, 1.0) if can_take else Color(0.32, 0.36, 0.45),
			12, 2
		))
		_list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var btn_text := "قبول المهمة"
		if is_active:
			btn_text = "نشطة الآن"
		elif not lvl_ok:
			btn_text = "يتطلب لفل %d" % int(q["min_level"])
		elif not prereq_ok:
			btn_text = "أكمل السابقة"

		var accept_btn := UIThemeHelper.make_btn(btn_text, Color(0.14, 0.48, 0.78), Color(0.35, 0.90, 1.0), Vector2(150, 48), 17)
		accept_btn.disabled = not can_take
		if can_take:
			accept_btn.pressed.connect(func():
				GameState.accept_quest(qid)
				refresh()
			)
		row.add_child(accept_btn)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_v)
		var badge := " [متكررة]" if bool(q["repeatable"]) else ""
		info_v.add_child(UIThemeHelper.make_lbl("%s (لفل %d)%s" % [q["title_ar"], int(q["min_level"]), badge], 19, Color.WHITE))
		info_v.add_child(UIThemeHelper.make_lbl(q["desc_ar"], 15, Color(0.80, 0.86, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, true))
		info_v.add_child(UIThemeHelper.make_lbl("المكافأة: %d خردة  •  %d خبرة" % [int(q["reward_scrap"]), int(q["reward_xp"])], 15, Color(1.0, 0.84, 0.25)))
