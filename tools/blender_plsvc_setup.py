"""Create reference collections for a PLSVC model in an empty Blender scene.

From Blender's Python Console, run:
    import runpy; runpy.run_path(r'C:\\path\\to\\circulatory-explorer\\tools\\blender_plsvc_setup.py')
Reference meshes remain in their original glTF coordinate frame. No variant mesh
is generated, and the imported geometry is for reference only.
"""
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parent.parent
ASSETS = (
    ("Vessels and heart", "circulatory_lod2.glb"),
    ("Additional heart and vessels", "additional_circulatory_lod2.glb"),
    ("Optional vessel detail", "extended_circulatory_lod2.glb"),
    ("Body context", "context_lod2.glb"),
)
TOP = "AnatoVue reference (do not move)"
NEW = "PLSVC - create your vessel here"


def setup():
    if bpy.data.collections.get(TOP) or bpy.data.collections.get(NEW):
        raise RuntimeError("Setup already ran in this file. Start a new Blender file instead of importing twice.")
    for _, file in ASSETS:
        if not (ROOT / "data" / file).is_file():
            raise FileNotFoundError(ROOT / "data" / file)
    refs = bpy.data.collections.new(TOP)
    bpy.context.scene.collection.children.link(refs)
    imported = {}
    for title, file in ASSETS:
        collection = bpy.data.collections.new("Reference - " + title)
        refs.children.link(collection)
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(ROOT / "data" / file))
        objects = set(bpy.data.objects) - before
        if not objects:
            raise RuntimeError("No objects imported from " + file)
        for obj in objects:
            imported[obj.name] = obj
            for previous in list(obj.users_collection):
                previous.objects.unlink(obj)
            collection.objects.link(obj)
            obj.hide_select = True
    # This configuration has no left brachiocephalic bridging vein.
    if "FJ3482" not in imported:
        raise RuntimeError("Bridging vein FJ3482 was not imported; do not assume it is hidden.")
    imported["FJ3482"].hide_set(True)
    design = bpy.data.collections.new(NEW)
    bpy.context.scene.collection.children.link(design)
    bpy.ops.object.select_all(action="DESELECT")
    print("PLSVC setup complete. The bridging vein FJ3482 is hidden. Reference objects are selection-locked.")
    print("Create your PLSVC in the new collection; save a .blend and follow docs/PLSVC_BLENDER.md.")


if __name__ == "__main__" or __name__ == "<run_path>":
    setup()
