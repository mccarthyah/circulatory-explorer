"""Append pinned BodyParts3D IS-A ribs and costal cartilages to context GLBs.

Usage: python3 pipeline/build_thoracic_context.py /path/to/isa_BP3D_4.0_obj_99
Run after build.py and build_additional.py. Safe to rerun: existing thoracic
entries are replaced. All source files are checked before outputs are written.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import tempfile

import numpy as np
from bp3d_lib import Frame, GLB, load_obj, vertex_normals
from build import DATA, DETAILS, MATERIALS, simplify
from build_regions import read_glb, array

MANIFEST = Path(__file__).with_name("thoracic_context.json")


def build(source: Path) -> None:
    data_path = Path(DATA)
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    records = manifest["parts"]
    ids = {r["id"] for r in records}
    if len(ids) != 38 or len(records) != 38:
        raise ValueError("Expected 24 unique ribs and 14 costal cartilages")
    cat_path = data_path / "parts.json"
    catalogue = json.loads(cat_path.read_text(encoding="utf-8"))
    for entry in catalogue["parts"]:
        if entry["id"] in ids and not entry.get("thoracic_context"):
            raise ValueError(f"Conflicting catalogue ID {entry['id']}")
    base = [entry for entry in catalogue["parts"] if entry["id"] not in ids]
    frame = Frame(catalogue["centre_mm"])
    glbs = {}
    for suffix, _, _ in DETAILS:
        source_glb, blob = read_glb(data_path / f"context{suffix}.glb")
        output = GLB()
        col, rough, metal, alpha = MATERIALS["context"]
        output.add_material("context", col, rough, metal, alpha)
        for node in source_glb["nodes"]:
            if "mesh" not in node or node["name"] in ids:
                continue
            primitives = source_glb["meshes"][node["mesh"]]["primitives"]
            if len(primitives) != 1:
                raise ValueError(f"Unexpected context mesh: {node['name']}")
            prim = primitives[0]
            output.add_part(node["name"], array(source_glb, blob, prim["attributes"]["POSITION"]),
                            array(source_glb, blob, prim["attributes"]["NORMAL"]),
                            array(source_glb, blob, prim["indices"]), "context", node.get("extras"))
        glbs[suffix] = output

    added = []
    for record in records:
        fid = record["id"]
        path = source / f"{fid}.obj"
        if hashlib.sha256(path.read_bytes()).hexdigest() != record["sha256"]:
            raise ValueError(f"Source mesh checksum mismatch: {path}")
        verts, faces = load_obj(str(path))
        pos = frame.apply(verts).astype(np.float32)
        tris = {}
        for suffix, _, context_ratio in DETAILS:
            target = max(60, int(4500 * context_ratio))
            p, f = simplify(pos.astype(np.float64), faces, target / max(1, len(faces)))
            p = p.astype(np.float32)
            if not len(f):
                raise ValueError(f"Empty {fid} at {suffix or 'high'}")
            glbs[suffix].add_part(fid, p, vertex_normals(p.astype(np.float64), f), f, "context",
                                  {"fma": record["fma"], "name": record["name"], "group": "context"})
            tris[suffix] = len(f)
        lo, hi = pos.min(axis=0) - 0.002, pos.max(axis=0) + 0.002
        added.append({
            "id": fid, "fma": record["fma"], "name": record["name"], "group": "context",
            "material": "context", "circuit": "systemic", "coronary": False,
            "thoracic_context": True, "tris": tris[""], "tris_lod1": tris["_lod1"],
            "tris_lod2": tris["_lod2"], "verts": len(pos),
            "centre": [round(float(v), 3) for v in pos.mean(axis=0)],
            "min": [round(float(v), 4) for v in lo], "max": [round(float(v), 4) for v in hi],
            # IS-A source; do not claim PART-OF lineage.
            "lineage": [],
        })
    catalogue["parts"] = base + added
    catalogue["thoracic_context_source"] = "BodyParts3D 4.0 IS-A; see ATTRIBUTION.txt and pipeline/thoracic_context.json"
    with tempfile.TemporaryDirectory(dir=data_path) as temporary:
        staging = Path(temporary)
        for suffix, glb in glbs.items():
            glb.write(str(staging / f"context{suffix}.glb"))
        (staging / "parts.json").write_text(json.dumps(catalogue, indent=1) + "\n", encoding="utf-8")
        for suffix in glbs:
            (staging / f"context{suffix}.glb").replace(data_path / f"context{suffix}.glb")
        (staging / "parts.json").replace(cat_path)
    print(f"Added {len(added)} ribs and costal cartilages at three detail levels")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    build(parser.parse_args().source)
