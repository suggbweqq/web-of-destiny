class_name UpgradeCatalog
extends RefCounted

## Three-branch skill tree where every upgrade produces a tangible gameplay effect.

static func get_all_upgrades() -> Dictionary:
	return {
		# WEB ABILITIES
		"web_swing_control": {
			"id": "web_swing_control",
			"category": "Web",
			"name": "Pendulum Finesse",
			"description": "+22% swing pump torque and stronger lateral steering during arcs.",
			"cost": 1,
			"min_chapter": 1,
			"requires": "",
			"effects": {"mode": "mult", "swing_pump_mult": 1.22, "swing_steer_mult": 1.25},
		},
		"web_zip_velocity": {
			"id": "web_zip_velocity",
			"category": "Web",
			"name": "High-Tension Zip",
			"description": "+28% web zip burst speed and 25% shorter zip cooldown.",
			"cost": 1,
			"min_chapter": 1,
			"requires": "",
			"effects": {"mode": "mult", "web_zip_speed_mult": 1.28, "web_zip_cd_mult": 0.75},
		},
		"web_air_mastery": {
			"id": "web_air_mastery",
			"category": "Web",
			"name": "Slipstream Control",
			"description": "+30% air steering force and sharper dive-to-swing momentum conversion.",
			"cost": 2,
			"min_chapter": 2,
			"requires": "web_swing_control",
			"effects": {"mode": "mult", "air_control_mult": 1.3, "dive_boost_mult": 1.25},
		},
		"web_long_tether": {
			"id": "web_long_tether",
			"category": "Web",
			"name": "Skyline Reach",
			"description": "+18m maximum web attachment range for effortless high-altitude chaining.",
			"cost": 2,
			"min_chapter": 2,
			"requires": "web_zip_velocity",
			"effects": {"mode": "add", "web_range_bonus": 18.0},
		},

		# PHYSICAL ABILITIES
		"phys_sprint_agility": {
			"id": "phys_sprint_agility",
			"category": "Physical",
			"name": "Kinetic Stride",
			"description": "+18% sprint, wall-run speed, and stronger jump launch.",
			"cost": 1,
			"min_chapter": 1,
			"requires": "",
			"effects": {"mode": "mult", "ground_speed_mult": 1.18, "jump_mult": 1.14},
		},
		"phys_vitality": {
			"id": "phys_vitality",
			"category": "Physical",
			"name": "Resilient Frame",
			"description": "+50 maximum health and faster out-of-combat recovery.",
			"cost": 1,
			"min_chapter": 1,
			"requires": "",
			"effects": {"mode": "add", "max_hp_bonus": 50.0, "regen_bonus": 4.0},
		},
		"phys_combo_power": {
			"id": "phys_combo_power",
			"category": "Physical",
			"name": "Momentum Strikes",
			"description": "+30% melee & aerial attack power and extended combo window.",
			"cost": 2,
			"min_chapter": 2,
			"requires": "phys_sprint_agility",
			"effects": {"mode": "mult", "damage_mult": 1.3, "combo_window_mult": 1.35},
		},
		"phys_perfect_guard": {
			"id": "phys_perfect_guard",
			"category": "Physical",
			"name": "Reflex Counter",
			"description": "+40% dodge invulnerability window and bonus counterattack damage.",
			"cost": 2,
			"min_chapter": 3,
			"requires": "phys_vitality",
			"effects": {"mode": "mult", "dodge_window_mult": 1.4, "counter_mult": 1.35},
		},

		# SPECIAL ABILITIES
		"spec_web_snare": {
			"id": "spec_web_snare",
			"category": "Special",
			"name": "Anchor Snare",
			"description": "Web restraint holds enemies 60% longer and widens blast radius.",
			"cost": 1,
			"min_chapter": 1,
			"requires": "",
			"effects": {"mode": "mult", "snare_duration_mult": 1.6, "special_radius_mult": 1.25},
		},
		"spec_focus_surge": {
			"id": "spec_focus_surge",
			"category": "Special",
			"name": "Bio-Capacitor",
			"description": "+45% Focus gain from combos, dodges, and fast swinging.",
			"cost": 1,
			"min_chapter": 2,
			"requires": "spec_web_snare",
			"effects": {"mode": "mult", "focus_gain_mult": 1.45},
		},
		"spec_double_boost": {
			"id": "spec_double_boost",
			"category": "Special",
			"name": "Apex Surge",
			"description": "Special ability also unleashes a restorative shield pulse and +35% shockwave damage.",
			"cost": 2,
			"min_chapter": 3,
			"requires": "spec_focus_surge",
			"effects": {"mode": "add", "special_heal_bonus": 25.0, "special_damage_bonus": 22.0},
		},
		"spec_overdrive": {
			"id": "spec_overdrive",
			"category": "Special",
			"name": "Destiny Overdrive",
			"description": "Temporarily amplifies movement & attack power by +25% after triggering Special.",
			"cost": 3,
			"min_chapter": 4,
			"requires": "spec_double_boost",
			"effects": {"mode": "add", "overdrive_duration": 8.0},
		},
	}

static func get_categories() -> Array[String]:
	return ["Web", "Physical", "Special"]

static func get_ids_by_category(cat: String) -> Array[String]:
	var result: Array[String] = []
	var all: Dictionary = get_all_upgrades()
	for k: String in all.keys():
		var def: Dictionary = all[k] as Dictionary
		if str(def.get("category", "")) == cat:
			result.append(k)
	return result
