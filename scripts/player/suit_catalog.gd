class_name SuitCatalog
extends RefCounted

## Original superhero costumes applied directly to the live 3D character rig.
## Default suit uses high-contrast Crimson Red & Royal Blue so the hero reads crisply
## against daylight skies, golden sunsets, and night cityscapes.

static func get_all_suits() -> Dictionary:
	return {
		"crimson_aegis": {
			"id": "crimson_aegis",
			"name": "Crimson Aegis",
			"description": "Iconic crimson & royal cobalt athletic weave with crisp white lenses and crest.",
			"unlock_hint": "Default",
			"primary": Color(0.84, 0.14, 0.18),
			"secondary": Color(0.11, 0.34, 0.78),
			"accent": Color(0.95, 0.97, 1.0),
			"visor": Color(0.96, 0.99, 1.0),
			"metallic": 0.24,
			"roughness": 0.36,
			"emission_energy": 0.9,
			"trail_color": Color(0.95, 0.98, 1.0, 0.65),
			"web_color": Color(0.96, 0.98, 1.0),
		},
		"solar_flare": {
			"id": "solar_flare",
			"name": "Solar Flare",
			"description": "High-visibility rescue armor in scarlet and burnished gold.",
			"unlock_hint": "Complete Chapter 1",
			"primary": Color(0.88, 0.22, 0.12),
			"secondary": Color(0.24, 0.18, 0.16),
			"accent": Color(1.0, 0.78, 0.22),
			"visor": Color(1.0, 0.94, 0.68),
			"metallic": 0.45,
			"roughness": 0.28,
			"emission_energy": 1.1,
			"trail_color": Color(1.0, 0.68, 0.22, 0.72),
			"web_color": Color(1.0, 0.96, 0.86),
		},
		"bio_emerald": {
			"id": "bio_emerald",
			"name": "Bio-Emerald",
			"description": "Field-tested emerald and slate weave with pale jade seams.",
			"unlock_hint": "Complete Chapter 2",
			"primary": Color(0.1, 0.56, 0.36),
			"secondary": Color(0.18, 0.24, 0.28),
			"accent": Color(0.66, 1.0, 0.78),
			"visor": Color(0.86, 1.0, 0.92),
			"metallic": 0.38,
			"roughness": 0.32,
			"emission_energy": 1.0,
			"trail_color": Color(0.42, 0.98, 0.68, 0.65),
			"web_color": Color(0.88, 1.0, 0.94),
		},
		"arctic_veil": {
			"id": "arctic_veil",
			"name": "Arctic Veil",
			"description": "Ceramic pearl-white tactical shell with glacier-blue armor panels.",
			"unlock_hint": "Complete Chapter 3",
			"primary": Color(0.9, 0.93, 0.97),
			"secondary": Color(0.18, 0.42, 0.72),
			"accent": Color(0.32, 0.78, 1.0),
			"visor": Color(0.85, 0.96, 1.0),
			"metallic": 0.16,
			"roughness": 0.22,
			"emission_energy": 0.85,
			"trail_color": Color(0.62, 0.88, 1.0, 0.62),
			"web_color": Color(0.95, 0.98, 1.0),
		},
		"midnight_pulse": {
			"id": "midnight_pulse",
			"name": "Midnight Pulse",
			"description": "Deep indigo night-patrol suit accented with bright electric cyan lines.",
			"unlock_hint": "Collect 6 Data Shards",
			"primary": Color(0.14, 0.22, 0.44),
			"secondary": Color(0.1, 0.14, 0.26),
			"accent": Color(0.24, 0.9, 1.0),
			"visor": Color(0.76, 0.98, 1.0),
			"metallic": 0.32,
			"roughness": 0.34,
			"emission_energy": 1.4,
			"trail_color": Color(0.24, 0.9, 1.0, 0.68),
			"web_color": Color(0.9, 0.98, 1.0),
		},
		"aegis_prime": {
			"id": "aegis_prime",
			"name": "Aegis Prime",
			"description": "Masterwork Helios Bay guardian armor in royal cobalt, pearl & gold.",
			"unlock_hint": "Complete Campaign",
			"primary": Color(0.16, 0.28, 0.74),
			"secondary": Color(0.88, 0.9, 0.94),
			"accent": Color(1.0, 0.82, 0.26),
			"visor": Color(0.94, 0.98, 1.0),
			"metallic": 0.62,
			"roughness": 0.2,
			"emission_energy": 1.3,
			"trail_color": Color(1.0, 0.84, 0.36, 0.75),
			"web_color": Color(1.0, 0.97, 0.88),
		},
	}

static func get_suit(suit_id: String) -> Dictionary:
	var all: Dictionary = get_all_suits()
	if all.has(suit_id):
		return all[suit_id] as Dictionary
	return all["crimson_aegis"] as Dictionary

static func get_suit_ids() -> Array[String]:
	return [
		"crimson_aegis",
		"solar_flare",
		"bio_emerald",
		"arctic_veil",
		"midnight_pulse",
		"aegis_prime",
	]
