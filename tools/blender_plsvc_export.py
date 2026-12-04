"""Export only selected, unparented PLSVC geometry as a GLB from Blender.

Set OUTPUT to a path on your computer, select your mesh object(s), and run this
script with runpy.run_path() from Blender's Python Console. See the guide.
"""
from pathlib import Path
import bpy

# Edit this before running. Output must be outside the repository's data folder.
OUTPUT = Path.home() / "Desktop" / "anatovue_plsvc.glb"
DESIGN_COLLECTION = "PLSVC - create your vessel here"


def export():
    selected = list(bpy.context.selected_objects)
    if not selected:
        raise RuntimeError("Select your new vessel object(s) first.")
    design = bpy.data.collections.get(DESIGN_COLLECTION)
    if design is None:
        raise RuntimeError("Run the PLSVC setup first, then put your new mesh in the design collection.")
    for obj in selected:
        if obj.type != "MESH" or obj not in design.objects.values():
            raise RuntimeError("Select only mesh objects directly in the PLSVC design collection: " + obj.name)
        if obj.parent is not None:
            raise RuntimeError("Unparent the selected object while keeping its transform: " + obj.name)
        if len(obj.data.polygons) == 0:
            raise RuntimeError("Empty mesh: " + obj.name)
    if OUTPUT.suffix.lower() != ".glb":
        raise RuntimeError("OUTPUT must end in .glb")
    if not OUTPUT.parent.is_dir():
        raise RuntimeError("Output folder does not exist: " + str(OUTPUT.parent))
    if OUTPUT.exists():
        raise RuntimeError("Output already exists; choose a new filename to avoid overwriting: " + str(OUTPUT))
    result = bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format="GLB", use_selection=True,
                                        export_apply=True, export_yup=True)
    if "FINISHED" not in result:
        raise RuntimeError("glTF export did not finish")
    print("Exported selected vessel(s) to " + str(OUTPUT))
    print("Keep the .blend file. This export is NOT automatically installed in AnatoVue.")


if __name__ == "__main__" or __name__ == "<run_path>":
    export()
