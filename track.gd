class_name Track
extends Node3D
## Gera a etapa e as notas do copiloto a partir da mesma lista de trechos.

const STEP := 4.0
const WIDTH := 9.0
# [comprimento, curva em graus (+ direita), desnível, piso, nota]
const STAGE := [
	[80,0,0,"terra","Reta longa"], [50,45,1,"terra","Direita 4"], [40,0,0,"terra",""],
	[45,-80,2,"cascalho","Cascalho, esquerda 2, reduza"], [70,0,4,"cascalho","Subida"],
	[20,0,-3,"cascalho","Salto"], [60,30,-1,"cascalho","Direita 5"],
	[40,-60,0,"lama","Lama, esquerda 3"], [40,60,0,"lama","direita 3"],
	[90,0,0,"asfalto","Asfalto, pé embaixo"], [35,110,0,"asfalto","Grampo à direita, freie"],
	[60,0,1,"neve","Neve"], [50,-45,0,"neve","Esquerda 4"], [30,0,0,"gelo","Gelo, cuidado"],
	[60,-30,-2,"areia","Areia, esquerda 5"], [100,0,-2,"terra","Reta final"]]
const COLORS := {"asfalto": Color(0.17,0.17,0.19), "terra": Color(0.45,0.3,0.17),
	"cascalho": Color(0.5,0.47,0.42), "lama": Color(0.23,0.15,0.09), "neve": Color(0.9,0.92,0.96),
	"gelo": Color(0.6,0.8,0.9), "areia": Color(0.8,0.68,0.42), "grama": Color(0.2,0.38,0.14)}

var points: Array[Vector3] = []
var surfaces: Array[String] = [] # piso de cada ponto
var notes: Array = [] # [índice do ponto, texto]
var _mats := {}
var seed_value := 0 # 0 = etapa desenhada à mão
var ground: Color = COLORS["grama"]

const BIOMES := [
	[["terra", "lama", "cascalho"], Color(0.2, 0.38, 0.14)], # floresta
	[["areia", "terra", "asfalto"], Color(0.72, 0.58, 0.34)], # deserto
	[["neve", "gelo", "cascalho"], Color(0.82, 0.85, 0.9)]] # neve

## Direção limitada a ±80°: a estrada sempre avança e não se cruza.
func _generate() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var biome: Array = BIOMES[seed_value % BIOMES.size()]
	ground = biome[1]
	var out: Array = [[60, 0, 0, biome[0][0], "Reta"]]
	var heading := 0.0
	var surf: String = biome[0][0]
	for i in 20:
		var prefix := ""
		if i % 4 == 3:
			var other: String = biome[0][rng.randi() % 3]
			if other != surf:
				surf = other
				prefix = surf.capitalize() + ", "
		if rng.randf() < 0.12:
			out.append([24, 0, 4, surf, prefix + "Subida"])
			out.append([20, 0, -4, surf, "Salto"])
		elif i % 2 == 0:
			out.append([rng.randi_range(30, 90), 0, rng.randi_range(-4, 4), surf, prefix + "Reta"])
		else:
			var target := rng.randf_range(-80.0, 80.0)
			var turn := target - heading
			heading = target
			var a := absf(turn)
			var level := "grampo" if a > 100 else ("2" if a > 70 else ("3" if a > 45 else ("4" if a > 25 else "5")))
			out.append([maxf(35.0, a * 0.55), turn, 0, surf, prefix + ("Direita " if turn > 0 else "Esquerda ") + level])
	out.append([80, 0, 0, surf, "Reta final"])
	for i in range(1, out.size() - 1): # largura variável
		var width := rng.randf_range(6.5, 11.0)
		out[i].append(width)
		if width < 7.5:
			out[i][4] += ", estreito"
	return out

func _ready() -> void:
	seed(seed_value + 7)
	var stage: Array = _generate() if seed_value > 0 else STAGE
	var pos := Vector3.ZERO
	var heading := 0.0
	points.append(pos)
	surfaces.append(stage[0][3])
	_slab(Vector3(0, 0, 40), pos, WIDTH, 0.0, stage[0][3]) # área do grid
	_slab(Vector3(0, 0, 40), pos, 44.0, -0.08, "grama")
	for s in stage:
		var n := int(ceil(s[0] / STEP))
		if s[4] != "":
			notes.append([points.size() - 1, s[4]])
		for i in n:
			heading += deg_to_rad(s[1]) / n
			var next := pos + Vector3(sin(heading), 0, -cos(heading)) * (float(s[0]) / n)
			next.y += float(s[2]) / n
			var width: float = float(s[5]) if s.size() > 5 else WIDTH
			_slab(pos, next, width, 0.0, s[3])
			_slab(pos, next, 44.0, -0.08, "grama")
			if points.size() % 2 == 0:
				var right := Vector3(cos(heading), 0, sin(heading))
				for side in [-1.0, 1.0]:
					_prop(next + right * side * randf_range(9.0, 19.0))
			if points.size() % 25 == 0:
				var peak := CylinderMesh.new()
				peak.top_radius = 0.0
				peak.bottom_radius = 28.0
				peak.height = randf_range(30.0, 55.0)
				peak.radial_segments = 7
				peak.material = _mat("monte", ground.darkened(0.35))
				var hill := MeshInstance3D.new()
				hill.mesh = peak
				hill.position = next + Vector3(cos(heading), 0, sin(heading)) * (75.0 if points.size() % 50 == 0 else -75.0)
				hill.visibility_range_end = 400.0
				add_child(hill)
			pos = next
			points.append(pos)
			surfaces.append(s[3])

func _mat(key: String, color: Color) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.15 if key == "gelo" else 0.9
		_mats[key] = m
	return _mats[key]

func _body(shape: Shape3D, mesh: Mesh, xform: Transform3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = shape
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.visibility_range_end = 250.0
	body.add_child(c)
	body.add_child(m)
	body.transform = xform
	add_child(body)
	return body

func _slab(a: Vector3, b: Vector3, width: float, offset: float, surface: String) -> void:
	var size := Vector3(width, 0.5, a.distance_to(b) + 0.4)
	var shape := BoxShape3D.new()
	shape.size = size
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(surface, ground if surface == "grama" else COLORS[surface])
	var t := Transform3D(Basis.looking_at(b - a), (a + b) / 2.0)
	t.origin += t.basis.y * (offset - 0.25)
	_body(shape, mesh, t).set_meta("surface", surface)

func _prop(p: Vector3) -> void:
	# evita obstáculos sobre trechos já construídos
	for q in points:
		if p.distance_to(q) < 8.0:
			return
	var rock := randf() < 0.2
	var shape := CylinderShape3D.new()
	shape.radius = 0.8 if rock else 0.35
	shape.height = 1.2 if rock else 4.0
	var mesh: PrimitiveMesh
	if rock:
		var stone := SphereMesh.new()
		stone.radius = 0.9
		stone.height = 1.3
		stone.radial_segments = 7
		stone.rings = 3
		stone.material = _mat("pedra", Color(0.4, 0.4, 0.42))
		mesh = stone
	else:
		var pine := CylinderMesh.new()
		pine.top_radius = 0.0
		pine.bottom_radius = 1.6
		pine.height = 5.0
		pine.radial_segments = 8
		pine.material = _mat("pinheiro", Color(0.08, 0.26, 0.12))
		mesh = pine
	_body(shape, mesh, Transform3D(Basis(), p + Vector3(0, 0.5 if rock else 2.3, 0)))
