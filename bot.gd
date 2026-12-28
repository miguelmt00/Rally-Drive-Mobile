class_name RallyBot
extends RefCounted
## Piloto de IA: só mexe nos comandos do carro; a física é a mesma do jogador.

const STYLES := { # [ritmo em curva, taxa de erro, distância para ultrapassar]
	"agressivo": [1.06, 0.12, 8.0], "defensivo": [0.92, 0.04, 14.0],
	"técnico": [1.0, 0.02, 11.0], "equilibrado": [0.97, 0.06, 11.0]}

var nick := ""
var style := "equilibrado"
var skill := 0.85
var car: RallyCar
var track: Track
var progress := 0
var finish_time := 0.0
var penalty := 0.0
var _stuck := 0.0
var _error := 0.0
var _error_left := 0.0

func drive(delta: float, waiting: bool, others: Array) -> void:
	car.frozen_controls = waiting
	car.handbrake = waiting
	var last := track.points.size() - 1
	for i in range(progress + 1, mini(progress + 6, last + 1)):
		if car.global_position.distance_to(track.points[i]) < 10.0:
			progress = i
	if waiting:
		return
	if finish_time > 0.0:
		car.throttle = 0.0
		car.brake_input = 1.0 if car.speed_kmh() > 5.0 else 0.0
		car.handbrake = car.brake_input == 0.0
		return
	var s: Array = STYLES[style]
	var speed := car.linear_velocity.length()
	var aim := mini(progress + 2 + int(speed / 8.0), last)
	var target := track.points[aim]
	var local := car.global_transform.affine_inverse() * target
	# ultrapassagem: desvia do carro que está logo à frente
	for o in others:
		if o != car:
			var rel: Vector3 = car.global_transform.affine_inverse() * o.global_position
			if rel.z < 0.0 and rel.z > -s[2] and absf(rel.x) < 2.2:
				local.x += -3.0 if rel.x > 0.0 else 3.0
	_error_left -= delta
	if _error_left <= 0.0:
		_error_left = 1.0
		_error = randf_range(-0.35, 0.35) if randf() < s[1] * (1.3 - skill) * 2.0 else 0.0
	var limit := lerpf(0.55, 0.18, clampf(speed / 40.0, 0.0, 1.0))
	car.steer_input = clampf(atan2(local.x, -local.z) / limit + _error, -1.0, 1.0)
	# velocidade permitida considerando as curvas à frente e a distância de frenagem
	var allowed := 50.0 * skill
	for j in 20:
		var i := progress + j
		if i + 4 > last:
			break
		var a := track.points[i + 1] - track.points[i]
		var b := track.points[i + 4] - track.points[i + 3]
		a.y = 0.0
		b.y = 0.0
		var radius := 12.0 / maxf(a.angle_to(b), 0.01)
		var mu: float = RallyCar.SURFACES[track.surfaces[i]][0]
		var corner: float = sqrt(mu * 9.8 * radius) * skill * s[0]
		allowed = minf(allowed, sqrt(corner * corner + 2.0 * mu * 6.0 * j * Track.STEP))
	car.throttle = clampf((allowed - speed) * 0.5, 0.0, 0.6 + 0.4 * skill)
	car.brake_input = clampf((speed - allowed - 1.0) * 0.3, 0.0, 1.0) if speed > 3.0 else 0.0
	# recuperação: ré por um instante; se não resolver, volta à pista com punição
	_stuck = _stuck + delta if speed < 2.0 else 0.0
	if _stuck > 2.0:
		car.throttle = 0.0
		car.brake_input = 1.0
		car.steer_input = -car.steer_input
	var off := car.global_position.distance_to(track.points[progress]) > 20.0
	if _stuck > 5.0 or off or car.global_transform.basis.y.y < 0.2:
		var p := track.points[progress]
		car.global_transform = Transform3D(Basis.looking_at(track.points[mini(progress + 1, last)] - p), p + Vector3.UP)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car._last_vel = Vector3.ZERO
		penalty += 5.0
		_stuck = 0.0
