class_name RallyCar
extends RigidBody3D
## Carro com suspensão por raycast e modelo de pneu com círculo de atrito.

const SURFACES := { # [aderência, resistência ao rolamento]
	"asfalto": [1.25, 0.015], "terra": [0.9, 0.03], "cascalho": [0.8, 0.04],
	"lama": [0.55, 0.09], "neve": [0.4, 0.06], "gelo": [0.18, 0.01],
	"areia": [0.65, 0.12], "grama": [0.55, 0.07]}
const GEARS := [3.2, 2.1, 1.55, 1.18, 0.95]
const FINAL := 4.1
const RADIUS := 0.34
const REST := 0.55

var drive := "AWD"
var torque := 300.0
var throttle := 0.0
var brake_input := 0.0
var steer_input := 0.0
var handbrake := false
var gear := 1
var rpm := 1000.0
var damage := 0.0
var surface := "terra"
var frozen_controls := true
var slip := 0.0
var _marks := MultiMesh.new()
var _mark_next := 0
var _stones := CPUParticles3D.new()
var _dust := CPUParticles3D.new()
var _dust_mat := StandardMaterial3D.new()
var _steer := 0.0
var _last_vel := Vector3.ZERO
var _wheels: Array = []
var _paint := StandardMaterial3D.new()
var _color := Color.RED

func setup(cfg: Dictionary) -> void:
	drive = cfg.drive
	torque = cfg.torque
	mass = cfg.mass
	_color = cfg.color
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.25, 0)
	_paint.albedo_color = _color
	_paint.metallic = 0.5
	_paint.roughness = 0.3
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.7, 0.6, 3.8)
	shape.shape = box
	shape.position.y = 0.15
	add_child(shape)
	_box(Vector3(1.75, 0.5, 3.9), Vector3(0, 0.1, 0), _paint)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08, 0.1, 0.14)
	glass.metallic = 0.8
	_box(Vector3(1.5, 0.45, 1.7), Vector3(0, 0.55, 0.25), glass)
	_box(Vector3(1.55, 0.08, 1.5), Vector3(0, 0.8, 0.3), _paint)
	_box(Vector3(1.7, 0.08, 0.35), Vector3(0, 0.65, 1.85), _paint)
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var puff := QuadMesh.new()
	puff.size = Vector2(0.5, 0.5)
	puff.material = _dust_mat
	_dust.mesh = puff
	_dust.position = Vector3(0, -0.4, 1.7)
	_dust.amount = 40
	_dust.lifetime = 0.9
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.9, 0.1, 0.2)
	_dust.direction = Vector3(0, 1, 1)
	_dust.initial_velocity_max = 3.0
	_dust.gravity = Vector3(0, -1, 0)
	_dust.scale_amount_max = 2.5
	_dust.emitting = false
	add_child(_dust)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.03, 0.02, 0.02)
	var strip := BoxMesh.new()
	strip.size = Vector3(0.24, 0.01, 0.55)
	strip.material = black
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.mesh = strip
	_marks.instance_count = 300
	for i in 300:
		_marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var trail := MultiMeshInstance3D.new()
	trail.multimesh = _marks
	trail.top_level = true
	add_child(trail)
	var pebble := BoxMesh.new()
	pebble.size = Vector3(0.09, 0.07, 0.09)
	pebble.material = black
	_stones.mesh = pebble
	_stones.position = Vector3(0, -0.4, 1.6)
	_stones.amount = 16
	_stones.lifetime = 0.7
	_stones.local_coords = false
	_stones.direction = Vector3(0, 0.7, 1)
	_stones.spread = 30.0
	_stones.initial_velocity_min = 3.0
	_stones.initial_velocity_max = 7.0
	_stones.emitting = false
	add_child(_stones)
	var tyre := CylinderMesh.new()
	tyre.top_radius = RADIUS
	tyre.bottom_radius = RADIUS
	tyre.height = 0.28
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.05, 0.05, 0.05)
	tyre.material = rubber
	for z in [-1.3, 1.3]:
		for x in [-0.85, 0.85]:
			var pivot := Node3D.new()
			var mesh := MeshInstance3D.new()
			mesh.mesh = tyre
			mesh.rotation.z = PI / 2
			var spin := Node3D.new()
			spin.add_child(mesh)
			var spoke := _box(Vector3(0.3, 0.45, 0.07), Vector3.ZERO, glass)
			spoke.reparent(spin, false)
			pivot.add_child(spin)
			add_child(pivot)
			_wheels.append({"pos": Vector3(x, 0, z), "front": z < 0, "node": pivot, "spin": spin, "comp": 0.0, "last": Vector3.ZERO})

func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	m.mesh = b
	m.position = pos
	add_child(m)
	return m

func speed_kmh() -> float:
	return linear_velocity.length() * 3.6

func _physics_process(delta: float) -> void:
	var dv := (linear_velocity - _last_vel).length()
	_last_vel = linear_velocity
	if dv > 4.0:
		damage = minf(damage + (dv - 4.0) * 0.04, 1.0)
		_paint.albedo_color = _color.darkened(damage * 0.7)
	var b := global_transform.basis
	var fwd_speed := linear_velocity.dot(-b.z)
	var limit := lerpf(0.55, 0.18, clampf(absf(fwd_speed) / 40.0, 0.0, 1.0))
	_steer = move_toward(_steer, steer_input * limit, delta * 2.0)
	var reverse := brake_input > 0.0 and fwd_speed < 1.0
	_update_gearbox(fwd_speed)
	var drive_force := 0.0
	if not frozen_controls:
		var curve := clampf(1.0 - pow((rpm - 4500.0) / 5000.0, 2), 0.3, 1.0)
		if reverse:
			drive_force = -torque * brake_input * GEARS[0] * FINAL / RADIUS * 0.5
		elif rpm < 7400.0:
			drive_force = torque * curve * throttle * GEARS[gear - 1] * FINAL / RADIUS
		drive_force *= 1.0 - damage * 0.5
	var driven := 4 if drive == "AWD" else 2
	var space := get_world_3d().direct_space_state
	var com := global_transform * center_of_mass
	var side_speed := 0.0
	var grounded := false
	for k in 4:
		var w: Dictionary = _wheels[k]
		var comp := 0.0
		var origin: Vector3 = global_transform * w.pos
		var query := PhysicsRayQueryParameters3D.create(origin, origin - b.y * (REST + RADIUS))
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		var length := REST
		if hit:
			length = maxf(origin.distance_to(hit.position) - RADIUS, 0.0)
			surface = hit.collider.get_meta("surface", "grama")
			var point: Vector3 = hit.position
			var arm := point - global_position
			var vel := linear_velocity + angular_velocity.cross(point - com)
			comp = REST - length
			var spring := comp * mass * 18.0 - vel.dot(b.y) * mass * 2.2
			spring += (comp - _wheels[k ^ 1].comp) * mass * 7.0 # barra estabilizadora
			spring += maxf(0.12 - length, 0.0) * mass * 80.0 # batente nas aterrissagens
			var load := clampf(spring, 0.0, mass * 30.0)
			apply_force(b.y * load, origin - global_position)
			var n: Vector3 = hit.normal
			var f := -b.z.rotated(b.y.normalized(), -_steer if w.front else 0.0)
			f = f.slide(n).normalized()
			var side := f.cross(n).normalized()
			grounded = true
			side_speed = maxf(side_speed, absf(vel.dot(side)))
			var mu: float = SURFACES[surface][0]
			var long := 0.0
			var is_driven: bool = drive == "AWD" or (drive == "FWD") == w.front
			if is_driven:
				long = drive_force / driven
			var v_long := vel.dot(f)
			long -= clampf(v_long, -1.0, 1.0) * load * SURFACES[surface][1]
			if brake_input > 0.0 and not reverse:
				long -= clampf(v_long, -1.0, 1.0) * brake_input * mass * (3.5 if w.front else 2.2)
			var grip := mu * load * clampf(1.1 - load / (mass * 40.0), 0.85, 1.05)
			var lat := -vel.dot(side) * mass * 2.5
			if handbrake and not w.front:
				long = -clampf(v_long, -1.0, 1.0) * grip * 0.6
				grip *= 0.5
			var total := Vector2(long, lat).limit_length(grip)
			apply_force(f * total.x + side * total.y, arm)
			var sliding := absf(vel.dot(side)) > 3.0 or (handbrake or brake_input > 0.8)
			if not w.front and sliding and vel.length() > 5.0 and point.distance_to(w.last) > 0.45:
				w.last = point
				_marks.set_instance_transform(_mark_next, Transform3D(Basis.looking_at(f, n), point + n * 0.02))
				_mark_next = (_mark_next + 1) % 300
		w.comp = comp
		w.node.position = w.pos - Vector3(0, length, 0)
		w.node.rotation.y = -_steer if w.front else 0.0
		if not (handbrake and not w.front):
			w.spin.rotate_x(-fwd_speed / RADIUS * delta)
	slip = clampf((side_speed - 1.5) / 6.0, 0.0, 1.0)
	_dust.emitting = grounded and surface != "asfalto" and speed_kmh() > 15.0
	_dust_mat.albedo_color = Color(Track.COLORS[surface].lightened(0.2), 0.45)
	_stones.emitting = grounded and throttle > 0.6 and speed_kmh() > 10.0 and surface in ["cascalho", "terra"]
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.45)

func _update_gearbox(fwd_speed: float) -> void:
	var wheel_rpm := absf(fwd_speed) / (TAU * RADIUS) * 60.0 * FINAL
	rpm = maxf(wheel_rpm * GEARS[gear - 1], 1000.0 + throttle * 2000.0)
	if rpm > 6800.0 and gear < GEARS.size():
		gear += 1
	elif gear > 1 and wheel_rpm * GEARS[gear - 2] < 5200.0:
		gear -= 1
