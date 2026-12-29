extends SceneTree

const TrackScript = preload("res://track.gd")
const CarVisualScript = preload("res://car_visual.gd")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var failures: Array[String] = []
	var holder := Node3D.new()
	root.add_child(holder)

	for map_info in TrackScript.MAP_CATALOG:
		var track = TrackScript.new()
		track.map_id = str(map_info["id"])
		holder.add_child(track)
		if track.points.size() < 100:
			failures.append("%s: percurso curto ou vazio" % map_info["id"])
		if track.points.size() != track.surfaces.size():
			failures.append("%s: quantidade de superfícies incompatível" % map_info["id"])
		if track.points.size() != track.widths.size():
			failures.append("%s: quantidade de larguras incompatível" % map_info["id"])
		if track.get_node_or_null("ProceduralTerrain") == null:
			failures.append("%s: terreno procedural não foi criado" % map_info["id"])
		if track.get_node_or_null("RoadShoulders") == null:
			failures.append("%s: acostamentos não foram criados" % map_info["id"])
		var grid = track.grid_transform(0)
		if absf(grid.origin.y - 0.89) > 0.01:
			failures.append("%s: altura do grid de largada incorreta" % map_info["id"])
		holder.remove_child(track)
		track.free()
		await process_frame

	var visual = CarVisualScript.new()
	holder.add_child(visual)
	visual.build(0, StandardMaterial3D.new())
	var meshes = visual.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		failures.append("Hatch: nenhuma malha visual foi carregada de hatch.glb")

	holder.queue_free()
	await process_frame
	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
		quit(1)
		return
	print("RALLY SMOKE TEST: 6 mapas, terreno, estrada, grid e modelo hatch carregados.")
	quit(0)
