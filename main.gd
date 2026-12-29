extends Node3D
## Menu, corrida, câmera, HUD, toque e recordes.

const CARS := [
	{"name": "Hatch Moderno", "model": 0, "drive": "AWD", "torque": 285.0, "mass": 1230.0, "stiff": 19.0, "color": Color.WHITE},
	{"name": "Clássico Grupo B", "model": 1, "drive": "AWD", "torque": 320.0, "mass": 1100.0, "stiff": 16.0, "color": Color(0.9,0.89,0.84)},
	{"name": "Sedan Rally", "model": 2, "drive": "RWD", "torque": 300.0, "mass": 1300.0, "stiff": 18.0, "color": Color(0.02,0.14,0.65)}]
const SAVE := "user://recordes.cfg"

var track: Track
var car: RallyCar
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var selected_map := "serra_verde"
var camera := Camera3D.new()
var ui := CanvasLayer.new()
var hud: Label
var note: Label
var records := ConfigFile.new()
var car_index := 0
var progress := 0
var time := 0.0
var countdown := 3.0
var racing := false
var auto_gas := false
var cam_mode := 0
var stage_seed := 0
var sound := EngineAudio.new()
var spoken := -1
var manual := false
var assists := 1
var show_telemetry := false
const ASSISTS := ["Nenhuma", "ABS + tração", "Todas"]
var bots: Array[RallyBot] = []
var bot_count := 3
var difficulty := 1
const LEVELS := [["Fácil", 0.7], ["Normal", 0.82], ["Difícil", 0.92], ["Profissional", 1.0]]
const NAMES := ["Bia", "Caio", "Duda", "Enzo", "Lara", "Theo", "Nina"]

func _ready() -> void:
	records.load(SAVE)
	for a in [["gas", KEY_UP], ["brake", KEY_DOWN], ["left", KEY_LEFT], ["right", KEY_RIGHT], ["hand", KEY_SPACE], ["up", KEY_E], ["down", KEY_Q]]:
		InputMap.add_action(a[0])
		var e := InputEventKey.new()
		e.keycode = a[1]
		InputMap.action_add_event(a[0], e)
	world_environment = WorldEnvironment.new()
	world_environment.environment = Environment.new()
	world_environment.environment.background_mode = Environment.BG_COLOR
	world_environment.environment.background_color = Color(0.48, 0.67, 0.82)
	world_environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.environment.ambient_light_color = Color(0.48, 0.55, 0.49)
	world_environment.environment.fog_enabled = true
	world_environment.environment.fog_light_color = Color(0.55, 0.68, 0.73)
	world_environment.environment.fog_density = 0.0028
	add_child(world_environment)
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-45, 35, 0)
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 90.0
	add_child(sun_light)
	add_child(sound)
	add_child(camera)
	camera.position = Vector3(0, 5, 10)
	add_child(ui)
	_build_track()
	_menu()

func _build_track() -> void:
	if track:
		remove_child(track)
		track.queue_free()
	track = Track.new()
	track.map_id = selected_map
	track.seed_value = stage_seed
	add_child(track)
	var info := track.get_map_info()
	var environment := world_environment.environment
	environment.background_color = info["sky"]
	environment.ambient_light_color = info["ambient"]
	environment.fog_light_color = info["fog"]
	environment.fog_density = float(info["fog_density"])
	sun_light.light_color = info["sun"]
	sun_light.light_energy = 0.28 if selected_map == "rally_noturno" else 1.0

func _selected_map_info() -> Dictionary:
	for info in Track.MAP_CATALOG:
		if info["id"] == selected_map:
			return info
	return Track.MAP_CATALOG[0]

func _map_menu() -> void:
	var box := _panel("SELECIONE O AMBIENTE")
	box.columns = 1
	for info in Track.MAP_CATALOG:
		var id: String = info["id"]
		var mark := "✓  " if id == selected_map else ""
		var item := Button.new()
		item.text = mark + str(info["name"]) + "   •   " + str(info["subtitle"])
		item.tooltip_text = str(info["description"])
		item.custom_minimum_size = Vector2(920, 72)
		item.add_theme_font_size_override("font_size", 23)
		item.pressed.connect(_select_map.bind(id))
		box.add_child(item)
	_button(box, "VOLTAR", _menu)

func _select_map(id: String) -> void:
	selected_map = id
	stage_seed = 0
	_build_track()
	_menu()

func _key() -> String:
	return "%s_%d_%d" % [selected_map, stage_seed, car_index]

func _clear_ui() -> void:
	for c in ui.get_children():
		c.queue_free()

func _button(box: Control, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(480, 66)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(action)
	box.add_child(b)

func _panel(title: String) -> GridContainer:
	_clear_ui()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(center)
	var box := VBoxContainer.new()
	center.add_child(box)
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 44)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)
	return grid

func _menu() -> void:
	racing = false
	sound.car = null
	_clear_bots()
	if car:
		remove_child(car)
		car.queue_free()
		car = null
	var map_info := _selected_map_info()
	var stage_label := "Etapa principal" if stage_seed == 0 else "Variação %d" % stage_seed
	var box := _panel("RALLY DRIVE  •  " + str(map_info["name"]) + "  •  " + stage_label)
	_button(box, "MAPAS E ETAPAS  —  " + str(map_info["name"]), _map_menu)
	for i in CARS.size():
		var best: float = records.get_value("tempo", "%s_%d_%d" % [selected_map, stage_seed, i], 0.0)
		var label: String = CARS[i].name + ("  •  recorde " + _fmt(best) if best > 0 else "")
		_button(box, label, _start.bind(i))
	_button(box, "Acelerador automático: " + ("SIM" if auto_gas else "NÃO"),
		func(): auto_gas = not auto_gas; _menu())
	_button(box, "Câmbio: " + ("manual" if manual else "automático"), func(): manual = not manual; _menu())
	_button(box, "Assistências: " + ASSISTS[assists], func(): assists = (assists + 1) % 3; _menu())
	_button(box, "Telemetria: " + ("SIM" if show_telemetry else "NÃO"), func(): show_telemetry = not show_telemetry; _menu())
	_button(box, "Bots: %d" % bot_count, func(): bot_count = (bot_count + 1) % 8; _menu())
	_button(box, "Dificuldade: " + LEVELS[difficulty][0], func(): difficulty = (difficulty + 1) % 4; _menu())
	_button(box, "Nova variação deste mapa", func(): stage_seed = randi_range(1, 9999); _build_track(); _menu())
	_button(box, "Etapa principal deste mapa", func(): stage_seed = 0; _build_track(); _menu())
	_button(box, "Motor: %d%%" % int(sound.engine_vol * 100),
		func(): sound.engine_vol = fmod(sound.engine_vol + 0.5, 1.5); _menu())
	_button(box, "Efeitos: %d%%" % int(sound.fx_vol * 100),
		func(): sound.fx_vol = fmod(sound.fx_vol + 0.5, 1.5); _menu())

func _start(i: int) -> void:
	car_index = i
	if car:
		remove_child(car)
		car.queue_free()
	car = RallyCar.new()
	car.setup(CARS[i])
	car.manual = manual
	car.abs_on = assists > 0
	car.tcs = assists > 0
	car.esp = assists > 1
	add_child(car)
	_place(0)
	progress = 0
	_spawn_bots()
	_apply_vehicle_lights()
	time = 0.0
	countdown = 3.0
	racing = true
	spoken = -1
	sound.car = car
	_clear_ui()
	hud = _label(Vector2(24, 16), 32)
	note = _label(Vector2(360, 110), 46)
	var s := get_viewport().get_visible_rect().size
	_touch("◀", "left", Vector2(30, s.y - 190))
	_touch("▶", "right", Vector2(210, s.y - 190))
	_touch("FREIO", "brake", Vector2(s.x - 360, s.y - 190))
	_touch("ACEL", "gas", Vector2(s.x - 180, s.y - 190))
	if manual:
		_touch("−", "down", Vector2(30, s.y - 370))
		_touch("+", "up", Vector2(210, s.y - 370))
	_touch("MÃO", "hand", Vector2(s.x - 180, s.y - 370))
	_small("Câmera", Vector2(s.x - 170, 16), func(): cam_mode = (cam_mode + 1) % 5)
	_small("Repor +5s", Vector2(s.x - 340, 16), func(): _place(progress); time += 5.0)
	_small("Menu", Vector2(s.x - 510, 16), _menu)

func _clear_bots() -> void:
	for b in bots:
		remove_child(b.car)
		b.car.queue_free()
	bots.clear()

func _spawn_bots() -> void:
	_clear_bots()
	for i in bot_count:
		var bot := RallyBot.new()
		var cfg: Dictionary = CARS[i % CARS.size()].duplicate()
		cfg.color = Color.from_hsv(float(i) / 7.0, 0.75, 0.8)
		bot.nick = NAMES[i]
		bot.style = RallyBot.STYLES.keys()[i % 4]
		bot.skill = LEVELS[difficulty][1] * randf_range(0.96, 1.03)
		bot.track = track
		bot.car = RallyCar.new()
		bot.car.setup(cfg)
		add_child(bot.car)
		var slot := i + 1
		bot.car.global_transform = track.grid_transform(slot)
		bot.car.linear_velocity = Vector3.ZERO
		bot.car.angular_velocity = Vector3.ZERO
		bots.append(bot)
	car.global_transform = track.grid_transform(0)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.sleeping = false

func _apply_vehicle_lights() -> void:
	var night := selected_map == "rally_noturno"
	if car:
		car.set_headlights(night)
	for bot in bots:
		bot.car.set_headlights(false)

func _position() -> int:
	var pos := 1
	for b in bots:
		if b.finish_time > 0.0 or b.progress > progress:
			pos += 1
	return pos

func _label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	ui.add_child(l)
	return l

func _small(text: String, pos: Vector2, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(150, 64)
	b.pressed.connect(action)
	ui.add_child(b)

func _touch(text: String, action: String, pos: Vector2) -> void:
	var t := TouchScreenButton.new() # suporta vários dedos
	var shape := RectangleShape2D.new()
	shape.size = Vector2(160, 160)
	t.shape = shape
	t.action = action
	t.position = pos
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.4)
	bg.size = shape.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.size = shape.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 36)
	bg.add_child(l)
	t.add_child(bg)
	bg.position = -shape.size / 2
	t.position = pos + shape.size / 2
	ui.add_child(t)

func _place(i: int) -> void:
	car.global_transform = track.path_transform(i, -2.15)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car._last_vel = Vector3.ZERO
	car.sleeping = false

func _physics_process(delta: float) -> void:
	if not racing:
		return
	countdown -= delta
	car.frozen_controls = countdown > 0
	car.steer_input = Input.get_axis("left", "right")
	if manual and Input.is_action_just_pressed("up"):
		car.shift(1)
	if manual and Input.is_action_just_pressed("down"):
		car.shift(-1)
	car.brake_input = Input.get_action_strength("brake")
	car.throttle = 0.0 if car.brake_input > 0 else (1.0 if auto_gas else Input.get_action_strength("gas"))
	car.handbrake = Input.is_action_pressed("hand") or countdown > 0
	if countdown <= 0:
		if time == 0.0:
			_say("Já!")
		time += delta
	var cars: Array = [car]
	for b in bots:
		cars.append(b.car)
	for b in bots:
		b.drive(delta, countdown > 0, cars)
		if b.finish_time == 0.0 and b.progress >= track.points.size() - 2:
			b.finish_time = time + b.penalty
	# avança só perto do ponto atual, para não permitir atalhos
	for i in range(progress + 1, mini(progress + 6, track.points.size())):
		if car.global_position.distance_to(track.points[i]) < 10.0:
			progress = i
	var text := str(ceili(countdown)) if countdown > 0 else ""
	for n in track.notes:
		var dist: float = (n[0] - progress) * Track.STEP
		if countdown <= 0 and dist >= 0 and dist < 60:
			text = "%s  (%d m)" % [n[1], int(dist)]
			if n[0] != spoken:
				spoken = n[0]
				_say(n[1])
			break
	note.text = text
	hud.text = "%s\n%d km/h   %dª marcha   %d rpm\nDano %d%%   Piso: %s" % [
		_fmt(time), int(car.speed_kmh()), car.gear, int(car.rpm), int(car.damage * 100), car.surface]
	hud.text += "\nPosição %d/%d" % [_position(), bots.size() + 1]
	if show_telemetry:
		hud.text += "\n" + car.telemetry
	if car.global_position.y < track.points[progress].y - 6.0:
		_place(progress)
		time += 5.0
	if progress >= track.points.size() - 2:
		_finish()

func _say(text: String) -> void:
	var voices := DisplayServer.tts_get_voices_for_language("pt")
	if voices.size() > 0 and sound.fx_vol > 0:
		DisplayServer.tts_speak(text, voices[0], int(sound.fx_vol * 100), 1.0, 1.25)

func _finish() -> void:
	racing = false
	sound.car = null
	car.throttle = 0.0
	car.brake_input = 0.0
	car.handbrake = true
	Input.action_release("gas")
	var best: float = records.get_value("tempo", _key(), 0.0)
	var record := best <= 0 or time < best
	if record:
		records.set_value("tempo", _key(), time)
		records.save(SAVE)
	var box := _panel("Chegada: " + _fmt(time) + ("\nNOVO RECORDE!" if record else "\nRecorde: " + _fmt(best)))
	var rows: Array = [[time, "Você"]]
	for b in bots:
		rows.append([b.finish_time if b.finish_time > 0.0 else INF, b.nick + " (" + b.style + ")"])
	rows.sort_custom(func(x, y): return x[0] < y[0])
	var table := Label.new()
	for i in rows.size():
		table.text += "%dº  %s  %s\n" % [i + 1, rows[i][1], _fmt(rows[i][0]) if rows[i][0] < INF else "em prova"]
	table.add_theme_font_size_override("font_size", 24)
	box.add_child(table)
	_button(box, "Correr de novo", _start.bind(car_index))
	_button(box, "Menu", _menu)

func _process(delta: float) -> void:
	if not car:
		return
	var b := car.global_transform.basis
	if cam_mode >= 2: # capô, para-choque e interna
		var eye: Vector3 = [Vector3(0, 1.05, -0.7), Vector3(0, 0.3, -2.1), Vector3(-0.34, 0.62, 0.3)][cam_mode - 2]
		camera.global_transform = Transform3D(b.orthonormalized(), car.global_transform * eye)
	else:
		var back := Vector3(b.z.x, 0, b.z.z).normalized()
		var target := car.global_position + back * (4.5 if cam_mode == 1 else 7.5) + Vector3(0, 2.0 if cam_mode == 1 else 3.2, 0)
		camera.global_position = camera.global_position.lerp(target, minf(delta * 6.0, 1.0))
		camera.look_at(car.global_position + Vector3(0, 0.8, 0))
	camera.near = 0.05
	camera.fov = 70.0 + minf(car.speed_kmh() * 0.08, 14.0)

func _fmt(t: float) -> String:
	return "%d:%05.2f" % [int(t / 60), fmod(t, 60.0)]
