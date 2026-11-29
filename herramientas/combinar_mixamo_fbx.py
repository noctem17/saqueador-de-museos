"""Junta un personaje de Mixamo que llega en varios FBX (uno trae el modelo con su
animación, los otros solo animaciones) en un solo .glb, listo para rigear_mixamo.py.

- Toma el modelo (el FBX que trae mallas) y le pasa las animaciones de los demás
  (mismo esqueleto de Mixamo, mismos nombres de huesos).
- Lo deja de 1 m de alto (rigear_mixamo.py lo escala a su altura) y baja las
  texturas a 1024 px.
- Guarda aportes/modelos/<nombre>_mixamo.glb.

Uso:  blender -b --factory-startup --python herramientas/combinar_mixamo_fbx.py -- curandero
      (o zombie, o "todos")
"""
import os
import sys

import bpy
from mathutils import Vector

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = os.path.join(RAIZ, "aportes", "modelos")

# nombre: (carpeta, archivo con el modelo, {nombre de la animación: archivo})
PERSONAJES = {
    "curandero": ("enemigo que suelta vida para curarse", "caida al piso.fbx", {
        # Ojo: los nombres de estos dos archivos vienen cruzados ("Running" es la
        # voltereta y "voltereta tactica" es la carrera).
        "caida": "caida al piso.fbx", "run": "voltereta tactica.fbx", "voltereta": "Running.fbx",
    }),
    "zombie": ("zombie para juego", "Zombie Running.fbx", {
        "run": "Zombie Running.fbx", "punch": "Zombie Punching.fbx", "scream": "Zombie Scream.fbx",
    }),
}


def combinar(nombre: str) -> None:
    carpeta, con_modelo, anims = PERSONAJES[nombre]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    acciones = {}
    principal = None
    # Primero el modelo; su acción es la de su propio archivo.
    for anim, archivo in sorted(anims.items(), key=lambda kv: kv[1] != con_modelo):
        antes = set(bpy.data.objects)
        acciones_antes = set(bpy.data.actions)
        bpy.ops.import_scene.fbx(filepath=os.path.join(M, carpeta, archivo))
        nuevos = set(bpy.data.objects) - antes
        accion = next(iter(set(bpy.data.actions) - acciones_antes), None)
        if accion is None:   # Mismo archivo que una anterior: reusa su acción.
            accion = acciones.get(next(k for k, v in anims.items() if v == archivo and k in acciones))
        arm = next(o for o in nuevos if o.type == "ARMATURE")
        if principal is None:
            principal = arm
        else:
            for o in nuevos:
                bpy.data.objects.remove(o)
        if accion is not None:
            accion.name = anim
            accion.use_fake_user = True
            acciones[anim] = accion
    principal.animation_data_create()
    principal.animation_data.action = None
    # A 1 m de alto (en reposo).
    zs = []
    for o in bpy.data.objects:
        if o.type == "MESH":
            zs += [(o.matrix_world @ v.co).z for v in o.data.vertices]
    alto = max(zs) - min(zs)
    principal.scale = principal.scale / alto
    for im in bpy.data.images:
        if im.size[0] > 1024:
            im.scale(1024, 1024)
    salida = os.path.join(M, nombre + "_mixamo.glb")
    bpy.ops.export_scene.gltf(filepath=salida, export_format="GLB", export_animation_mode="ACTIONS",
                              export_anim_single_armature=True, export_reset_pose_bones=True, export_yup=True)
    print("LISTO", salida, "alto original", round(alto, 2), "acciones", sorted(acciones))


if __name__ == "__main__":
    pedido = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "todos"
    for n in (PERSONAJES if pedido == "todos" else [pedido]):
        combinar(n)
