"""Oscurece la piel (y el pelo) en las texturas de Polo. Polo se pensó negro y los
modelos llegaron con la piel clara.

- La piel se reconoce por el color: tirando a rojo/naranja y bastante saturada (la
  ropa de Polo es gris o negra). Esos píxeles se pasan al tono pedido conservando
  sus luces y sombras.
- El pelo no se puede reconocer por el color (es gris, como la ropa): se usa la
  parte de la textura que corresponde a la cabeza del modelo (ver mascara_cabeza)
  y ahí se oscurece lo que no es piel.

Lo usa herramientas/rigear_mixamo.py para el cuerpo de Polo. También sirve suelto,
para las texturas de las manos en primera persona (las cambia en el mismo archivo;
el original queda en git):

  blender -b --factory-startup --python herramientas/piel.py -- modelos/vista_brazos_manga.png modelos/vista_mariposa_0.png
"""
import os
import sys
import tempfile

import bpy
import numpy as np

# Café oscuro. Valores de 0 a 1 en el color de la imagen (sRGB).
TONO = (0.26, 0.16, 0.105)


def _sin_correccion() -> None:
    # Sin esto Blender guarda las imágenes con su corrección de color (AgX) y
    # aclara todo lo demás.
    bpy.context.scene.view_settings.view_transform = "Standard"
    bpy.context.scene.view_settings.look = "None"


def leer(img) -> np.ndarray:
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(-1, 4)


def oscurecer_piel(px: np.ndarray, color=TONO, sat_min: float = 0.12, brillo_max: float = 1.8) -> np.ndarray:
    """Cambia la piel de px (N x 4) al color dado. Devuelve el peso de piel (0 a 1).
    sat_min: desde qué saturación se toma como piel (más bajo = también la piel
    pálida o rosada, pero con riesgo de tocar grises cálidos)."""
    r, g, b = px[:, 0], px[:, 1], px[:, 2]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = (mx - mn) / np.maximum(mx, 1e-5)
    # Piel (y labios): tirando a rojo, bastante saturada y no muy oscura.
    es_piel = (r >= g) & (r > b * (1.15 if sat_min >= 0.1 else 1.06)) & (r > 0.25)
    peso = np.clip((sat - sat_min) / 0.15, 0.0, 1.0) * es_piel
    luz = 0.299 * r + 0.587 * g + 0.114 * b
    media = float(np.median(luz[peso > 0.9])) if np.any(peso > 0.9) else 0.6
    escala = np.clip(luz / max(media, 1e-3), 0.0, brillo_max)
    for c in range(3):
        px[:, c] = px[:, c] * (1.0 - peso) + color[c] * escala * peso
    return peso


def oscurecer_pelo(px: np.ndarray, cabeza: np.ndarray, peso_piel: np.ndarray, factor: float = 0.3) -> None:
    """En la zona de la cabeza, lo que no es piel ni muy claro (ojos, dientes) es
    pelo o cejas: se oscurece."""
    luz = 0.299 * px[:, 0] + 0.587 * px[:, 1] + 0.114 * px[:, 2]
    pelo = cabeza * (1.0 - np.clip(peso_piel * 2.0, 0.0, 1.0)) * (luz < 0.55)
    mult = 1.0 - (1.0 - factor) * pelo
    for c in range(3):
        px[:, c] *= mult


def mascara_cabeza(malla, w: int, h: int, grupo: str = "Head") -> np.ndarray:
    """1 donde la textura pinta caras de la malla que dependen sobre todo del hueso
    de la cabeza (pelo, cara, orejas); 0 en el resto."""
    vg = next((g for g in malla.vertex_groups if g.name.endswith(grupo)), None)
    mascara = np.zeros((h, w), dtype=np.float32)
    if vg is None:
        return mascara.ravel()
    i = vg.index
    peso = np.zeros(len(malla.data.vertices), dtype=np.float32)
    for v in malla.data.vertices:
        for ge in v.groups:
            if ge.group == i:
                peso[v.index] = ge.weight
    uv = malla.data.uv_layers.active.data
    for pol in malla.data.polygons:
        if min(peso[v] for v in pol.vertices) < 0.5:
            continue
        pts = [(uv[k].uv[0] * w, uv[k].uv[1] * h) for k in pol.loop_indices]
        for t in range(1, len(pts) - 1):
            _triangulo(mascara, pts[0], pts[t], pts[t + 1])
    return mascara.ravel()


def _triangulo(m: np.ndarray, a, b, c) -> None:
    h, w = m.shape
    x0, x1 = int(max(min(a[0], b[0], c[0]) - 1, 0)), int(min(max(a[0], b[0], c[0]) + 2, w))
    y0, y1 = int(max(min(a[1], b[1], c[1]) - 1, 0)), int(min(max(a[1], b[1], c[1]) + 2, h))
    if x0 >= x1 or y0 >= y1:
        return
    xs, ys = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
    d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(d) < 1e-9:
        return
    l1 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / d
    l2 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / d
    l3 = 1.0 - l1 - l2
    tol = -0.02   # Un poquito de borde para no dejar líneas claras en las costuras.
    dentro = (l1 >= tol) & (l2 >= tol) & (l3 >= tol)
    m[y0:y1, x0:x1][dentro] = 1.0


def guardar_en_modelo(img, px: np.ndarray) -> None:
    """Pone los píxeles nuevos en la imagen de forma que el exportador glTF los use
    (la imagen venía empaquetada en el .glb y si no exportaría la original)."""
    _sin_correccion()
    img.pixels.foreach_set(px.ravel())
    ruta = os.path.join(tempfile.gettempdir(), "piel_" + bpy.path.clean_name(img.name) + ".jpg")
    img.file_format = "JPEG"
    img.filepath_raw = ruta
    img.save()
    nueva = bpy.data.images.load(ruta)
    nueva.name = "piel_" + img.name
    img.user_remap(nueva)


def archivo(ruta: str, color=TONO) -> None:
    """Oscurece la piel de un archivo de imagen y lo sobrescribe. Estas texturas
    (manos en primera persona) traen partes de piel pálida o rosada: se toman con
    un umbral más bajo y sin dejar brillos muy claros."""
    _sin_correccion()
    img = bpy.data.images.load(os.path.abspath(ruta))
    px = leer(img)
    peso = oscurecer_piel(px, color, sat_min=0.04, brillo_max=1.3)
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = os.path.abspath(ruta)
    img.file_format = "PNG"
    img.save()
    print("piel oscurecida en", ruta, "pixeles", int((peso > 0.5).sum()))


if __name__ == "__main__":
    for r in sys.argv[sys.argv.index("--") + 1:]:
        archivo(r)
