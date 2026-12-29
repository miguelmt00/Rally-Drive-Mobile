class_name Track
extends Node3D
## Etapas de rally com estrada contínua, relevo procedural e ambientes selecionáveis.

const STEP := 4.0
const WIDTH := 9.0

const SURFACE_COLORS := {
	"asfalto": Color(0.16, 0.17, 0.19),
	"terra": Color(0.43, 0.27, 0.15),
	"cascalho": Color(0.48, 0.45, 0.39),
	"lama": Color(0.22, 0.14, 0.085),
	"neve": Color(0.86, 0.9, 0.96),
	"gelo": Color(0.57, 0.75, 0.83),
	"areia": Color(0.73, 0.58, 0.34),
	"grama": Color(0.2, 0.34, 0.16)
}

const MAP_CATALOG := [
	{
		"id": "serra_verde", "name": "Serra Verde",
		"subtitle": "Floresta • terra e cascalho",
		"description": "Estradas sinuosas, pinheiros, pontes, pedras e subidas de montanha.",
		"ground": Color(0.19, 0.31, 0.16), "sky": Color(0.48, 0.67, 0.82),
		"fog": Color(0.55, 0.68, 0.73), "ambient": Color(0.48, 0.55, 0.49),
		"sun": Color(1.0, 0.91, 0.77), "fog_density": 0.0028,
		"vegetation": "pine", "barriers": false
	},
	{
		"id": "deserto_canyon", "name": "Deserto do Canyon",
		"subtitle": "Areia • rocha e poeira",
		"description": "Cânions, dunas, longas retas, curvas rápidas e saltos naturais.",
		"ground": Color(0.65, 0.48, 0.27), "sky": Color(0.73, 0.68, 0.59),
		"fog": Color(0.76, 0.62, 0.43), "ambient": Color(0.65, 0.54, 0.41),
		"sun": Color(1.0, 0.81, 0.61), "fog_density": 0.0018,
		"vegetation": "desert", "barriers": false
	},
	{
		"id": "alpes_nevados", "name": "Alpes Nevados",
		"subtitle": "Neve • gelo e altitude",
		"description": "Pinheiros cobertos de neve, encostas, gelo e curvas perigosas.",
		"ground": Color(0.65, 0.73, 0.79), "sky": Color(0.58, 0.69, 0.79),
		"fog": Color(0.75, 0.81, 0.87), "ambient": Color(0.63, 0.7, 0.78),
		"sun": Color(0.83, 0.89, 1.0), "fog_density": 0.0045,
		"vegetation": "pine_snow", "barriers": true
	},
	{
		"id": "interior_rural", "name": "Interior Rural",
		"subtitle": "Terra vermelha • fazendas e campos",
		"description": "Pastagens, plantações, cercas, vilarejos e trechos de lama.",
		"ground": Color(0.35, 0.38, 0.19), "sky": Color(0.52, 0.72, 0.88),
		"fog": Color(0.63, 0.72, 0.73), "ambient": Color(0.56, 0.61, 0.43),
		"sun": Color(1.0, 0.94, 0.79), "fog_density": 0.0018,
		"vegetation": "broadleaf", "barriers": true
	},
	{
		"id": "costa_montanhosa", "name": "Costa Montanhosa",
		"subtitle": "Asfalto • cascalho e oceano",
		"description": "Estradas costeiras, penhascos, túneis, guardrails e mirantes.",
		"ground": Color(0.25, 0.35, 0.28), "sky": Color(0.39, 0.66, 0.82),
		"fog": Color(0.48, 0.68, 0.75), "ambient": Color(0.45, 0.59, 0.61),
		"sun": Color(1.0, 0.91, 0.78), "fog_density": 0.0025,
		"vegetation": "coastal", "barriers": true
	},
	{
		"id": "rally_noturno", "name": "Rally Noturno",
		"subtitle": "Floresta • chuva e neblina",
		"description": "Etapa noturna com floresta escura, piso molhado e iluminação de faróis.",
		"ground": Color(0.10, 0.16, 0.12), "sky": Color(0.035, 0.055, 0.09),
		"fog": Color(0.12, 0.16, 0.2), "ambient": Color(0.12, 0.17, 0.22),
		"sun": Color(0.24, 0.31, 0.47), "fog_density": 0.006,
		"vegetation": "pine_dark", "barriers": false
	}
]

# Cada etapa tem: comprimento, curva total em graus, desnível, piso, nota e largura.
const MAP_STAGES := {
	"serra_verde": [
		[90, 0, 0, "terra", "Reta entre os pinheiros", 9.5],
		[58, 62, 3, "terra", "Direita 4, subida", 9.0],
		[48, -92, -1, "cascalho", "Esquerda 3, cascalho solto", 8.0],
		[76, 0, 5, "cascalho", "Subida longa", 9.0],
		[34, -112, -2, "terra", "Grampo à esquerda", 7.5],
		[62, 48, 1, "terra", "Direita 5 entre árvores", 8.5],
		[24, 0, -4, "cascalho", "Salto, mantenha o carro reto", 8.0],
		[56, 76, -1, "cascalho", "Direita 3", 8.0],
		[44, -54, -1, "lama", "Esquerda 4, piso úmido", 8.5],
		[90, 0, -2, "terra", "Reta da floresta", 9.5],
		[38, 108, 0, "terra", "Grampo à direita", 7.5],
		[72, -45, 2, "cascalho", "Esquerda 4, descida", 8.5],
		[84, 0, 0, "terra", "Reta final", 9.5]
	],
	"deserto_canyon": [
		[120, 0, 0, "areia", "Reta pelas dunas", 11.0],
		[70, 42, 2, "areia", "Direita 5, areia funda", 10.0],
		[84, -58, -1, "cascalho", "Esquerda 4 no canyon", 9.0],
		[48, 0, 5, "areia", "Subida da duna", 10.0],
		[28, 0, -5, "areia", "Salto na crista", 9.0],
		[96, 74, 0, "cascalho", "Direita 3 entre rochas", 8.5],
		[44, -118, -2, "areia", "Grampo à esquerda", 8.0],
		[110, 0, 0, "areia", "Reta de alta velocidade", 11.0],
		[68, 52, 1, "cascalho", "Direita 4", 9.0],
		[36, -82, -3, "areia", "Esquerda 3, descida", 8.0],
		[76, 0, 2, "areia", "Subida de areia", 9.5],
		[42, 96, -2, "cascalho", "Direita 2, freie", 8.0],
		[100, 0, 0, "areia", "Reta final do canyon", 10.5]
	],
	"alpes_nevados": [
		[76, 0, 2, "neve", "Reta na neve compactada", 8.5],
		[56, -72, 3, "neve", "Esquerda 3, subida", 8.0],
		[42, 95, -1, "gelo", "Direita 2, gelo", 7.0],
		[82, 0, 5, "neve", "Subida da montanha", 8.5],
		[32, -120, -4, "cascalho", "Grampo à esquerda", 7.5],
		[58, 68, -2, "neve", "Direita 4, descida", 8.0],
		[24, 0, -5, "neve", "Salto na neve", 8.0],
		[70, -52, -2, "gelo", "Esquerda 4, piso escorregadio", 7.5],
		[44, 105, 1, "neve", "Direita 2, abra a curva", 7.0],
		[96, 0, -1, "neve", "Reta no vale", 9.0],
		[54, -76, 2, "cascalho", "Esquerda 3", 8.0],
		[36, 90, 0, "gelo", "Direita 2, cuidado", 7.0],
		[90, 0, 0, "neve", "Reta final", 8.5]
	],
	"interior_rural": [
		[100, 0, 0, "terra", "Reta da fazenda", 10.0],
		[64, 58, 1, "terra", "Direita 4, cerca à direita", 9.0],
		[50, -86, -1, "cascalho", "Esquerda 3", 8.5],
		[88, 0, 0, "terra", "Reta entre plantações", 10.0],
		[38, 110, 1, "lama", "Grampo à direita, lama", 7.5],
		[54, -58, 0, "terra", "Esquerda 4", 9.0],
		[26, 0, -3, "terra", "Salto na estrada rural", 8.5],
		[72, 76, 2, "cascalho", "Direita 3, ponte adiante", 8.0],
		[42, -100, -2, "lama", "Grampo à esquerda", 7.5],
		[100, 0, 0, "terra", "Reta do vilarejo", 10.0],
		[62, 50, 0, "asfalto", "Direita 4, asfalto", 9.0],
		[48, -72, 1, "terra", "Esquerda 3", 8.0],
		[92, 0, 0, "terra", "Reta final", 10.0]
	],
	"costa_montanhosa": [
		[82, 0, 0, "asfalto", "Reta à beira-mar", 9.0],
		[48, 78, 2, "asfalto", "Direita 3, guardrail externo", 8.0],
		[62, -62, 0, "cascalho", "Esquerda 4, cascalho", 8.0],
		[92, 0, 4, "asfalto", "Subida costeira", 8.5],
		[34, 118, -2, "asfalto", "Grampo à direita", 7.5],
		[70, -82, -2, "cascalho", "Esquerda 3, encosta", 8.0],
		[24, 0, -4, "asfalto", "Salto curto", 8.0],
		[76, 58, 1, "asfalto", "Direita 4, mirante", 9.0],
		[42, -104, -1, "asfalto", "Grampo à esquerda", 7.5],
		[104, 0, 0, "asfalto", "Túnel e reta", 9.0],
		[54, 66, 2, "cascalho", "Direita 3, cascalho", 8.0],
		[46, -76, -3, "asfalto", "Esquerda 3, descida", 8.0],
		[90, 0, 0, "asfalto", "Reta final", 9.0]
	],
	"rally_noturno": [
		[88, 0, 0, "terra", "Reta na floresta escura", 9.0],
		[54, -72, 1, "cascalho", "Esquerda 3", 8.0],
		[42, 94, -1, "terra", "Direita 2, neblina", 7.5],
		[86, 0, 0, "lama", "Piso molhado", 8.5],
		[34, 114, 0, "terra", "Grampo à direita", 7.5],
		[66, -58, 2, "cascalho", "Esquerda 4, subida", 8.0],
		[24, 0, -4, "cascalho", "Salto, faróis ligados", 8.0],
		[74, 76, -1, "terra", "Direita 3", 8.0],
		[46, -102, 0, "lama", "Grampo à esquerda", 7.5],
		[98, 0, 0, "terra", "Reta entre pinheiros", 9.0],
		[56, 64, 1, "cascalho", "Direita 4", 8.0],
		[38, -82, -2, "terra", "Esquerda 3, descida", 8.0],
		[92, 0, 0, "terra", "Reta final", 9.0]
	]
}

var map_id := "serra_verde"
var seed_value := 0
var points: Array[Vector3] = []
var surfaces: Array[String] = []
var widths: Array[float] = []
var notes: Array = []
var _rng := RandomNumberGenerator.new()
var _materials: Dictionary = {}

func get_map_info() -> Dictionary:
	for info in MAP_CATALOG:
		if info["id"] == map_id:
			return info
	return MAP_CATALOG[0]

func path_transform(index: int, lateral := -2.15) -> Transform3D:
	if points.size() < 2:
		return Transform3D(Basis.IDENTITY, Vector3(0, 0.89, 0))
	var point_index := clampi(index, 0, points.size() - 2)
	var forward := (points[point_index + 1] - points[point_index]).normalized()
	var right := forward.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.1:
		right = Vector3.RIGHT
	var position := points[point_index] + right * lateral
	position.y += 0.89
	return Transform3D(Basis.looking_at(forward, Vector3.UP), position)

func grid_transform(slot: int) -> Transform3D:
	if points.size() < 2:
		return Transform3D(Basis.IDENTITY, Vector3(0, 0.89, 0))
	var lane := -2.15 if slot % 2 == 0 else 2.15
	var row := int(slot / 2)
	var transform := path_transform(0, lane)
	transform.origin += transform.basis.z * (float(row) * 5.5)
	return transform

func _ready() -> void:
	if not MAP_STAGES.has(map_id):
		map_id = "serra_verde"
	_rng.seed = int(seed_value) if seed_value > 0 else 481516
	var plan: Array = MAP_STAGES[map_id].duplicate(true)
	if seed_value > 0:
		plan = _vary_plan(plan)
	_build_path(plan)
	_build_road()
	_build_terrain()
	_build_vegetation()
	_build_barriers()
	_build_ridges()

func _vary_plan(source: Array) -> Array:
	var result: Array = source.duplicate(true)
	for i in range(1, result.size() - 1):
		var segment: Array = result[i]
		segment[0] = float(segment[0]) * _rng.randf_range(0.94, 1.08)
		segment[1] = float(segment[1]) * _rng.randf_range(0.92, 1.08)
		segment[2] = float(segment[2]) * _rng.randf_range(0.85, 1.15)
		segment[5] = clampf(float(segment[5]) + _rng.randf_range(-0.6, 0.6), 7.0, 11.5)
	return result

func _build_path(plan: Array) -> void:
	var position := Vector3.ZERO
	var heading := 0.0
	points.append(position)
	surfaces.append(str(plan[0][3]))
	widths.append(float(plan[0][5]))
	for segment in plan:
		var length := float(segment[0])
		var turn := deg_to_rad(float(segment[1]))
		var elevation := float(segment[2])
		var surface := str(segment[3])
		var note := str(segment[4])
		var width := float(segment[5])
		var samples := maxi(1, int(ceil(length / STEP)))
		if not note.is_empty():
			notes.append([points.size() - 1, note])
		for j in range(samples):
			heading += turn / float(samples)
			var direction := Vector3(sin(heading), 0.0, -cos(heading))
			var next := position + direction * (length / float(samples))
			next.y += elevation / float(samples)
			points.append(next)
			surfaces.append(surface)
			widths.append(width)
			position = next
	notes.append([points.size() - 1, "Linha de chegada"])

func _right_at(index: int, path: Array) -> Vector3:
	var before: Vector3 = path[maxi(index - 1, 0)]
	var after: Vector3 = path[mini(index + 1, path.size() - 1)]
	var tangent := (after - before).normalized()
	var right := tangent.cross(Vector3.UP).normalized()
	return right if right.length_squared() > 0.1 else Vector3.RIGHT

func _material(key: String, color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		material.metallic = metallic
		_materials[key] = material
	return _materials[key]

func _surface_texture(base: Color, seed: int) -> Texture2D:
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.055
	noise.fractal_octaves = 3
	for y in range(128):
		for x in range(128):
			var coarse := noise.get_noise_2d(float(x), float(y)) * 0.16
			var grain := _rng.randf_range(-0.055, 0.055)
			var value := clampf(1.0 + coarse + grain, 0.72, 1.24)
			var pixel := Color(
				clampf(base.r * value, 0.0, 1.0),
				clampf(base.g * value, 0.0, 1.0),
				clampf(base.b * value, 0.0, 1.0),
				1.0
			)
			if x >= 27 and x <= 31 or x >= 96 and x <= 100:
				pixel = pixel.darkened(0.08)
			image.set_pixel(x, y, pixel)
	return ImageTexture.create_from_image(image)

func _add_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, distance_along: float, repeat := 6.0) -> void:
	tool.set_uv(Vector2(0.0, distance_along / repeat))
	tool.add_vertex(a)
	tool.set_uv(Vector2(1.0, distance_along / repeat))
	tool.add_vertex(b)
	tool.set_uv(Vector2(0.0, (distance_along + STEP) / repeat))
	tool.add_vertex(c)
	tool.set_uv(Vector2(1.0, distance_along / repeat))
	tool.add_vertex(b)
	tool.set_uv(Vector2(1.0, (distance_along + STEP) / repeat))
	tool.add_vertex(d)
	tool.set_uv(Vector2(0.0, (distance_along + STEP) / repeat))
	tool.add_vertex(c)

func _add_mesh(tool: SurfaceTool, material: Material, node_name: String) -> void:
	tool.index()
	tool.generate_normals()
	var mesh := tool.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)

func _build_road() -> void:
	if points.size() < 2:
		return
	var forward := (points[1] - points[0]).normalized()
	var apron_start := points[0] - forward * 32.0
	var path: Array[Vector3] = [apron_start]
	path.append_array(points)
	var road_tools: Dictionary = {}
	var shoulder_tool := SurfaceTool.new()
	shoulder_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var distance_along := -32.0
	for i in range(path.size() - 1):
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var direction := (b - a).normalized()
		var right_a := _right_at(i, path)
		var right_b := _right_at(i + 1, path)
		var source_index := maxi(i - 1, 0)
		var road_width := widths[source_index]
		if i == 0:
			road_width = widths[0]
		var ha := road_width * 0.5
		var left_a := a - right_a * ha + Vector3.UP * 0.035
		var right_edge_a := a + right_a * ha + Vector3.UP * 0.035
		var left_b := b - right_b * ha + Vector3.UP * 0.035
		var right_edge_b := b + right_b * ha + Vector3.UP * 0.035
		var surface := surfaces[source_index]
		if i == 0:
			surface = surfaces[0]
		if not road_tools.has(surface):
			var new_tool := SurfaceTool.new()
			new_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			road_tools[surface] = new_tool
		var tool: SurfaceTool = road_tools[surface]
		_add_quad(tool, left_a, right_edge_a, left_b, right_edge_b, distance_along)
		var outer := ha + 1.35
		_add_quad(shoulder_tool,
			a - right_a * outer, left_a,
			b - right_b * outer, left_b, distance_along, 4.0)
		_add_quad(shoulder_tool,
			right_edge_a, a + right_a * outer,
			right_edge_b, b + right_b * outer, distance_along, 4.0)
		_add_road_collision(a, b, road_width, surface)
		distance_along += a.distance_to(b)
	for surface in road_tools:
		var material := _material("road_" + str(surface), SURFACE_COLORS[surface], 0.98)
		material.albedo_texture = _surface_texture(SURFACE_COLORS[surface], int(str(surface).hash()))
		material.uv1_scale = Vector3(1.0, 1.0, 1.0)
		_add_mesh(road_tools[surface], material, "Road_" + str(surface))
	var shoulder_color: Color = get_map_info()["ground"]
	var shoulder_material := _material("shoulder_" + map_id, shoulder_color, 1.0)
	shoulder_material.albedo_texture = _surface_texture(shoulder_color, int(map_id.hash()))
	_add_mesh(shoulder_tool, shoulder_material, "RoadShoulders")

func _add_road_collision(a: Vector3, b: Vector3, road_width: float, surface: String) -> void:
	var length := a.distance_to(b)
	if length < 0.05:
		return
	var body := StaticBody3D.new()
	body.name = "RoadCollision_" + surface
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(road_width, 0.5, length + 0.18)
	collision.shape = shape
	body.add_child(collision)
	var basis := Basis.looking_at(b - a, Vector3.UP)
	var center := (a + b) * 0.5 - Vector3.UP * 0.25
	body.transform = Transform3D(basis, center)
	body.set_meta("surface", surface)
	add_child(body)

func _build_terrain() -> void:
	if points.size() < 2:
		return
	var min_x := points[0].x
	var max_x := points[0].x
	var min_z := points[0].z
	var max_z := points[0].z
	for point in points:
		min_x = minf(min_x, point.x)
		max_x = maxf(max_x, point.x)
		min_z = minf(min_z, point.z)
		max_z = maxf(max_z, point.z)
	var margin := 95.0
	min_x -= margin
	max_x += margin
	min_z -= margin
	max_z += margin
	var columns := 42
	var rows := 42
	var noise := FastNoiseLite.new()
	noise.seed = int(seed_value) if seed_value > 0 else 193
	noise.frequency = 0.009
	noise.fractal_octaves = 3
	var heights: Array[PackedFloat32Array] = []
	for z_index in range(rows + 1):
		var row := PackedFloat32Array()
		for x_index in range(columns + 1):
			var x := lerpf(min_x, max_x, float(x_index) / float(columns))
			var z := lerpf(min_z, max_z, float(z_index) / float(rows))
			var nearest := 0
			var nearest_distance := INF
			for p_index in range(0, points.size(), 4):
				var dx := points[p_index].x - x
				var dz := points[p_index].z - z
				var distance_sq := dx * dx + dz * dz
				if distance_sq < nearest_distance:
					nearest_distance = distance_sq
					nearest = p_index
			var lateral := sqrt(nearest_distance)
			var road_half := widths[nearest] * 0.5
			var falloff := minf(maxf(lateral - road_half - 2.0, 0.0) * 0.13, 12.0)
			var fade := clampf((lateral - road_half) / 38.0, 0.0, 1.0)
			var terrain_y := points[nearest].y - 0.24 - falloff + noise.get_noise_2d(x, z) * 2.4 * fade
			row.append(terrain_y)
		heights.append(row)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z_index in range(rows):
		for x_index in range(columns):
			var x0 := lerpf(min_x, max_x, float(x_index) / float(columns))
			var x1 := lerpf(min_x, max_x, float(x_index + 1) / float(columns))
			var z0 := lerpf(min_z, max_z, float(z_index) / float(rows))
			var z1 := lerpf(min_z, max_z, float(z_index + 1) / float(rows))
			var p00 := Vector3(x0, heights[z_index][x_index], z0)
			var p10 := Vector3(x1, heights[z_index][x_index + 1], z0)
			var p01 := Vector3(x0, heights[z_index + 1][x_index], z1)
			var p11 := Vector3(x1, heights[z_index + 1][x_index + 1], z1)
			tool.set_uv(Vector2(float(x_index) / columns, float(z_index) / rows))
			tool.add_vertex(p00)
			tool.set_uv(Vector2(float(x_index) / columns, float(z_index + 1) / rows))
			tool.add_vertex(p01)
			tool.set_uv(Vector2(float(x_index + 1) / columns, float(z_index) / rows))
			tool.add_vertex(p10)
			tool.set_uv(Vector2(float(x_index + 1) / columns, float(z_index) / rows))
			tool.add_vertex(p10)
			tool.set_uv(Vector2(float(x_index) / columns, float(z_index + 1) / rows))
			tool.add_vertex(p01)
			tool.set_uv(Vector2(float(x_index + 1) / columns, float(z_index + 1) / rows))
			tool.add_vertex(p11)
	tool.index()
	tool.generate_normals()
	var terrain_mesh := tool.commit()
	var terrain_instance := MeshInstance3D.new()
	terrain_instance.name = "ProceduralTerrain"
	terrain_instance.mesh = terrain_mesh
	var terrain_material := _material("terrain_" + map_id, get_map_info()["ground"], 1.0)
	terrain_material.albedo_texture = _surface_texture(get_map_info()["ground"], int((map_id + "_terrain").hash()))
	terrain_instance.material_override = terrain_material
	add_child(terrain_instance)
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "TerrainCollision"
	var terrain_collision := CollisionShape3D.new()
	terrain_collision.shape = terrain_mesh.create_trimesh_shape()
	terrain_body.add_child(terrain_collision)
	terrain_body.set_meta("surface", "grama")
	add_child(terrain_body)

func _append_multimesh(mesh: Mesh, material: Material, transforms: Array[Transform3D], node_name: String) -> void:
	if transforms.is_empty():
		return
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	instance.visibility_range_end = 420.0
	add_child(instance)

func _build_vegetation() -> void:
	var style: String = get_map_info()["vegetation"]
	var trunks: Array[Transform3D] = []
	var lower: Array[Transform3D] = []
	var middle: Array[Transform3D] = []
	var upper: Array[Transform3D] = []
	var broad_canopies: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	for i in range(3, points.size() - 3, 4):
		var right := _right_at(i, points)
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			var offset: float = widths[i] * 0.5 + _rng.randf_range(7.0, 20.0)
			var position: Vector3 = points[i] + right * side * offset
			position.y -= minf(maxf(offset - widths[i] * 0.5 - 2.0, 0.0) * 0.13, 10.0)
			var yaw := _rng.randf_range(0.0, TAU)
			if style == "desert":
				var scale := _rng.randf_range(0.7, 2.0)
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale * 1.3, scale * 0.55, scale))
				rocks.append(Transform3D(basis, position + Vector3.UP * (scale * 0.35)))
				if _rng.randf() < 0.35:
					broad_canopies.append(Transform3D(basis, position + Vector3.UP * (scale * 0.65)))
			else:
				var scale := _rng.randf_range(0.78, 1.35)
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale)
				trunks.append(Transform3D(basis, position + Vector3.UP * (1.35 * scale)))
				if style in ["broadleaf", "coastal"]:
					var crown_basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale * 1.45, scale * 1.15, scale * 1.45))
					broad_canopies.append(Transform3D(crown_basis, position + Vector3.UP * (3.0 * scale)))
				else:
					lower.append(Transform3D(basis, position + Vector3.UP * (1.9 * scale)))
					middle.append(Transform3D(basis, position + Vector3.UP * (2.85 * scale)))
					upper.append(Transform3D(basis, position + Vector3.UP * (3.65 * scale)))
			if _rng.randf() < 0.18:
				var rock_scale := _rng.randf_range(0.5, 1.4)
				var rock_basis := Basis(Vector3.UP, yaw).scaled(Vector3(rock_scale * 1.4, rock_scale * 0.7, rock_scale))
				rocks.append(Transform3D(rock_basis, position + Vector3.UP * rock_scale * 0.35))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.13
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 2.7
	trunk_mesh.radial_segments = 7
	_append_multimesh(trunk_mesh, _material("tree_trunk", Color(0.22, 0.13, 0.075)), trunks, "TreeTrunks")
	var lower_mesh := CylinderMesh.new()
	lower_mesh.bottom_radius = 1.55
	lower_mesh.top_radius = 0.06
	lower_mesh.height = 2.8
	lower_mesh.radial_segments = 8
	var middle_mesh := CylinderMesh.new()
	middle_mesh.bottom_radius = 1.25
	middle_mesh.top_radius = 0.04
	middle_mesh.height = 2.5
	middle_mesh.radial_segments = 8
	var upper_mesh := CylinderMesh.new()
	upper_mesh.bottom_radius = 0.92
	upper_mesh.top_radius = 0.02
	upper_mesh.height = 2.2
	upper_mesh.radial_segments = 8
	var pine_color := Color(0.055, 0.2, 0.105) if style != "pine_snow" else Color(0.19, 0.32, 0.37)
	if style == "pine_dark":
		pine_color = Color(0.025, 0.09, 0.065)
	_append_multimesh(lower_mesh, _material("pine_lower_" + style, pine_color), lower, "PineLowerCanopy")
	_append_multimesh(middle_mesh, _material("pine_middle_" + style, pine_color.lightened(0.08)), middle, "PineMiddleCanopy")
	_append_multimesh(upper_mesh, _material("pine_upper_" + style, pine_color.lightened(0.15)), upper, "PineUpperCanopy")
	var broad_mesh := SphereMesh.new()
	broad_mesh.radius = 1.0
	broad_mesh.height = 2.0
	broad_mesh.radial_segments = 9
	broad_mesh.rings = 6
	var broad_color := Color(0.17, 0.32, 0.13) if style != "coastal" else Color(0.16, 0.34, 0.25)
	if style == "desert":
		broad_color = Color(0.36, 0.43, 0.2)
	_append_multimesh(broad_mesh, _material("broad_canopy_" + style, broad_color), broad_canopies, "BroadleafCanopies")
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.8
	rock_mesh.height = 1.1
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 4
	_append_multimesh(rock_mesh, _material("rocks_" + map_id, Color(0.38, 0.37, 0.34)), rocks, "TracksideRocks")

func _build_barriers() -> void:
	if not bool(get_map_info()["barriers"]):
		return
	var posts: Array[Transform3D] = []
	var rails: Array[Transform3D] = []
	for i in range(4, points.size() - 5, 6):
		var direction := (points[i + 5] - points[i]).normalized()
		var basis := Basis.looking_at(direction, Vector3.UP)
		var right := _right_at(i, points)
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			var offset: float = widths[i] * 0.5 + 1.15
			var p0: Vector3 = points[i] + right * side * offset
			var p1: Vector3 = points[i + 5] + _right_at(i + 5, points) * side * offset
			var post_basis := Basis.IDENTITY
			posts.append(Transform3D(post_basis, p0 + Vector3.UP * 0.65))
			rails.append(Transform3D(basis, (p0 + p1) * 0.5 + Vector3.UP * 1.0))
	var timber := map_id == "interior_rural"
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.14, 1.3, 0.14) if timber else Vector3(0.12, 1.0, 0.12)
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.12, 0.18, 24.0) if timber else Vector3(0.12, 0.22, 24.0)
	var color := Color(0.3, 0.19, 0.1) if timber else Color(0.52, 0.55, 0.58)
	_append_multimesh(post_mesh, _material("barrier_posts_" + map_id, color, 0.8), posts, "BarrierPosts")
	_append_multimesh(rail_mesh, _material("barrier_rails_" + map_id, color, 0.55, 0.35), rails, "GuardRails")

func _mountain_mesh(radius: float, height: float, seed_value_local: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value_local
	var rings: Array = []
	for ring_index in range(3):
		var ring: Array[Vector3] = []
		var radius_factor: float = [1.0, 0.72, 0.34][ring_index]
		var height_factor: float = [0.0, 0.44, 0.82][ring_index]
		for j in range(12):
			var angle := TAU * float(j) / 12.0
			var variation := rng.randf_range(0.84, 1.16)
			var r: float = radius * radius_factor * variation
			var y: float = height * height_factor + (rng.randf_range(-0.04, 0.06) * height if ring_index > 0 else 0.0)
			ring.append(Vector3(cos(angle) * r, y, sin(angle) * r))
		rings.append(ring)
	var top: Array[Vector3] = []
	for j in range(12):
		var angle := TAU * float(j) / 12.0
		var r: float = radius * rng.randf_range(0.04, 0.12)
		top.append(Vector3(cos(angle) * r, height * rng.randf_range(0.9, 1.08), sin(angle) * r))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring_index in range(2):
		for j in range(12):
			var k := (j + 1) % 12
			var a: Vector3 = rings[ring_index][j]
			var b: Vector3 = rings[ring_index][k]
			var c: Vector3 = rings[ring_index + 1][j]
			var d: Vector3 = rings[ring_index + 1][k]
			tool.add_vertex(a)
			tool.add_vertex(b)
			tool.add_vertex(c)
			tool.add_vertex(b)
			tool.add_vertex(d)
			tool.add_vertex(c)
	for j in range(12):
		var k := (j + 1) % 12
		tool.add_vertex(rings[2][j])
		tool.add_vertex(rings[2][k])
		tool.add_vertex(top[j])
		tool.add_vertex(rings[2][k])
		tool.add_vertex(top[k])
		tool.add_vertex(top[j])
	tool.index()
	tool.generate_normals()
	return tool.commit()

func _build_ridges() -> void:
	var center := Vector3.ZERO
	for point in points:
		center += point
	center /= float(points.size())
	var count := 16
	for i in range(count):
		var angle := TAU * float(i) / float(count) + _rng.randf_range(-0.12, 0.12)
		var distance := _rng.randf_range(145.0, 235.0)
		var radius := _rng.randf_range(30.0, 70.0)
		var height := _rng.randf_range(32.0, 88.0)
		if map_id == "deserto_canyon":
			height *= 1.25
			radius *= 1.15
		var mesh := _mountain_mesh(radius, height, _rng.randi())
		var mountain := MeshInstance3D.new()
		mountain.name = "DistantRidge_%02d" % i
		mountain.mesh = mesh
		var color: Color = Color(0.23, 0.28, 0.27)
		if map_id == "deserto_canyon":
			color = Color(0.53, 0.34, 0.2)
		elif map_id == "alpes_nevados":
			color = Color(0.48, 0.57, 0.64)
		elif map_id == "rally_noturno":
			color = Color(0.045, 0.07, 0.09)
		mountain.material_override = _material("mountains_" + map_id, color, 1.0)
		mountain.position = center + Vector3(cos(angle) * distance, -1.0, sin(angle) * distance)
		mountain.visibility_range_end = 900.0
		add_child(mountain)
