class_name CarVisual
extends Node3D
## Só aparência (frente em -Z). A colisão e a física ficam em car.gd.

static var _cache := {}
# Perfis laterais (z, y): [frente até traseira], [cabine]
const BODY := [
	[[-1.93,-0.15],[-1.85,0.1],[-1.5,0.2],[-0.8,0.31],[1.7,0.35],[1.9,0.16]],
	[[-1.92,-0.2],[-1.9,0.13],[-0.85,0.24],[1.2,0.28],[1.92,0.3]],
	[[-1.92,-0.15],[-1.82,0.1],[-0.75,0.28],[1.3,0.35],[1.95,0.31]]]
const CABIN := [
	[[-0.85,0.3],[-0.1,0.76],[1.2,0.74],[1.8,0.34]],
	[[-0.75,0.23],[-0.3,0.74],[0.75,0.74],[1.4,0.28]],
	[[-0.8,0.27],[-0.05,0.74],[0.8,0.74],[1.45,0.34]]]

static func mat(c: Color, metal := 0.2, rough := 0.5, glow := false) -> StandardMaterial3D:
	var key := [c, metal, rough, glow]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = metal
		m.roughness = rough
		m.emission_enabled = glow
		m.emission = c * 0.6
		_cache[key] = m
	return _cache[key]

func part(mesh: Mesh, pos: Vector3, material: Material, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	m.rotation = rot
	(parent if parent else self).add_child(m)
	return m

func box(s: Vector3, p: Vector3, m: Material, r := Vector3.ZERO, parent: Node3D = null) -> void:
	var b := BoxMesh.new()
	b.size = s
	part(b, p, m, r, parent).visibility_range_end = 120.0

func disc(radius: float, h: float, p: Vector3, m: Material, r := Vector3.ZERO, parent: Node3D = null) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = h
	c.radial_segments = 14
	part(c, p, m, r, parent).visibility_range_end = 80.0

func _top(model: int, z: float) -> float:
	var p: Array = BODY[model]
	for i in p.size() - 1:
		if z <= p[i + 1][0]:
			return lerpf(p[i][1], p[i + 1][1], clampf((z - p[i][0]) / (p[i + 1][0] - p[i][0]), 0.0, 1.0))
	return p[-1][1]

## Carroceria contínua: seções arredondadas, para-lamas e caixas de roda integrados.
func loft(model: int, paint: Material) -> void:
	var rings: Array = []
	var z0: float = BODY[model][0][0]
	var z1: float = BODY[model][-1][0]
	for i in 65:
		var z := lerpf(z0, z1, i / 64.0)
		var d := absf(absf(z) - 1.3)
		var low := -0.4
		if d < 0.47:
			low = maxf(low, -0.41 + sqrt(0.47 * 0.47 - d * d))
		var high := maxf(_top(model, z), low + 0.16)
		var w := 0.82 - 0.14 * clampf((absf(z) - 1.6) / 0.35, 0.0, 1.0)
		w += [0.17, 0.18, 0.16][model] * maxf(1.0 - pow(d / 0.6, 2.0), 0.0)
		var half := [Vector2(w * 0.9, low), Vector2(w, low + 0.05), Vector2(w, high - 0.07),
			Vector2(w * 0.95, high - 0.015), Vector2(w * 0.65, high + 0.01)]
		var ring: Array[Vector3] = [Vector3(0, low, z)]
		for p in half:
			ring.append(Vector3(p.x, p.y, z))
		ring.append(Vector3(0, high + 0.03, z))
		for k in range(half.size() - 1, -1, -1):
			ring.append(Vector3(-half[k].x, half[k].y, z))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = rings[0].size()
	for i in rings.size() - 1:
		for j in n:
			var k := (j + 1) % n
			for v in [rings[i][j], rings[i + 1][k], rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	part(st.commit(), Vector3.ZERO, paint)
	for end in [0, rings.size() - 1]: # tampas
		var cap := SurfaceTool.new()
		cap.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mid := Vector3(0, (rings[end][0].y + rings[end][6].y) / 2.0, rings[end][0].z)
		for j in n:
			var a: Vector3 = rings[end][j]
			var b: Vector3 = rings[end][(j + 1) % n]
			for v in ([mid, a, b] if end == 0 else [mid, b, a]):
				cap.add_vertex(v)
		cap.generate_normals()
		part(cap.commit(), Vector3.ZERO, paint)

func interior(dash_z: float) -> void:
	var cloth := mat(Color(0.07, 0.07, 0.08), 0.0, 0.9)
	var steel := mat(Color(0.6, 0.62, 0.65), 0.8, 0.35)
	for x in [-0.34, 0.34]: # bancos concha
		box(Vector3(0.38, 0.4, 0.1), Vector3(x, 0.48, 0.55), cloth, Vector3(-0.18, 0, 0))
		box(Vector3(0.18, 0.13, 0.08), Vector3(x, 0.71, 0.6), cloth)
		box(Vector3(0.05, 0.28, 0.012), Vector3(x, 0.52, 0.485), mat(Color(0.8, 0.05, 0.03)), Vector3(-0.18, 0, 0))
	box(Vector3(1.2, 0.1, 0.25), Vector3(0, 0.37, dash_z), cloth) # painel
	for x in [-0.42, -0.27]:
		disc(0.05, 0.01, Vector3(x, 0.43, dash_z + 0.12), mat(Color(0.3, 0.8, 1.0), 0.0, 0.3, true), Vector3(PI / 2, 0, 0))
	box(Vector3(0.14, 0.1, 0.5), Vector3(0, 0.37, 0.25), mat(Color(0.12, 0.12, 0.14), 0.6, 0.35))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.11
	ring.outer_radius = 0.14
	part(ring, Vector3(-0.34, 0.45, dash_z + 0.22), cloth, Vector3(PI / 2 - 0.3, 0, 0))
	for x in [-0.52, 0.52]: # gaiola
		disc(0.022, 0.42, Vector3(x, 0.52, 0.72), steel)
		disc(0.022, 0.8, Vector3(x * 0.98, 0.72, 0.32), steel, Vector3(PI / 2, 0, 0))
	disc(0.022, 1.04, Vector3(0, 0.72, 0.72), steel, Vector3(0, 0, PI / 2))

## Carroceria do hatch vem de hatch.glb (gerado por tools/hatch.py).
func _hatch(paint: StandardMaterial3D) -> void:
	# hatch.glb está na raiz do projeto. A referência antiga para models/hatch.glb
	# fazia o carro moderno carregar apenas as rodas e os componentes criados por script.
	var packed := load("res://hatch.glb") as PackedScene
	if packed == null:
		push_error("Não foi possível carregar res://hatch.glb. Verifique a importação do modelo.")
		return
	var scene := packed.instantiate() as Node3D
	if scene == null:
		push_error("O arquivo hatch.glb não possui uma raiz Node3D válida.")
		return
	add_child(scene)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var source_material := mesh_instance.mesh.surface_get_material(surface_index)
			if source_material != null and source_material.resource_name.to_lower() == "paint":
				mesh_instance.set_surface_override_material(surface_index, paint)
	interior(-0.62)
	for side in [-1.0, 1.0]:
		var number := Label3D.new()
		number.text = "23"
		number.font_size = 96
		number.pixel_size = 0.0033
		number.modulate = Color(0.03, 0.03, 0.05)
		number.outline_size = 0
		number.position = Vector3(side * 0.815, 0.01, -0.16)
		number.rotation.y = side * PI / 2
		add_child(number)

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(out) > 0.0: # Godot: face da frente em sentido horário
		var t := b
		b = c
		c = t
		n = -n
	st.set_normal(-n.normalized())
	for v in [a, b, c]:
		st.add_vertex(v)

## Extruda um perfil lateral entre x0 e x1; taper estreita o que fica acima de y0.
func prism(pts: PackedVector2Array, x0: float, x1: float, m: Material, taper := 0.0, y0 := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := func(p: Vector2, side: int) -> Vector3:
		var shift := taper * maxf(p.y - y0, 0.0)
		return Vector3(x1 - shift if side > 0 else x0 + shift, p.y, p.x)
	var ids := Geometry2D.triangulate_polygon(pts)
	for i in range(0, ids.size(), 3):
		for side in [-1, 1]:
			_tri(st, v.call(pts[ids[i]], side), v.call(pts[ids[i + 1]], side), v.call(pts[ids[i + 2]], side), Vector3(side, 0, 0))
	var cw := Geometry2D.is_polygon_clockwise(pts)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var e := (b - a).orthogonal() * (-1.0 if cw else 1.0)
		var out := Vector3(0, e.y, e.x)
		_tri(st, v.call(a, -1), v.call(b, -1), v.call(b, 1), out)
		_tri(st, v.call(a, -1), v.call(b, 1), v.call(a, 1), out)
	part(st.commit(), Vector3.ZERO, m)

func _poly(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in list:
		out.append(Vector2(p[0], p[1]))
	return out

func _arc(zc: float, r: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 9:
		var a := lerpf(from, to, i / 8.0)
		out.append(Vector2(zc + cos(a) * r, -0.41 + sin(a) * r))
	return out

func build(model: int, paint: Material) -> void:
	var black := mat(Color(0.04, 0.04, 0.045), 0.0, 0.7)
	var carbon := mat(Color(0.1, 0.1, 0.12), 0.6, 0.35)
	var glass := mat(Color(0.05, 0.08, 0.12, 0.4), 0.6, 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(paint as StandardMaterial3D).clearcoat_enabled = true
	var white := mat(Color(0.92, 0.92, 0.9), 0.3, 0.3)
	var lamp := mat(Color(1, 0.97, 0.85), 0.5, 0.05, true)
	var red := mat(Color(0.75, 0.03, 0.02), 0.2, 0.4, true)
	if model == 0:
		_hatch(paint as StandardMaterial3D)
		return
	loft(model, paint)
	var cab := _poly(CABIN[model])
	prism(cab, -0.73, 0.73, glass, 0.3, 0.28)
	var f := cab[1]
	interior(cab[0].x + 0.22)
	var r := cab[2]
	prism(PackedVector2Array([f, r, r + Vector2(-0.04, 0.05), f + Vector2(0.06, 0.05)]), -0.6, 0.6, paint)
	var hood_y: float = BODY[model][2][1] + 0.02
	for s in [-1.0, 1.0]:
		for z in [-1.3, 1.3]:
			box(Vector3(0.28, 0.32, 0.04), Vector3(s * 0.86, -0.5, z + 0.5), red)
		for z in [f.x + 0.45, 0.45, r.x]: # colunas
			box(Vector3(0.05, 0.46, 0.07), Vector3(s * 0.66, 0.52, z), black, Vector3(0, 0, s * 0.29))
		box(Vector3(0.07, 0.1, 1.6), Vector3(s * 0.8, -0.4, 0), carbon) # saia
		box(Vector3(0.2, 0.11, 0.14), Vector3(s * 0.86, 0.35, -0.55), black) # retrovisor
		box(Vector3(0.02, 0.03, 0.16), Vector3(s * 0.828, 0.17, 0.25), black) # maçaneta
		box(Vector3(0.01, 0.62, 0.015), Vector3(s * 0.823, -0.07, -0.55), black) # porta
		box(Vector3(0.01, 0.62, 0.015), Vector3(s * 0.823, -0.07, 0.55), black)
		box(Vector3(0.34, 0.13, 0.05), Vector3(s * 0.55, 0.0, -1.91), lamp) # farol
		box(Vector3(0.3, 0.14, 0.05), Vector3(s * 0.58, 0.12, BODY[model][-1][0]), red) # lanterna
		box(Vector3(0.28, 0.03, 0.4), Vector3(s * 0.35, hood_y, -1.15), black) # entradas do capô
		# grafismos originais
		var stripes: Array = [[white, -0.55, 0.25], [carbon, 0.0, 0.3], [white, 0.5, 0.15]] if model != 1 else []
		for q in stripes:
			var z: float = q[1]
			var w: float = q[2]
			prism(_poly([[z - 0.3, -0.34], [z - 0.3 + w, -0.34], [z + 0.3 + w, 0.27], [z + 0.3, 0.27]]), s * 0.824 - 0.003, s * 0.824 + 0.003, q[0])
		if model == 1:
			box(Vector3(0.01, 0.09, 2.0), Vector3(s * 0.826, 0.12, 0.2), mat(Color(1, 0.75, 0.02)))
			box(Vector3(0.01, 0.09, 2.0), Vector3(s * 0.826, 0.02, 0.1), red)
			box(Vector3(0.02, 0.26, 0.28), Vector3(s * 0.828, -0.18, 0.72), black) # tomada lateral
		elif model == 2:
			box(Vector3(0.012, 0.035, 1.4), Vector3(s * 0.828, -0.08, 0.1), mat(Color(0.75, 1, 0.1)), Vector3(-0.3, 0, 0))
		var number := Label3D.new()
		number.text = str(7 + model * 11)
		number.font_size = 96
		number.pixel_size = 0.0035
		number.outline_size = 24
		number.position = Vector3(s * 0.842, -0.05, 0.0)
		number.rotation.y = s * PI / 2
		add_child(number)
	box(Vector3(1.55, 0.2, 0.18), Vector3(0, -0.29, -1.88), black) # para-choques
	box(Vector3(1.62, 0.07, 0.3), Vector3(0, -0.41, -1.8), carbon)
	box(Vector3(0.7, 0.14, 0.04), Vector3(0, -0.03, -1.925), black) # grade
	for i in 3:
		box(Vector3(0.68, 0.012, 0.02), Vector3(0, -0.07 + i * 0.04, -1.95), carbon)
	var lights := [-0.45, -0.15, 0.15, 0.45]
	for x in lights:
		disc(0.13, 0.1, Vector3(x, 0.14, -1.93), black, Vector3(PI / 2, 0, 0))
		disc(0.105, 0.02, Vector3(x, 0.14, -1.99), lamp, Vector3(PI / 2, 0, 0))
	if model == 1:
		for x in [-0.62, 0.62]:
			disc(0.11, 0.08, Vector3(x, -0.15, -1.98), lamp, Vector3(PI / 2, 0, 0))
	var tail: float = BODY[model][-1][0]
	box(Vector3(1.5, 0.22, 0.14), Vector3(0, -0.27, tail), black) # difusor
	for x in [-0.45, -0.15, 0.15, 0.45]:
		box(Vector3(0.03, 0.13, 0.24), Vector3(x, -0.38, tail), carbon)
	disc(0.07, 0.24, Vector3(0.55, -0.31, tail + 0.05), mat(Color(0.6, 0.6, 0.62), 0.9, 0.3), Vector3(PI / 2, 0, 0))
	if model != 1:
		box(Vector3(0.36, 0.1, 0.34), Vector3(0, 0.84, f.x + 0.28), black) # scoop no teto
	var wing_y: float = [0.82, 0.68, 0.64][model]
	var wing_z: float = [1.55, 1.82, 1.82][model]
	var wing: Material = white if model == 1 else carbon
	box(Vector3(1.6, 0.05, 0.38), Vector3(0, wing_y, wing_z), wing, Vector3(-0.12, 0, 0))
	for x in [-0.8, 0.8]:
		box(Vector3(0.04, 0.24, 0.44), Vector3(x, wing_y - 0.04, wing_z), wing)
		box(Vector3(0.05, wing_y - 0.3, 0.14), Vector3(x * 0.6, (wing_y + 0.3) / 2.0, wing_z), wing)

## spin gira com a roda; pivot só esterça e acompanha a suspensão.
func wheel(pivot: Node3D, spin: Node3D, side: float, model: int) -> void:
	var rubber := mat(Color(0.025, 0.026, 0.028), 0.0, 0.96)
	var sidewall := mat(Color(0.055, 0.057, 0.06), 0.0, 0.88)
	var rim := mat(Color(0.76, 0.78, 0.8) if model != 2 else Color(0.13, 0.14, 0.16), 0.88, 0.26)
	var steel := mat(Color(0.38, 0.41, 0.44), 0.86, 0.34)
	var red := mat(Color(0.72, 0.035, 0.025), 0.25, 0.42)
	var axle_axis := Vector3(0, 0, PI / 2)

	# Carcaça larga do pneu, com ombro lateral e banda de rodagem.
	var tyre := CylinderMesh.new()
	tyre.top_radius = 0.355
	tyre.bottom_radius = 0.355
	tyre.height = 0.29
	tyre.radial_segments = 36
	part(tyre, Vector3.ZERO, rubber, axle_axis, spin)
	for face in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.265
		ring.outer_radius = 0.305
		ring.rings = 10
		ring.ring_segments = 32
		part(ring, Vector3(face * side * 0.147, 0, 0), sidewall, Vector3(0, PI / 2, 0), spin)
		disc(0.235, 0.018, Vector3(face * side * 0.158, 0, 0), rim, axle_axis, spin)
		disc(0.195, 0.012, Vector3(face * side * 0.17, 0, 0), steel, axle_axis, spin)
		disc(0.07, 0.028, Vector3(face * side * 0.19, 0, 0), rim, axle_axis, spin)
		for i in 12:
			var angle := TAU * float(i) / 12.0
			var spoke := BoxMesh.new()
			spoke.size = Vector3(0.025, 0.17, 0.035)
			part(spoke, Vector3(face * side * 0.19, cos(angle) * 0.12, sin(angle) * 0.12), rim,
				Vector3(angle, 0, 0), spin)
		for i in 5:
			var angle := TAU * float(i) / 5.0
			var nut := SphereMesh.new()
			nut.radius = 0.017
			nut.height = 0.034
			part(nut, Vector3(face * side * 0.205, cos(angle) * 0.085, sin(angle) * 0.085), steel, Vector3.ZERO, spin)
		box(Vector3(0.045, 0.12, 0.09), Vector3(face * side * 0.12, 0.105, 0.13), red, Vector3.ZERO, spin)

	# Sulcos transversais repetidos em volta da banda.
	for i in 24:
		var angle := TAU * float(i) / 24.0
		box(Vector3(0.205, 0.035, 0.058),
			Vector3(0, cos(angle) * 0.357, sin(angle) * 0.357),
			sidewall, Vector3(angle, 0, 0), spin)
