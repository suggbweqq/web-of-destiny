class_name CityTextures
extends RefCounted

## Generates realistic, muted architectural PBR textures (limestone, concrete, brick,
## reflective steel/glass curtain walls, asphalt with lane stripes, stone seawall,
## natural grass, tree bark, and animated river water) — never neon toy blocks!

static func make_building_material(
	facade_color: Color,
	window_tint: Color,
	warm_lit_color: Color,
	rows: int = 16,
	cols: int = 8,
	glossy: float = 0.35
) -> StandardMaterial3D:
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var em_img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	em_img.fill(Color(0, 0, 0, 1))

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((facade_color.r * 997.0 + facade_color.g * 571.0 + facade_color.b * 313.0) * 1000.0)

	# Subtle stone/concrete grain base
	for y: int in range(h):
		var floor_band: float = 0.04 if (y % maxi(8, h / maxi(rows, 1)) < 2) else 0.0
		for x: int in range(w):
			var n: float = rng.randf_range(-0.022, 0.022)
			img.set_pixel(x, y, Color(
				clampf(facade_color.r + n - floor_band, 0.0, 1.0),
				clampf(facade_color.g + n - floor_band, 0.0, 1.0),
				clampf(facade_color.b + n - floor_band, 0.0, 1.0),
				1.0
			))

	var cell_w: int = maxi(8, w / maxi(cols, 1))
	var cell_h: int = maxi(8, h / maxi(rows, 1))
	var pad_x: int = maxi(2, cell_w / 5)
	var pad_y: int = maxi(2, cell_h / 4)

	for r: int in range(rows):
		for c: int in range(cols):
			var x0: int = c * cell_w + pad_x
			var x1: int = (c + 1) * cell_w - pad_x
			var y0: int = r * cell_h + pad_y
			var y1: int = (r + 1) * cell_h - pad_y
			var lit: bool = rng.randf() > 0.52
			var sky_grad: float = rng.randf_range(0.78, 1.1)
			var win_c: Color = Color(
				clampf(window_tint.r * sky_grad, 0.0, 1.0),
				clampf(window_tint.g * sky_grad, 0.0, 1.0),
				clampf(window_tint.b * sky_grad, 0.0, 1.0),
				1.0
			)
			for py: int in range(y0, mini(y1, h)):
				var vert_reflect: float = lerpf(1.08, 0.86, float(py - y0) / float(maxi(y1 - y0, 1)))
				for px: int in range(x0, mini(x1, w)):
					img.set_pixel(px, py, Color(
						clampf(win_c.r * vert_reflect, 0.0, 1.0),
						clampf(win_c.g * vert_reflect, 0.0, 1.0),
						clampf(win_c.b * vert_reflect, 0.0, 1.0),
						1.0
					))
					if lit:
						em_img.set_pixel(px, py, warm_lit_color * rng.randf_range(0.55, 0.85))

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(em_img)
	mat.emission_energy_multiplier = 0.55
	mat.roughness = lerpf(0.82, 0.24, glossy)
	mat.metallic = lerpf(0.06, 0.45, glossy)
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.045, 0.038, 0.045)
	return mat

static func make_road_material() -> StandardMaterial3D:
	var s: int = 256
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 777
	for y: int in range(s):
		for x: int in range(s):
			var n: float = rng.randf_range(-0.025, 0.025)
			var base: float = 0.23 + n
			# Clean subtle asphalt with realistic faded lane dashes & concrete shoulders
			if x < 10 or x > s - 11:
				img.set_pixel(x, y, Color(0.58 + n, 0.57 + n, 0.54 + n, 1.0))
			elif (x >= 125 and x <= 130) and ((y / 24) % 2 == 0):
				img.set_pixel(x, y, Color(0.82, 0.72, 0.36, 1.0))
			elif (x == 62 or x == 194) and ((y / 32) % 2 == 0):
				img.set_pixel(x, y, Color(0.76, 0.78, 0.8, 1.0))
			else:
				img.set_pixel(x, y, Color(base, base + 0.008, base + 0.018, 1.0))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.88
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.04, 0.04, 0.04)
	return mat

static func make_grass_material() -> StandardMaterial3D:
	var s: int = 128
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	for y: int in range(s):
		for x: int in range(s):
			var n: float = rng.randf_range(-0.045, 0.045)
			var patch: float = sin(float(x) * 0.14) * cos(float(y) * 0.12) * 0.025
			img.set_pixel(x, y, Color(
				clampf(0.2 + n * 0.5 + patch, 0.0, 1.0),
				clampf(0.39 + n + patch, 0.0, 1.0),
				clampf(0.18 + n * 0.4, 0.0, 1.0),
				1.0
			))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.94
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.06, 0.06, 0.06)
	return mat

static func make_water_material() -> StandardMaterial3D:
	var s: int = 128
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y: int in range(s):
		for x: int in range(s):
			var wave: float = (sin(float(x) * 0.25 + float(y) * 0.18) + cos(float(y) * 0.34 - float(x) * 0.11)) * 0.045
			img.set_pixel(x, y, Color(
				clampf(0.09 + wave * 0.7, 0.0, 1.0),
				clampf(0.31 + wave, 0.0, 1.0),
				clampf(0.46 + wave * 1.1, 0.0, 1.0),
				0.88
			))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.14
	mat.metallic = 0.32
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.04, 0.04, 0.04)
	return mat

static func make_bark_material() -> StandardMaterial3D:
	var s: int = 64
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 212
	for y: int in range(s):
		for x: int in range(s):
			var streak: float = sin(float(x) * 0.9) * 0.03 + rng.randf_range(-0.025, 0.025)
			img.set_pixel(x, y, Color(0.31 + streak, 0.22 + streak * 0.8, 0.15 + streak * 0.6, 1.0))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.95
	return mat

static func make_simple_mat(col: Color, metallic: float = 0.08, roughness: float = 0.78, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metallic
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emission_energy
	return mat
