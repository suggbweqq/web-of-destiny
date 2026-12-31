class_name CityTextures
extends RefCounted

## Generates crisp procedural textures & PBR materials for buildings, roads,
## park terrain, industrial metal, and underground concrete — zero missing assets,
## tiny memory footprint, crisp mipmaps on Android.

static func make_building_material(base_color: Color, window_color: Color, rows: int = 12, cols: int = 6, glossy: float = 0.25) -> StandardMaterial3D:
	var w: int = 128
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(base_color)

	var emissive_img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	emissive_img.fill(Color(0, 0, 0, 1))

	var cell_w: int = maxi(4, w / maxi(cols, 1))
	var cell_h: int = maxi(6, h / maxi(rows, 1))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((base_color.r * 997.0 + base_color.g * 571.0 + base_color.b * 313.0) * 100.0)

	for r: int in range(rows):
		for c: int in range(cols):
			var lit: bool = rng.randf() > 0.34
			var x0: int = c * cell_w + 3
			var x1: int = (c + 1) * cell_w - 3
			var y0: int = r * cell_h + 4
			var y1: int = (r + 1) * cell_h - 4
			var shade: float = rng.randf_range(0.65, 1.08)
			var win_col: Color = Color(
				clampf(window_color.r * shade, 0.0, 1.0),
				clampf(window_color.g * shade, 0.0, 1.0),
				clampf(window_color.b * shade, 0.0, 1.0),
				1.0
			)
			for py: int in range(y0, mini(y1, h)):
				for px: int in range(x0, mini(x1, w)):
					img.set_pixel(px, py, win_col if lit else base_color.darkened(0.28))
					if lit:
						emissive_img.set_pixel(px, py, win_col * 0.72)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var em_tex: ImageTexture = ImageTexture.create_from_image(emissive_img)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.emission_enabled = true
	mat.emission_texture = em_tex
	mat.emission_energy_multiplier = 0.85
	mat.roughness = lerpf(0.78, 0.22, glossy)
	mat.metallic = lerpf(0.08, 0.55, glossy)
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.08, 0.05, 0.08)
	return mat

static func make_road_material() -> StandardMaterial3D:
	var w: int = 128
	var h: int = 128
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 777
	for y: int in range(h):
		for x: int in range(w):
			var n: float = rng.randf_range(-0.025, 0.025)
			var c: float = 0.14 + n
			# Subtle lane stripes
			if (x >= 62 and x <= 65) and ((y / 16) % 2 == 0):
				img.set_pixel(x, y, Color(0.84, 0.74, 0.28, 1.0))
			else:
				img.set_pixel(x, y, Color(c, c + 0.01, c + 0.025, 1.0))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.86
	mat.uv1_scale = Vector3(12.0, 12.0, 1.0)
	return mat

static func make_grass_material() -> StandardMaterial3D:
	var s: int = 64
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	for y: int in range(s):
		for x: int in range(s):
			var n: float = rng.randf_range(-0.05, 0.06)
			img.set_pixel(x, y, Color(0.11 + n * 0.4, 0.34 + n, 0.14 + n * 0.4, 1.0))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.94
	mat.uv1_scale = Vector3(10.0, 10.0, 1.0)
	return mat

static func make_simple_mat(col: Color, metallic: float = 0.1, roughness: float = 0.75, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metallic
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emission_energy
	return mat
