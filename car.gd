class_name RallyCar
extends RigidBody3D
## Carro com suspensão por raycast e modelo de pneu com círculo de atrito.

const SURFACES := { # [atrito, rolamento, rigidez B do pneu]
	"asfalto": [1.3, 0.015, 11.0], "terra": [0.95, 0.03, 7.0], "cascalho": [0.82, 0.04, 6.0],
	"lama": [0.55, 0.09, 4.5], "neve": [0.42, 0.06, 6.0], "gelo": [0.16, 0.01, 8.0],
	"areia": [0.65, 0.12, 4.5], "grama": [0.55, 0.07, 6.0]}
const GEARS := [3.2, 2.1, 1.55, 1.18, 0.95]
const FINAL := 4.1
const RADIUS := 0.34
const REST := 0.55

var drive := "AWD"
var stiffness := 18.0
var manual := false
var abs_on := true
var tcs := true
var esp := false
var lock := 45.0
var telemetry := ""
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
var _headlights: Array[SpotLight3D] = []

func setup(cfg: Dictionary) -> void:
	drive = cfg.drive
	torque = cfg.torque
	mass = cfg.mass
	_color = cfg.color
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.25, [-0.12, -0.05, 0.0][cfg.model])
	inertia = Vector3(1800.0, 2000.0, 650.0) * mass / 1250.0
	lock = [45.0, 65.0, 35.0][cfg.model]
	_paint.albedo_color = _color
	_paint.metallic = 0.5
	_paint.roughness = 0.3
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.7, 0.6, 3.8)
	shape.shape = box
	shape.position.y = 0.15
	add_child(shape)
	# Faróis direcionais para as etapas noturnas; sombras desativadas para poupar GPU mobile.
	for x in [-0.5, 0.5]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(x, 0.27, -1.78)
		beam.target_position = Vector3(-x * 0.15, -0.12, -38.0)
		beam.spot_range = 58.0
		beam.spot_angle = 38.0
		beam.spot_angle_attenuation = 0.9
		beam.light_color = Color(1.0, 0.91, 0.72)
		beam.light_energy = 16.0
		beam.shadow_enabled = false
		beam.visible = false
		add_child(beam)
		_headlights.append(beam)
	var visual := CarVisual.new()
	visual.name = "Visual"
	add_child(visual)
	var model: int = cfg.model
	stiffness = cfg.stiff
	visual.build(model, _paint)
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
	for z in [-1.3, 1.3]:
		for x in [-0.85, 0.85]:
			var pivot := Node3D.new()
			var spin := Node3D.new()
			pivot.add_child(spin)
			add_child(pivot)
			visual.wheel(pivot, spin, signf(x), model)
			_wheels.append({"pos": Vector3(x, 0, z), "front": z < 0, "node": pivot, "spin": spin, "comp": 0.0, "last": Vector3.ZERO, "omega": 0.0, "sx": 0.0})

func set_headlights(enabled: bool) -> void:
	for beam in _headlights:
		beam.visible = enabled

func speed_kmh() -> float:
	return linear_velocity.length() * 3.6

func shift(step: int) -> void:
	gear = clampi(gear + step, 1, GEARS.size())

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
	var steer := _steer + damage * 0.025 # direção desalinhada pelos danos
	var reverse := brake_input > 0.0 and fwd_speed < 1.0
	var brake := 0.0 if reverse else brake_input

	# Motor e câmbio
	var driven: Array = [0, 1, 2, 3] if drive == "AWD" else ([0, 1] if drive == "FWD" else [2, 3])
	var omega := 0.0
	for k in driven:
		omega += _wheels[k].omega / driven.size()
	var ratio: float = GEARS[0 if reverse else gear - 1] * FINAL
	var wheel_rpm := absf(omega) * ratio * 60.0 / TAU
	rpm = clampf(maxf(wheel_rpm, 1000.0 + throttle * 2500.0), 1000.0, 7600.0)
	if not manual and not reverse:
		if rpm > 6800.0 and gear < GEARS.size() and fwd_speed > 3.0:
			gear += 1
		elif gear > 1 and wheel_rpm * GEARS[gear - 2] / GEARS[gear - 1] < 5200.0:
			gear -= 1
	var engine := 0.0
	if not frozen_controls:
		var curve := clampf(1.0 - pow((rpm - 4500.0) / 5000.0, 2), 0.35, 1.0)
		var gas := brake_input * 0.5 if reverse else throttle
		if rpm < 7400.0: # corte de giro
			engine = torque * curve * gas * (1.0 - damage * 0.5)
		if gas < 0.05 and wheel_rpm > 1000.0:
			engine = -torque * 0.18 * rpm / 7000.0 * signf(omega) # freio-motor
	var total_torque := engine * ratio * (-1.0 if reverse else 1.0)
	var share := 0.45 if drive == "AWD" else (1.0 if drive == "FWD" else 0.0)
	var front_avg: float = (_wheels[0].omega + _wheels[1].omega) / 2.0
	var rear_avg: float = (_wheels[2].omega + _wheels[3].omega) / 2.0

	var space := get_world_3d().direct_space_state
	var com := global_transform * center_of_mass
	var side_speed := 0.0
	var grounded := false
	telemetry = ""
	for k in 4:
		var w: Dictionary = _wheels[k]
		var front: bool = w.front
		# Ackermann: a roda de dentro esterça mais
		var angle := 0.0
		if front and absf(steer) > 0.001:
			angle = atan(2.6 / (2.6 / tan(steer) - w.pos.x))
		var origin: Vector3 = global_transform * w.pos
		var query := PhysicsRayQueryParameters3D.create(origin, origin - b.y * (REST + RADIUS + 0.32))
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		var length := REST
		var comp := 0.0

		# Torques na roda: diferencial com deslizamento limitado
		var t := total_torque * (share if front else 1.0 - share) / 2.0
		if k in driven:
			t += clampf((_wheels[k ^ 1].omega - w.omega) * lock, -900.0, 900.0)
			if drive == "AWD":
				t += clampf((rear_avg - front_avg) * lock * 0.5, -700.0, 700.0) * (0.5 if front else -0.5)
			if tcs and w.sx > 0.2 and throttle > 0.0:
				t *= 0.5
		var brake_torque := brake * mass * (1.25 if front else 0.8)
		if abs_on and w.sx < -0.18:
			brake_torque *= 0.35
		if handbrake and not front:
			brake_torque = 2600.0
		var wheel_i := 1.4
		var reaction := 0.0
		var stiff_x := 0.0
		if hit:
			grounded = true
			length = maxf(origin.distance_to(hit.position) - RADIUS, 0.0)
			comp = REST - length
			surface = hit.collider.get_meta("surface", "grama")
			var data: Array = SURFACES[surface]
			var point: Vector3 = hit.position
			var n: Vector3 = hit.normal
			var vel := linear_velocity + angular_velocity.cross(point - com)
			var spring := comp * mass * stiffness - vel.dot(b.y) * mass * (2.6 if vel.dot(b.y) < 0.0 else 3.2)
			spring += (comp - _wheels[k ^ 1].comp) * mass * (8.0 if front else 6.0)
			spring += maxf(0.12 - length, 0.0) * mass * 80.0
			var load := clampf(spring, 0.0, mass * 30.0)
			apply_force(b.y * load, origin - global_position)

			# Pneu: Pacejka simplificado com escorregamento combinado
			var f := (-b.z).rotated(b.y.normalized(), -angle).slide(n).normalized()
			var side := f.cross(n).normalized()
			var v_long := vel.dot(f)
			var v_lat := vel.dot(side)
			var ref := maxf(absf(v_long), 3.0)
			var sx: float = (w.omega * RADIUS - v_long) / ref
			var sy := atan2(v_lat, ref)
			var s := maxf(sqrt(sx * sx + sy * sy), 0.0001)
			var grip: float = data[0] * load * clampf(1.1 - load / (mass * 40.0), 0.85, 1.05)
			var force := grip * sin(1.45 * atan(data[2] * s))
			var fx := force * sx / s
			var fy := -force * sy / s
			fx -= clampf(v_long, -1.0, 1.0) * load * data[1]
			apply_force(f * fx + side * fy, point - global_position)
			reaction = force * sx / s * RADIUS
			stiff_x = grip * 1.45 * data[2] * RADIUS / ref
			w.sx = sx
			side_speed = maxf(side_speed, maxf(absf(v_lat), absf(sx) * 5.0 - 1.0))
			telemetry += "R%d %5.0f N  sx %5.2f  deriva %5.1f°  %s\n" % [k + 1, load, sx, rad_to_deg(sy), surface]
			if not front and (absf(sy) > 0.15 or absf(sx) > 0.3) and vel.length() > 5.0 and point.distance_to(w.last) > 0.45:
				w.last = point
				_marks.set_instance_transform(_mark_next, Transform3D(Basis.looking_at(f, n), point + n * 0.02))
				_mark_next = (_mark_next + 1) % 300
		# integração semi-implícita: estável a 120 Hz
		w.omega += delta * (t - reaction) / (wheel_i + delta * RADIUS * stiff_x)
		w.omega = move_toward(w.omega, 0.0, brake_torque * delta / wheel_i)
		w.omega = clampf(w.omega, -300.0, 300.0)
		w.comp = comp
		w.node.position = w.pos - Vector3(0, maxf(length, 0.3), 0)
		w.node.rotation.y = -angle
		w.spin.rotate_x(-w.omega * delta)

	if esp and grounded and fwd_speed > 8.0:
		var wanted := -fwd_speed * tan(steer) / 2.6
		apply_torque(b.y * (wanted - angular_velocity.dot(b.y)) * mass * 0.8)
	slip = clampf((side_speed - 1.5) / 6.0, 0.0, 1.0)
	_dust.emitting = grounded and surface != "asfalto" and speed_kmh() > 15.0
	_dust_mat.albedo_color = Color(Track.SURFACE_COLORS[surface].lightened(0.2), 0.45)
	_stones.emitting = grounded and throttle > 0.6 and speed_kmh() > 10.0 and surface in ["cascalho", "terra"]
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.45)
	if grounded: # sustentação negativa do aerofólio
		apply_central_force(-b.y * fwd_speed * fwd_speed * 0.9)
