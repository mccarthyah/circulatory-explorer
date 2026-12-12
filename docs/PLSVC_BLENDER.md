# Model a persistent left superior vena cava in Blender

This example is **bilateral SVCs, no left brachiocephalic bridging vein, and
PLSVC draining to the coronary sinus**. It is an illustrative configuration,
not a patient-specific model, clinical reference, or automatic diagnosis. The
existing coronary sinus is not enlarged by this setup. Other PLSVC variants
exist; don't assume they all have this drainage or an absent bridging vein.

## Set up

1. Download or clone this repository at the branch containing this guide. Use
   Blender's **File → New → General**, then save a new `.blend` somewhere
   outside the repository, such as Documents. Delete the default cube if desired.
2. In Blender, open the **Scripting** workspace and its **Python Console**.
   Run the following, replacing the path with the actual file location on your
   computer (on Windows, keep the `r` before the quoted path):

   ```python
   import runpy; runpy.run_path(r'C:\Users\YourName\Documents\GitHub\circulatory-explorer\tools\blender_plsvc_setup.py')
   ```

3. The script imports four Performance GLBs from `data` into locked reference
   collections and creates an empty `PLSVC - create your vessel here` collection.
   It hides reference object `FJ3482` (left brachiocephalic bridging vein) in
   the Blender viewport. It does **not** change the source files or AnatoVue.
   If the script reports an error, start a new Blender file before trying again.
4. In the Outliner, look for these object names (clear the filter when done):

   | Object | Landmark |
   |---|---|
   | `FJ3485` | Left internal jugular vein |
   | `FJ3486` | Left subclavian vein |
   | `FJ2655` | Coronary sinus |
   | `FJ3645` | Right SVC — keep present |
   | `FJ2924` | Left pulmonary artery |
   | `FJ3482` | Left brachiocephalic vein — hidden for this variant |

   Collapse or hide reference collections in the Outliner to reduce clutter. The
   glTF files are imported in the same body-centred frame: **don't move, rotate,
   scale, or apply transforms to their objects or parents**. The file coordinates
   use one unit per centimetre; Blender converts glTF's Y-up orientation to its
   Z-up convention on import. Don't change scene unit scale while working.

## Create the vessel

Create your own object in the PLSVC collection. A curve with bevel can be useful:
set a path from the left jugular/subclavian junction down the left mediastinum,
anterior to the left hilum, to the coronary sinus. Consult anatomical images and
references; exact position and size vary. The existing body is an approximate
educational model, not patient-specific imaging. If using patient data, remove
identifying information and ensure you have permission before sharing.

Save often. Convert your finished curve to a **mesh** (Object → Convert → Mesh),
then move that mesh to the design collection with **M**. Use a distinct name such
as `PLSVC`. Keep it unparented (Object → Parent → Clear and Keep Transformation
if necessary). Retain a copy of your curve if you want to edit it later.

## Export your vessel for handoff

1. Save the `.blend` first. Select only your new, unparented mesh object(s) in
   the design collection; don't select references.
2. In Blender's Text Editor, open `tools/blender_plsvc_export.py`. Set `OUTPUT`
   to a **new** `.glb` path on your computer (the default is your Desktop).
   Run the script using **Run Script**. It refuses to overwrite an existing file.
   Export uses the glTF Y-up conversion and selected meshes only.
3. **Check alignment:** import the exported GLB into a separate fresh Blender
   scene alongside the reference GLBs and visually compare its position and size
   to your saved `.blend`. The script does not validate clinical anatomy.

The GLB is a **handoff**, not an automatic app import: the app currently has no
custom-variant loader or toggle. Once the model is ready, provide the exported
GLB (and, if possible, the `.blend` and the intended license) so it can be
validated, converted to app detail levels, added as a selectable optional
variant, and tested. The app-side option must hide `FJ3482` only while that
configuration is enabled, and restore the user's prior visibility when disabled.
Do not overwrite the shipped GLBs or `data/parts.json` by hand.

## Sources and redistribution

The reference meshes are derived from BodyParts3D. Their license notices and
source information are in `ATTRIBUTION.txt`. Do not assume a model made using
reference data is free of attribution or share-alike obligations; review the
notices and the provenance/license of any other material before redistribution.
The left SVC commonly joins the coronary sinus; examples and anatomical variation:
https://www.eurorad.org/case/18082
