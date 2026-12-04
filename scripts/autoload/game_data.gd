extends Node

const GAME_VERSION_INT := 5
const GAME_VERSION_LABEL := "1.3.0"

const ZONE_ORDER := ["hub", "solar_meadow", "crystal_canyon", "crimson_reactor", "wave_arena", "ancient_vault"]

const ZONES := {
	"hub": {
		"id": "hub",
		"name_ar": "مدينة الآليين",
		"subtitle_ar": "منطقة آمنة — المقر الرئيسي",
		"rec_level": 1,
		"center": Vector3(0.0, 0.0, 0.0),
		"radius": 26.0,
		"min": Vector2(-27.0, -27.0),
		"max": Vector2(27.0, 27.0),
		"color": Color(0.22, 0.82, 0.96)
	},
	"solar_meadow": {
		"id": "solar_meadow",
		"name_ar": "المرج الشمسي",
		"subtitle_ar": "المستوى 1 - 2",
		"rec_level": 1,
		"center": Vector3(60.0, 0.0, 0.0),
		"boss_pos": Vector3(76.0, 0.0, 0.0),
		"min": Vector2(28.0, -44.0),
		"max": Vector2(92.0, 44.0),
		"color": Color(0.32, 0.88, 0.36)
	},
	"crystal_canyon": {
		"id": "crystal_canyon",
		"name_ar": "وادي الكريستال",
		"subtitle_ar": "المستوى 3 - 4",
		"rec_level": 3,
		"center": Vector3(0.0, 0.0, -60.0),
		"boss_pos": Vector3(0.0, 0.0, -78.0),
		"min": Vector2(-42.0, -94.0),
		"max": Vector2(42.0, -28.0),
		"color": Color(0.95, 0.65, 0.25)
	},
	"crimson_reactor": {
		"id": "crimson_reactor",
		"name_ar": "المفاعل القرمزي",
		"subtitle_ar": "المستوى 5 - 6",
		"rec_level": 5,
		"center": Vector3(-60.0, 0.0, 0.0),
		"boss_pos": Vector3(-76.0, 0.0, 0.0),
		"min": Vector2(-92.0, -44.0),
		"max": Vector2(-28.0, 44.0),
		"color": Color(0.98, 0.32, 0.28)
	},
	"wave_arena": {
		"id": "wave_arena",
		"name_ar": "حلبة الموجات",
		"subtitle_ar": "تحدي البقاء اللانهائي",
		"rec_level": 2,
		"center": Vector3(0.0, 0.0, 58.0),
		"min": Vector2(-24.0, 30.0),
		"max": Vector2(24.0, 86.0),
		"color": Color(0.75, 0.32, 1.0)
	},
	"ancient_vault": {
		"id": "ancient_vault",
		"name_ar": "الخزنة القديمة",
		"subtitle_ar": "المستوى 7 — معقل الزعيم الأسطوري",
		"rec_level": 7,
		"center": Vector3(64.0, 0.0, -64.0),
		"boss_pos": Vector3(64.0, 0.0, -64.0),
		"min": Vector2(44.0, -88.0),
		"max": Vector2(88.0, -44.0),
		"color": Color(1.0, 0.84, 0.22)
	}
}

const MATERIAL_ORDER := [
	"energy_cell",
	"crystal_shard",
	"sentinel_gear",
	"plasma_core",
	"overlord_heart",
	"archon_sigil"
]

const MATERIALS := {
	"energy_cell": {
		"id": "energy_cell",
		"name_ar": "بطارية طاقة",
		"desc_ar": "تسقط من الروبوتات الطائرة في المرج الشمسي",
		"color": Color(0.22, 0.92, 1.0),
		"is_relic": false
	},
	"crystal_shard": {
		"id": "crystal_shard",
		"name_ar": "شريحة كريستال",
		"desc_ar": "تسقط من روبوتات الصدمة وحراس النواة",
		"color": Color(0.78, 0.42, 1.0),
		"is_relic": false
	},
	"sentinel_gear": {
		"id": "sentinel_gear",
		"name_ar": "ترس الحارس",
		"desc_ar": "غنيمة نادرة تسقط عند هزيمة الزعيم الحارس الحديدي",
		"color": Color(1.0, 0.82, 0.18),
		"is_relic": true
	},
	"plasma_core": {
		"id": "plasma_core",
		"name_ar": "نواة البلازما",
		"desc_ar": "غنيمة نادرة تسقط عند هزيمة الزعيم مخلب البلازما",
		"color": Color(0.98, 0.28, 0.88),
		"is_relic": true
	},
	"overlord_heart": {
		"id": "overlord_heart",
		"name_ar": "قلب الإمبراطور",
		"desc_ar": "أقوى نواة آلية تسقط من الإمبراطور الآلي X-9",
		"color": Color(1.0, 0.24, 0.22),
		"is_relic": true
	},
	"archon_sigil": {
		"id": "archon_sigil",
		"name_ar": "ختم أركون الخالد",
		"desc_ar": "ختم أسطوري يسقط عند هزيمة الحارس أركون-أوميغا في الخزنة القديمة",
		"color": Color(1.0, 0.86, 0.22),
		"is_relic": true
	}
}

const WEAPON_ORDER := [
	"plasma_pistol",
	"twin_pulse",
	"laser_rifle",
	"arc_cannon",
	"hypernova_cannon",
	"aegis_prism"
]

const WEAPONS := {
	"plasma_pistol": {
		"id": "plasma_pistol",
		"name_ar": "مسدس البلازما",
		"desc_ar": "سلاح قياسي متوازن وسريع لإطلاق طلقات البلازما",
		"trait_ar": "متوازن وسريع",
		"damage": 22.0,
		"cooldown": 0.28,
		"range": 14.5,
		"proj_speed": 26.0,
		"proj_count": 1,
		"spread_deg": 0.0,
		"pierce": false,
		"aoe_radius": 0.0,
		"proj_scale": 1.0,
		"color": Color(0.18, 0.90, 1.0),
		"sfx": "laser",
		"unlock_scrap": 0,
		"unlock_materials": {},
		"upgrade_base_scrap": 45,
		"max_level": 10
	},
	"twin_pulse": {
		"id": "twin_pulse",
		"name_ar": "النبض المزدوج",
		"desc_ar": "يطلق طلقتين متوازيتين بسرعة إطلاق عالية",
		"trait_ar": "طلقتان متوازيتان",
		"damage": 17.0,
		"cooldown": 0.22,
		"range": 15.0,
		"proj_speed": 28.0,
		"proj_count": 2,
		"spread_deg": 4.0,
		"pierce": false,
		"aoe_radius": 0.0,
		"proj_scale": 0.9,
		"color": Color(0.25, 0.65, 1.0),
		"sfx": "smg",
		"unlock_scrap": 120,
		"unlock_materials": {"energy_cell": 2},
		"upgrade_base_scrap": 65,
		"max_level": 10
	},
	"laser_rifle": {
		"id": "laser_rifle",
		"name_ar": "بندقية الليزر",
		"desc_ar": "شعاع ليزر فائق السرعة يخترق الأعداء المتتاليين",
		"trait_ar": "يخترق الأعداء",
		"damage": 42.0,
		"cooldown": 0.42,
		"range": 19.0,
		"proj_speed": 40.0,
		"proj_count": 1,
		"spread_deg": 0.0,
		"pierce": true,
		"aoe_radius": 0.0,
		"proj_scale": 1.15,
		"color": Color(0.28, 1.0, 0.55),
		"sfx": "laser",
		"unlock_scrap": 260,
		"unlock_materials": {"sentinel_gear": 1},
		"upgrade_base_scrap": 90,
		"max_level": 10
	},
	"arc_cannon": {
		"id": "arc_cannon",
		"name_ar": "مدفع القوس",
		"desc_ar": "ثلاث كرات كهربائية منتشرة تسحق المجموعات القريبة",
		"trait_ar": "انتشار 3 طلقات",
		"damage": 26.0,
		"cooldown": 0.44,
		"range": 13.5,
		"proj_speed": 24.0,
		"proj_count": 3,
		"spread_deg": 18.0,
		"pierce": false,
		"aoe_radius": 0.0,
		"proj_scale": 1.15,
		"color": Color(0.88, 0.32, 1.0),
		"sfx": "smg",
		"unlock_scrap": 480,
		"unlock_materials": {"plasma_core": 1},
		"upgrade_base_scrap": 120,
		"max_level": 10
	},
	"hypernova_cannon": {
		"id": "hypernova_cannon",
		"name_ar": "مدفع السوبرنوفا",
		"desc_ar": "قذائف طاقة عملاقة تنفجر وتلحق ضرراً جماعياً",
		"trait_ar": "انفجار واسع المدى",
		"damage": 68.0,
		"cooldown": 0.58,
		"range": 17.5,
		"proj_speed": 22.0,
		"proj_count": 1,
		"spread_deg": 0.0,
		"pierce": false,
		"aoe_radius": 3.8,
		"proj_scale": 1.55,
		"color": Color(1.0, 0.55, 0.12),
		"sfx": "heavy",
		"unlock_scrap": 1000,
		"unlock_materials": {"overlord_heart": 1},
		"upgrade_base_scrap": 160,
		"max_level": 10
	},
	"aegis_prism": {
		"id": "aegis_prism",
		"name_ar": "منشور الإيجيس الخالد",
		"desc_ar": "سلاح الخزنة الأسطوري: يطلق 3 حزم ليزر ذهبية خارقة تنفجر عند كل إصابة",
		"trait_ar": "3 حزم خارقة + انفجار",
		"damage": 58.0,
		"cooldown": 0.34,
		"range": 20.0,
		"proj_speed": 36.0,
		"proj_count": 3,
		"spread_deg": 11.0,
		"pierce": true,
		"aoe_radius": 2.8,
		"proj_scale": 1.35,
		"color": Color(1.0, 0.86, 0.22),
		"sfx": "heavy",
		"unlock_scrap": 1400,
		"unlock_materials": {"archon_sigil": 1},
		"upgrade_base_scrap": 210,
		"max_level": 10
	}
}

const ENEMIES := {
	"scout_bot": {
		"id": "scout_bot",
		"name_ar": "روبوت كشاف",
		"zone": "solar_meadow",
		"level": 1,
		"is_boss": false,
		"ai": "shooter",
		"max_hp": 60.0,
		"speed": 4.2,
		"damage": 8.0,
		"fire_cd": 1.7,
		"range": 10.5,
		"aggro_range": 16.0,
		"xp": 18,
		"scrap_min": 8,
		"scrap_max": 14,
		"drop_material": "",
		"drop_chance": 0.0,
		"scale": 1.0,
		"color": Color(0.95, 0.28, 0.25)
	},
	"hover_drone": {
		"id": "hover_drone",
		"name_ar": "روبوت طائر",
		"zone": "solar_meadow",
		"level": 2,
		"is_boss": false,
		"ai": "hover",
		"max_hp": 78.0,
		"speed": 5.5,
		"damage": 10.0,
		"fire_cd": 1.35,
		"range": 11.5,
		"aggro_range": 17.0,
		"xp": 26,
		"scrap_min": 12,
		"scrap_max": 18,
		"drop_material": "energy_cell",
		"drop_chance": 0.85,
		"scale": 0.95,
		"color": Color(0.22, 0.82, 0.96)
	},
	"boss_sentinel": {
		"id": "boss_sentinel",
		"name_ar": "الزعيم: الحارس الحديدي",
		"zone": "solar_meadow",
		"level": 2,
		"is_boss": true,
		"ai": "boss",
		"max_hp": 460.0,
		"speed": 3.4,
		"damage": 16.0,
		"fire_cd": 1.15,
		"range": 15.0,
		"aggro_range": 20.0,
		"xp": 140,
		"scrap_min": 75,
		"scrap_max": 95,
		"drop_material": "sentinel_gear",
		"drop_chance": 1.0,
		"scale": 1.85,
		"color": Color(1.0, 0.72, 0.14)
	},
	"sniper_bot": {
		"id": "sniper_bot",
		"name_ar": "قناص الليزر",
		"zone": "crystal_canyon",
		"level": 3,
		"is_boss": false,
		"ai": "sniper",
		"max_hp": 115.0,
		"speed": 3.6,
		"damage": 20.0,
		"fire_cd": 2.3,
		"range": 16.5,
		"aggro_range": 19.0,
		"xp": 42,
		"scrap_min": 18,
		"scrap_max": 26,
		"drop_material": "",
		"drop_chance": 0.0,
		"scale": 1.05,
		"color": Color(1.0, 0.45, 0.15)
	},
	"charger_bot": {
		"id": "charger_bot",
		"name_ar": "روبوت الصدمة",
		"zone": "crystal_canyon",
		"level": 4,
		"is_boss": false,
		"ai": "charger",
		"max_hp": 155.0,
		"speed": 4.8,
		"damage": 22.0,
		"fire_cd": 2.0,
		"range": 9.5,
		"aggro_range": 17.0,
		"xp": 54,
		"scrap_min": 22,
		"scrap_max": 32,
		"drop_material": "crystal_shard",
		"drop_chance": 0.85,
		"scale": 1.18,
		"color": Color(0.66, 0.28, 0.96)
	},
	"boss_stalker": {
		"id": "boss_stalker",
		"name_ar": "الزعيم: مخلب البلازما",
		"zone": "crystal_canyon",
		"level": 4,
		"is_boss": true,
		"ai": "boss",
		"max_hp": 920.0,
		"speed": 4.2,
		"damage": 24.0,
		"fire_cd": 1.0,
		"range": 16.5,
		"aggro_range": 22.0,
		"xp": 280,
		"scrap_min": 140,
		"scrap_max": 180,
		"drop_material": "plasma_core",
		"drop_chance": 1.0,
		"scale": 1.95,
		"color": Color(0.92, 0.25, 0.88)
	},
	"heavy_gunner": {
		"id": "heavy_gunner",
		"name_ar": "مدفعجي ثقيل",
		"zone": "crimson_reactor",
		"level": 5,
		"is_boss": false,
		"ai": "gunner",
		"max_hp": 225.0,
		"speed": 3.4,
		"damage": 18.0,
		"fire_cd": 1.5,
		"range": 13.5,
		"aggro_range": 18.0,
		"xp": 75,
		"scrap_min": 32,
		"scrap_max": 46,
		"drop_material": "",
		"drop_chance": 0.0,
		"scale": 1.25,
		"color": Color(0.96, 0.36, 0.16)
	},
	"core_guard": {
		"id": "core_guard",
		"name_ar": "حارس النواة",
		"zone": "crimson_reactor",
		"level": 5,
		"is_boss": false,
		"ai": "gunner",
		"max_hp": 265.0,
		"speed": 3.8,
		"damage": 21.0,
		"fire_cd": 1.35,
		"range": 14.0,
		"aggro_range": 18.0,
		"xp": 88,
		"scrap_min": 38,
		"scrap_max": 52,
		"drop_material": "crystal_shard",
		"drop_chance": 0.65,
		"scale": 1.3,
		"color": Color(0.98, 0.78, 0.2)
	},
	"boss_overlord": {
		"id": "boss_overlord",
		"name_ar": "الزعيم النهائي: الإمبراطور X-9",
		"zone": "crimson_reactor",
		"level": 6,
		"is_boss": true,
		"ai": "boss",
		"max_hp": 1650.0,
		"speed": 4.0,
		"damage": 28.0,
		"fire_cd": 0.9,
		"range": 17.5,
		"aggro_range": 23.0,
		"xp": 600,
		"scrap_min": 280,
		"scrap_max": 360,
		"drop_material": "overlord_heart",
		"drop_chance": 1.0,
		"scale": 2.2,
		"color": Color(1.0, 0.18, 0.18)
	},
	"boss_archon": {
		"id": "boss_archon",
		"name_ar": "الحارس الأسطوري: أركون-أوميغا",
		"zone": "ancient_vault",
		"level": 7,
		"is_boss": true,
		"ai": "boss_archon",
		"max_hp": 2600.0,
		"speed": 4.5,
		"damage": 32.0,
		"fire_cd": 0.85,
		"range": 19.0,
		"aggro_range": 24.0,
		"xp": 1200,
		"scrap_min": 500,
		"scrap_max": 650,
		"drop_material": "archon_sigil",
		"drop_chance": 1.0,
		"scale": 2.3,
		"color": Color(1.0, 0.82, 0.20)
	}
}

const QUEST_ORDER := [
	"q1_scouts",
	"q2_drones",
	"q3_boss_sentinel",
	"q4_snipers",
	"q5_chargers",
	"q6_boss_stalker",
	"q7_reactor",
	"q8_boss_overlord",
	"q9_ancient_vault",
	"q_endless_bounty"
]

const QUESTS := {
	"q1_scouts": {
		"id": "q1_scouts",
		"title_ar": "دفاع البوابة الشرقية",
		"desc_ar": "اخرج إلى المرج الشمسي شرق المدينة ودمّر 10 روبوتات كشافة.",
		"min_level": 1,
		"prereq": "",
		"repeatable": false,
		"zone": "solar_meadow",
		"target_pos": Vector3(52.0, 0.0, 0.0),
		"objectives": [
			{"type": "kill", "target": "scout_bot", "count": 10, "label_ar": "روبوت كشاف"}
		],
		"reward_xp": 110,
		"reward_scrap": 120
	},
	"q2_drones": {
		"id": "q2_drones",
		"title_ar": "جمع بطاريات الطاقة",
		"desc_ar": "اصطد الروبوتات الطائرة في المرج الشمسي واجمع 5 بطاريات طاقة لتطوير الأسلحة.",
		"min_level": 1,
		"prereq": "q1_scouts",
		"repeatable": false,
		"zone": "solar_meadow",
		"target_pos": Vector3(58.0, 0.0, 14.0),
		"objectives": [
			{"type": "kill", "target": "hover_drone", "count": 8, "label_ar": "روبوت طائر"},
			{"type": "collect", "target": "energy_cell", "count": 5, "label_ar": "بطارية طاقة"}
		],
		"reward_xp": 190,
		"reward_scrap": 180
	},
	"q3_boss_sentinel": {
		"id": "q3_boss_sentinel",
		"title_ar": "سقوط الحارس الحديدي",
		"desc_ar": "واجه زعيم المرج الشمسي «الحارس الحديدي» في حلبته والتقط «ترس الحارس» الذي يسقط منه!",
		"min_level": 2,
		"prereq": "q2_drones",
		"repeatable": false,
		"zone": "solar_meadow",
		"target_pos": Vector3(76.0, 0.0, 0.0),
		"objectives": [
			{"type": "kill", "target": "boss_sentinel", "count": 1, "label_ar": "الزعيم: الحارس الحديدي"},
			{"type": "collect", "target": "sentinel_gear", "count": 1, "label_ar": "ترس الحارس"}
		],
		"reward_xp": 300,
		"reward_scrap": 300
	},
	"q4_snipers": {
		"id": "q4_snipers",
		"title_ar": "تطهير وادي الكريستال",
		"desc_ar": "توجّه شمالاً إلى وادي الكريستال وتخلص من 10 قناصين ليزر.",
		"min_level": 3,
		"prereq": "q3_boss_sentinel",
		"repeatable": false,
		"zone": "crystal_canyon",
		"target_pos": Vector3(0.0, 0.0, -54.0),
		"objectives": [
			{"type": "kill", "target": "sniper_bot", "count": 10, "label_ar": "قناص الليزر"}
		],
		"reward_xp": 380,
		"reward_scrap": 360
	},
	"q5_chargers": {
		"id": "q5_chargers",
		"title_ar": "شرائح الكريستال النادرة",
		"desc_ar": "اهزم روبوتات الصدمة في وادي الكريستال واجمع 6 شرائح كريستال.",
		"min_level": 3,
		"prereq": "q4_snipers",
		"repeatable": false,
		"zone": "crystal_canyon",
		"target_pos": Vector3(-14.0, 0.0, -64.0),
		"objectives": [
			{"type": "kill", "target": "charger_bot", "count": 8, "label_ar": "روبوت الصدمة"},
			{"type": "collect", "target": "crystal_shard", "count": 6, "label_ar": "شريحة كريستال"}
		],
		"reward_xp": 480,
		"reward_scrap": 450
	},
	"q6_boss_stalker": {
		"id": "q6_boss_stalker",
		"title_ar": "مطاردة مخلب البلازما",
		"desc_ar": "اقضِ على زعيم وادي الكريستال «مخلب البلازما» واحصل على «نواة البلازما».",
		"min_level": 4,
		"prereq": "q5_chargers",
		"repeatable": false,
		"zone": "crystal_canyon",
		"target_pos": Vector3(0.0, 0.0, -78.0),
		"objectives": [
			{"type": "kill", "target": "boss_stalker", "count": 1, "label_ar": "الزعيم: مخلب البلازما"},
			{"type": "collect", "target": "plasma_core", "count": 1, "label_ar": "نواة البلازما"}
		],
		"reward_xp": 700,
		"reward_scrap": 650
	},
	"q7_reactor": {
		"id": "q7_reactor",
		"title_ar": "اقتحام المفاعل القرمزي",
		"desc_ar": "ادخل المفاعل القرمزي غرب المدينة ودمّر 10 مدفعجية ثقال.",
		"min_level": 5,
		"prereq": "q6_boss_stalker",
		"repeatable": false,
		"zone": "crimson_reactor",
		"target_pos": Vector3(-54.0, 0.0, 0.0),
		"objectives": [
			{"type": "kill", "target": "heavy_gunner", "count": 10, "label_ar": "مدفعجي ثقيل"}
		],
		"reward_xp": 900,
		"reward_scrap": 800
	},
	"q8_boss_overlord": {
		"id": "q8_boss_overlord",
		"title_ar": "عرش الإمبراطور الآلي",
		"desc_ar": "تحدَّ الإمبراطور الآلي X-9 في قلعة المفاعل والتقط «قلب الإمبراطور» الأسطوري!",
		"min_level": 6,
		"prereq": "q7_reactor",
		"repeatable": false,
		"zone": "crimson_reactor",
		"target_pos": Vector3(-76.0, 0.0, 0.0),
		"objectives": [
			{"type": "kill", "target": "boss_overlord", "count": 1, "label_ar": "الإمبراطور X-9"},
			{"type": "collect", "target": "overlord_heart", "count": 1, "label_ar": "قلب الإمبراطور"}
		],
		"reward_xp": 1500,
		"reward_scrap": 1600
	},
	"q9_ancient_vault": {
		"id": "q9_ancient_vault",
		"title_ar": "سر الخزنة القديمة",
		"desc_ar": "افتح بوابة الخزنة القديمة شمال شرق المدينة واهزم الحارس الأسطوري أركون-أوميغا!",
		"min_level": 6,
		"prereq": "q8_boss_overlord",
		"repeatable": false,
		"zone": "ancient_vault",
		"target_pos": Vector3(64.0, 0.0, -64.0),
		"objectives": [
			{"type": "kill", "target": "boss_archon", "count": 1, "label_ar": "الحارس الأسطوري: أركون-أوميغا"},
			{"type": "collect", "target": "archon_sigil", "count": 1, "label_ar": "ختم أركون الخالد"}
		],
		"reward_xp": 2000,
		"reward_scrap": 2000
	},
	"q_endless_bounty": {
		"id": "q_endless_bounty",
		"title_ar": "مكافأة الصياد المتكررة",
		"desc_ar": "دمّر أي 12 روبوتاً معادياً في العالم المفتوح لجمع الخردة والخبرة باستمرار.",
		"min_level": 5,
		"prereq": "q6_boss_stalker",
		"repeatable": true,
		"zone": "crimson_reactor",
		"target_pos": Vector3(-56.0, 0.0, 0.0),
		"objectives": [
			{"type": "kill", "target": "any", "count": 12, "label_ar": "أي روبوت معادٍ"}
		],
		"reward_xp": 420,
		"reward_scrap": 500
	}
}

const TALENT_ORDER := ["crit_core", "thruster_boost", "armor_plating", "loot_magnet", "nova_reactor", "fire_overclock"]

const TALENTS := {
	"crit_core": {
		"id": "crit_core",
		"name_ar": "نواة الضربة الحرجة",
		"desc_ar": "لكل مستوى: +4% فرصة ضربة حرجة و +10% ضرر حرج",
		"max_rank": 5,
		"base_scrap": 60,
		"step_scrap": 45,
		"color": Color(1.0, 0.84, 0.20)
	},
	"thruster_boost": {
		"id": "thruster_boost",
		"name_ar": "معزّز المحركات والداش",
		"desc_ar": "لكل مستوى: +6% سرعة حركة و -10% وقت انتظار الداش",
		"max_rank": 5,
		"base_scrap": 55,
		"step_scrap": 40,
		"color": Color(0.24, 0.90, 1.0)
	},
	"armor_plating": {
		"id": "armor_plating",
		"name_ar": "درع التيتانيوم والتجدد",
		"desc_ar": "لكل مستوى: +25 صحة قصوى و +1.5 تجدد صحة/ث أثناء القتال",
		"max_rank": 5,
		"base_scrap": 50,
		"step_scrap": 40,
		"color": Color(0.32, 0.96, 0.52)
	},
	"loot_magnet": {
		"id": "loot_magnet",
		"name_ar": "مغناطيس الغنائم المتقدم",
		"desc_ar": "لكل مستوى: +2.2م مدى سحب الغنائم و +8% خردة إضافية",
		"max_rank": 5,
		"base_scrap": 45,
		"step_scrap": 35,
		"color": Color(0.84, 0.44, 1.0)
	},
	"nova_reactor": {
		"id": "nova_reactor",
		"name_ar": "مفاعل النوفا الفائق",
		"desc_ar": "لكل مستوى: +18% شحن النوفا، +15% ضرر، و +0.8م مدى",
		"max_rank": 5,
		"base_scrap": 65,
		"step_scrap": 45,
		"color": Color(1.0, 0.42, 0.22)
	},
	"fire_overclock": {
		"id": "fire_overclock",
		"name_ar": "مسرّع إطلاق النار",
		"desc_ar": "لكل مستوى: +7% سرعة إطلاق نار و +5% ضرر سلاح إضافي",
		"max_rank": 5,
		"base_scrap": 75,
		"step_scrap": 55,
		"color": Color(1.0, 0.34, 0.48)
	}
}

static func talent_scrap_cost(talent_id: String, current_rank: int) -> int:
	var t: Dictionary = TALENTS.get(talent_id, TALENTS["crit_core"])
	return int(t["base_scrap"]) + maxi(0, current_rank) * int(t["step_scrap"])

static func xp_required_for_level(lvl: int) -> int:
	return 90 + (lvl - 1) * 85 + (lvl - 1) * (lvl - 1) * 20

static func max_hp_for_level(lvl: int) -> float:
	return 120.0 + float(lvl - 1) * 30.0

static func hero_damage_multiplier(lvl: int) -> float:
	return 1.0 + float(lvl - 1) * 0.12

static func weapon_upgrade_cost(weapon_id: String, current_level: int) -> int:
	var w: Dictionary = WEAPONS.get(weapon_id, WEAPONS["plasma_pistol"])
	return int(w["upgrade_base_scrap"]) * current_level

static func weapon_stats(weapon_id: String, weapon_level: int, hero_level: int) -> Dictionary:
	var base: Dictionary = WEAPONS.get(weapon_id, WEAPONS["plasma_pistol"]).duplicate(true)
	var lvl_bonus := 1.0 + float(max(0, weapon_level - 1)) * 0.18
	var hero_bonus := hero_damage_multiplier(hero_level)
	base["damage"] = round(float(base["damage"]) * lvl_bonus * hero_bonus)
	base["cooldown"] = max(0.14, float(base["cooldown"]) * (1.0 - float(max(0, weapon_level - 1)) * 0.025))
	base["weapon_level"] = weapon_level
	return base

static func get_zone_at_position(pos: Vector3) -> String:
	var p2 := Vector2(pos.x, pos.z)
	if p2.length() <= float(ZONES["hub"]["radius"]):
		return "hub"
	for zid in ["ancient_vault", "solar_meadow", "crystal_canyon", "crimson_reactor", "wave_arena"]:
		var z: Dictionary = ZONES[zid]
		var zmin: Vector2 = z["min"]
		var zmax: Vector2 = z["max"]
		if p2.x >= zmin.x and p2.x <= zmax.x and p2.y >= zmin.y and p2.y <= zmax.y:
			return zid
	if p2.x > 24.0:
		return "solar_meadow"
	if p2.y < -24.0:
		return "crystal_canyon"
	if p2.x < -24.0:
		return "crimson_reactor"
	if p2.y > 24.0:
		return "wave_arena"
	return "hub"
