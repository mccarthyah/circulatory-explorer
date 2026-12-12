"""Integration smoke test: run inside Blender with --background --python."""
import importlib.util
from pathlib import Path
import tempfile
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parent.parent

def module(name, path):
    spec = importlib.util.spec_from_file_location(name, str(path))
    obj = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(obj)
    return obj

setup = module('plsvc_setup', ROOT / 'tools/blender_plsvc_setup.py')
setup.setup()
for fid in ('FJ3482','FJ3485','FJ3486','FJ2655','FJ3645','FJ2924'):
    assert bpy.data.objects.get(fid), fid
    assert bpy.data.objects[fid].hide_select, fid
assert bpy.data.objects['FJ3482'].hide_get(), 'bridging vein hidden'
assert not bpy.data.objects['FJ3645'].hide_get(), 'right SVC remains visible'
try:
    setup.setup()
    raise AssertionError('duplicate setup must be refused')
except RuntimeError as exc:
    assert 'already ran' in str(exc)

design = bpy.data.collections[setup.NEW]
mesh = bpy.data.meshes.new('test mesh')
mesh.from_pydata([(0,0,0), (1,0,0), (0,1,0)], [], [(0,1,2)])
obj = bpy.data.objects.new('synthetic vessel', mesh)
design.objects.link(obj)
obj.location = Vector((3, -2, 45))
obj.rotation_euler = (0.1, 0.2, 0.3)
obj.scale = (2, 1, 0.5)
bpy.context.view_layer.update()
expected = [obj.matrix_world @ v.co for v in mesh.vertices]
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
export = module('plsvc_export', ROOT / 'tools/blender_plsvc_export.py')
with tempfile.TemporaryDirectory() as d:
    export.OUTPUT = Path(d) / 'vessel.glb'
    export.export()
    assert export.OUTPUT.is_file()
    try:
        export.export()
        raise AssertionError('overwrite must be refused')
    except RuntimeError as exc:
        assert 'already exists' in str(exc)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(export.OUTPUT))
    loaded = [o for o in set(bpy.data.objects) - before if o.type == 'MESH']
    assert len(loaded) == 1, 'export includes reference or omitted vessel'
    bpy.context.view_layer.update()
    actual = [loaded[0].matrix_world @ v.co for v in loaded[0].data.vertices]
    assert len(actual) == len(expected)
    for a in actual:
        assert min((a - e).length for e in expected) < 0.001, (a, expected)
print('PASS: Blender references, safety checks and transformed mesh round-trip')
