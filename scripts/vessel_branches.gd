extends RefCounted
## Deliberately incomplete, curated proximal-to-distal concept relationships.
## Veins are followed away from the heart, opposite to the direction of flow.
## No edges are inferred from surface proximity or the PART-OF catalogue.

const PATH := "res://data/vessel_branches.json"
var nodes: Dictionary = {}

func _init() -> void:
	if not FileAccess.file_exists(PATH):
		push_error("Missing vessel branch map")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("nodes") is Dictionary:
		push_error("Invalid vessel branch map")
		return
	nodes = parsed["nodes"]


func descendants(part: Dictionary, by_id: Dictionary) -> Array:
	var group := String(part.get("group", ""))
	var root := String(part.get("fma", ""))
	if group not in ["artery", "vein"] or not nodes.has(root) or nodes[root].get("group", "") != group or nodes[root].get("name", "") != part.get("name", ""):
		return []
	var visited := {root: true}
	var stack: Array = nodes[root].get("children", []).duplicate()
	while not stack.is_empty():
		var key := String(stack.pop_back())
		if visited.has(key) or not nodes.has(key) or nodes[key].get("group", "") != group:
			continue
		visited[key] = true
		stack.append_array(nodes[key].get("children", []))
	visited.erase(root)
	var result: Array = []
	# Match exact FMA, vessel group and canonical name. This prevents unrelated
	# or differently labelled catalogue entries from being swept into a branch.
	# All fragments of a descendant concept are included, including unloaded
	# supplemental meshes; the selected root itself is handled separately.
	for id in by_id:
		var entry: Dictionary = by_id[id]
		var fma := String(entry.get("fma", ""))
		if visited.has(fma) and String(entry.get("group", "")) == group and String(entry.get("name", "")) == String(nodes[fma].get("name", "")):
			result.append(String(id))
	result.sort()
	return result
