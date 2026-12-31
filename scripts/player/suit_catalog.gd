class_name SuitCatalog
extends RefCounted

## Original superhero costumes applied directly to the live 3D character rig.

static func get_all_suits() -> Dictionary:
	return {
		"midnight_pulse": {
			"id": "midnight_pulse",
			"name": "Midnight Pulse",
			"description": "Balanced carbon-weave street suit with electric cyan web lines.",
			"unlock_hint": "Default",
			"primary": Color(0.06, 0.1, 0.2),
			"secondary": Color(0.11, 0.16, 0.3),
			"accent": Color(0.18, 0.92, 1.0),
			"visor": Color(0.58, 0.98, 1.0),
			"metallic": 0.28,
			"roughness": 0.42,
			"emission_energy": 1.6,
			"trail_color": Color(0.18, 0.92, 1.0, 0.65),
			"web_color": Color(0.85, 0.97, 1.0),
		},
		"solar_flare": {
			"id": "solar_flare",
			"name": "Solar Flare",
			"description": "High-visibility rescue plating forged for thermal resilience.",
			"unlock_hint": "Complete Chapter 1",
			"primary": Color(0.76, 0.14, 0.12),
			"secondary": Color(0.16, 0.12, 0.14),
			"accent": Color(1.0, 0.68, 0.16),
			"visor": Color(1.0, 0.88, 0.42),
			"metallic": 0.42,
			"roughness": 0.32,
			"emission_energy": 1.9,
			"trail_color": Color(1.0, 0.56, 0.14, 0.72),
			"web_color": Color(1.0, 0.92, 0.72),
		},
		"bio_emerald": {
			"id": "bio_emerald",
			"name": "Bio-Emerald",
			"description": "Prototype lab weave infused with bioluminescent kinetic filaments.",
			"unlock_hint": "Complete Chapter 2",
			"primary": Color(0.05, 0.34, 0.22),
			"secondary": Color(0.08, 0.14, 0.16),
			"accent": Color(0.32, 1.0, 0.58),
			"visor": Color(0.68, 1.0, 0.82),
			"metallic": 0.55,
			"roughness": 0.28,
			"emission_energy": 2.1,
			"trail_color": Color(0.28, 1.0, 0.56, 0.68),
			"web_color": Color(0.78, 1.0, 0.88),
		},
		"arctic_veil": {
			"id": "arctic_veil",
			"name": "Arctic Veil",
			"description": "Ceramic-gloss tactical shell engineered for high-altitude chases.",
			"unlock_hint": "Complete Chapter 3",
			"primary": Color(0.86, 0.91, 0.96),
			"secondary": Color(0.14, 0.28, 0.46),
			"accent": Color(0.35, 0.78, 1.0),
			"visor": Color(0.75, 0.94, 1.0),
			"metallic": 0.18,
			"roughness": 0.2,
			"emission_energy": 1.4,
			"trail_color": Color(0.55, 0.86, 1.0, 0.65),
			"web_color": Color(0.92, 0.98, 1.0),
		},
		"obsidian_stealth": {
			"id": "obsidian_stealth",
			"name": "Obsidian Stealth",
			"description": "Ultra-matte recon weave with muted ultraviolet telemetry seams.",
			"unlock_hint": "Collect 6 Data Shards",
			"primary": Color(0.07, 0.07, 0.09),
			"secondary": Color(0.14, 0.1, 0.18),
			"accent": Color(0.68, 0.34, 1.0),
			"visor": Color(0.82, 0.56, 1.0),
			"metallic": 0.12,
			"roughness": 0.72,
			"emission_energy": 2.2,
			"trail_color": Color(0.64, 0.3, 1.0, 0.62),
			"web_color": Color(0.78, 0.68, 0.96),
		},
		"aegis_prime": {
			"id": "aegis_prime",
			"name": "Aegis Prime",
			"description": "Masterwork Helios Bay guardian armor unlocked by completing the story.",
			"unlock_hint": "Complete Campaign",
			"primary": Color(0.14, 0.18, 0.46),
			"secondary": Color(0.82, 0.86, 0.94),
			"accent": Color(1.0, 0.82, 0.3),
			"visor": Color(0.45, 0.96, 1.0),
			"metallic": 0.72,
			"roughness": 0.18,
			"emission_energy": 2.4,
			"trail_color": Color(0.98, 0.82, 0.38, 0.78),
			"web_color": Color(1.0, 0.96, 0.86),
		},
	}

static func get_suit(suit_id: String) -> Dictionary:
	var all: Dictionary = get_all_suits()
	if all.has(suit_id):
		return all[suit_id] as Dictionary
	return all["midnight_pulse"] as Dictionary

static func get_suit_ids() -> Array[String]:
	return [
		"midnight_pulse",
		"solar_flare",
		"bio_emerald",
		"arctic_veil",
		"obsidian_stealth",
		"aegis_prime",
	]
