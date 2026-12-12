extends SceneTree
## Run from an isolated exported PCK, never the source checkout.
const MODEL := preload("res://scripts/anatomy_model.gd")
const BRANCHES := preload("res://scripts/vessel_branches.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# The test must exercise the exported remap, not a source-tree .glb.
	var path := "res://data/circulatory_lod2.glb"
	check(not FileAccess.file_exists(path), "test pack must not contain the raw GLB")
	check(ResourceLoader.exists(path), "exported scene remap is available")
	var model = MODEL.new()
	root.add_child(model)
	var loaded: bool = model.load_anatomy(0, "all")
	check(loaded, "full anatomy loads from exported pack")
	if loaded:
		check(model.parts.size() == 1133 and model.by_id["FJ2655"].node != null, "catalogue and coronary sinus load")
		for level in [0, 1, 2]:
			check(model.reload(level), "exported anatomy LOD loads")
			check(model.set_context_visible(true), "exported body context loads")
			for id in ["FJ3228", "FJ3334", "FJ3239", "FJ3333"]:
				check(model.by_id.has(id) and model.by_id[id].node != null and model.by_id[id].node.is_visible_in_tree(), "exported rib or cartilage visible " + id)
		var branches = BRANCHES.new()
		var arm: Array = branches.descendants(model.by_id["FJ3479"], model.by_id)
		check(arm.has("FJ2216") and arm.has("FJ2242") and not arm.has("FJ2268"), "exported branch map resolves correct vessels")
		check(model.set_extended_visible(true), "additional vessels load")
		check(model.set_z_organs_visible(true), "comparison organs load")
		check(model.set_hra_heart_visible(true), "comparison heart loads")
	model.free()
	for region in ["torso", "lower", "head", "heart", "cardiac"]:
		model = MODEL.new()
		root.add_child(model)
		loaded = model.load_anatomy(0, region)
		check(loaded and not model.parts.is_empty(), "regional anatomy loads: " + region)
		if loaded:
			check(model.set_extended_visible(true), "regional vessels load: " + region)
			check(model.set_context_visible(true) and model.is_context_visible(), "regional body context loads: " + region)
			check(model.parts_matching("stomach").size() > 0, "regional context organs available: " + region)
			check(model.by_id.has("FJ3228") and model.by_id["FJ3228"].node.is_visible_in_tree(), "regional ribs available: " + region)
			check(model.set_z_organs_visible(true) and model.z_organs_root.visible, "regional comparison organs load: " + region)
			check(model.set_hra_heart_visible(true) and model.hra_heart_root.visible, "regional comparison heart loads: " + region)
		model.free()
	if failures == 0:
		print("PASS: exported pack loads anatomy and comparison layers")
	quit(1 if failures else 0)
