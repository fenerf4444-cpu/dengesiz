"""Mesh/material helpers for building Dengesiz props with bpy (Blender as a Python module)."""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(ROOT, "game", "assets", "textures")
OUT = os.path.join(ROOT, "game", "assets", "models")
os.makedirs(OUT, exist_ok=True)

_mat_cache = {}
_img_cache = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mat_cache.clear()
    _img_cache.clear()


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)


def img(name, non_color=False):
    key = (name, non_color)
    if key in _img_cache:
        return _img_cache[key]
    p = os.path.join(TEX, name + ".png")
    im = bpy.data.images.load(p, check_existing=True)
    if non_color:
        im.colorspace_settings.name = "Non-Color"
    _img_cache[key] = im
    return im


def mat(name, color=(0.8, 0.8, 0.8), rough=0.5, metal=0.0, tex=None, normal=None, normal_strength=1.0,
        alpha=1.0, emission=None, coat=0.0):
    """Principled material; tex/normal are texture names in assets/textures."""
    if name in _mat_cache:
        return _mat_cache[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if coat > 0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
    if tex:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img(tex)
        nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
        if tex.startswith("perforated") or tex in ("pennant", "sticker_logo", "sticker_kirilir", "tally"):
            nt.links.new(t.outputs["Alpha"], bsdf.inputs["Alpha"])
    if normal:
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = img(normal, non_color=True)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = normal_strength
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.0
    _mat_cache[name] = m
    return m


def srgb(hexstr):
    h = hexstr.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)


# ------------------------------------------------------------------ mesh builders
def _new_obj(name, bm, mats):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def lathe(name, profile, mats, segments=48, closed=False, smooth=True, angle_offset=0.0):
    """profile: list of (r, z, mat_index[, 'p'] ) going around. 'p' marks planar-UV segment (caps).
    Faces between point i and i+1 take point i's material. UV: u = angle, v = arc length within run."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    n = len(profile)
    rings = []
    for (r, z, *_rest) in profile:
        ring = []
        for s in range(segments):
            a = s / segments * math.tau + angle_offset
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    # arc-length v per material run
    vcoord = [0.0] * n
    run_start = 0
    seglen = [math.hypot(profile[i + 1][0] - profile[i][0], profile[i + 1][1] - profile[i][1]) for i in range(n - 1)]
    i = 0
    while i < n - 1:
        j = i
        while j + 1 < n - 1 and profile[j + 1][2] == profile[i][2]:
            j += 1
        total = sum(seglen[i:j + 1]) or 1.0
        acc = 0.0
        for k in range(i, j + 1):
            vcoord[k] = acc / total
            acc += seglen[k]
        i = j + 1
    rmax = max(p[0] for p in profile) or 1.0
    last = n if closed else n - 1
    for i in range(last):
        i2 = (i + 1) % n
        mi = profile[i][2]
        planar = len(profile[i]) > 3 and profile[i][3] == "p"
        v0 = vcoord[i]
        v1 = vcoord[i + 1] if (i + 1 < n - 1 and profile[i + 1][2] == mi) else 1.0
        for s in range(segments):
            s2 = (s + 1) % segments
            vs = [rings[i][s], rings[i][s2], rings[i2][s2], rings[i2][s]]
            if vs[0] is vs[3] or len({id(v) for v in vs}) < 3:
                continue
            try:
                f = bm.faces.new(vs)
            except ValueError:
                continue
            f.material_index = mi
            f.smooth = smooth
            uu = [s / segments, (s + 1) / segments, (s + 1) / segments, s / segments]
            vv = [v0, v0, v1, v1]
            for li, loop in enumerate(f.loops):
                if planar:
                    co = loop.vert.co
                    loop[uv].uv = (co.x / rmax * 0.5 + 0.5, co.y / rmax * 0.5 + 0.5)
                else:
                    loop[uv].uv = (uu[li], vv[li])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _new_obj(name, bm, mats)


def box(name, size, mats_by_face, center=(0, 0, 0), bevel=0.004, segments=3, rotate_uv=None):
    """size=(x,y,z). mats_by_face: dict with keys '+x','-x','+y','-y','+z','-z' -> material (or 'all').
    Each face gets full 0..1 UV."""
    sx, sy, sz = size
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(center), verts=bm.verts)
    keys = ["+x", "-x", "+y", "-y", "+z", "-z"]
    allm = mats_by_face.get("all")
    mlist = []
    for k in keys:
        m = mats_by_face.get(k, allm)
        if m not in mlist:
            mlist.append(m)
    for f in bm.faces:
        nrm = f.normal
        ax = max(range(3), key=lambda a: abs(nrm[a]))
        key = ("+" if nrm[ax] > 0 else "-") + "xyz"[ax]
        f.material_index = mlist.index(mats_by_face.get(key, allm))
        # face-local axes for UV
        if ax == 2:
            ua, va, uflip, vflip = 0, 1, (nrm[2] < 0), False
        elif ax == 1:
            ua, va, uflip, vflip = 0, 2, (nrm[1] > 0), False
        else:
            ua, va, uflip, vflip = 1, 2, (nrm[0] < 0), False
        ext = (sx, sy, sz)
        for loop in f.loops:
            co = loop.vert.co - Vector(center)
            u = co[ua] / ext[ua] + 0.5
            v = co[va] / ext[va] + 0.5
            if uflip:
                u = 1 - u
            if rotate_uv and key in rotate_uv:
                u, v = v, 1 - u
            loop[uv].uv = (u, v)
    ob = _new_obj(name, bm, mlist)
    if bevel > 0:
        add_bevel(ob, bevel, segments)
    return ob


def add_bevel(ob, width, segments=3):
    md = ob.modifiers.new("Bevel", "BEVEL")
    md.width = width
    md.segments = segments
    md.limit_method = "ANGLE"
    md.angle_limit = math.radians(40)
    md.harden_normals = False
    for p in ob.data.polygons:
        p.use_smooth = True
    sm = ob.modifiers.new("WN", "WEIGHTED_NORMAL")
    sm.keep_sharp = True
    return md


def extrude_outline(name, pts, height, mat_top, mat_side=None, z0=0.0, bevel=0.003):
    """2D outline (x,y) list CCW -> prism with planar UV on caps."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    vs = [bm.verts.new((x, y, z0)) for x, y in pts]
    f = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    top_verts = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=Vector((0, 0, height)), verts=top_verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    minx, maxx, miny, maxy = min(xs), max(xs), min(ys), max(ys)
    mats = [mat_top] + ([mat_side] if mat_side and mat_side is not mat_top else [])
    for face in bm.faces:
        is_cap = abs(face.normal.z) > 0.9
        face.material_index = 0 if (is_cap or len(mats) == 1) else 1
        for loop in face.loops:
            co = loop.vert.co
            if is_cap:
                loop[uv].uv = ((co.x - minx) / (maxx - minx), (co.y - miny) / (maxy - miny))
            else:
                loop[uv].uv = ((co.x - minx + co.y - miny) / (maxx - minx + maxy - miny), (co.z - z0) / height)
    bmesh.ops.triangulate(bm, faces=[fc for fc in bm.faces if len(fc.verts) > 4])
    ob = _new_obj(name, bm, mats)
    if bevel:
        add_bevel(ob, bevel, 3)
    return ob


def sphere(name, r, m, center=(0, 0, 0), scale=(1, 1, 1), segments=40, rings=20):
    prof = []
    for i in range(rings + 1):
        a = -math.pi / 2 + i / rings * math.pi
        prof.append((r * math.cos(a), r * math.sin(a), 0))
    prof[0] = (0.0, -r, 0)
    prof[-1] = (0.0, r, 0)
    ob = lathe(name, prof, [m], segments)
    ob.scale = scale
    ob.location = center
    return ob


def torus(name, R, r, m, segments=40, tube=16, center=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), arc=None):
    prof = [(R + r * math.cos(a), r * math.sin(a), 0) for a in [i / tube * math.tau for i in range(tube)]]
    ob = lathe(name, prof, [m], segments, closed=True)
    ob.location = center
    ob.rotation_euler = rot
    ob.scale = scale
    return ob


def cyl(name, r, h, mats, center=(0, 0, 0), segments=32, bevel=0.0, rot=(0, 0, 0)):
    """capped cylinder along +Z from z=0..h with optional rounded edge. mats: [cap, side]"""
    b = min(bevel, r * 0.5, h * 0.5)
    cap, side = 0, (1 if len(mats) > 1 else 0)
    if b > 0:
        prof = [(0, 0, cap, "p"), (r - b, 0, side)]
        for i in range(1, 4):
            a = -math.pi / 2 + i / 4 * math.pi / 2
            prof.append((r - b + b * math.cos(a), b + b * math.sin(a), side))
        prof.append((r, h - b, side))
        for i in range(1, 4):
            a = i / 4 * math.pi / 2
            prof.append((r - b + b * math.cos(a), h - b + b * math.sin(a), side))
        prof.append((r - b, h, cap, "p"))
        prof.append((0, h, cap, "p"))
    else:
        prof = [(0, 0, cap, "p"), (r, 0, side), (r, h, cap, "p"), (0, h, cap, "p")]
    ob = lathe(name, prof, mats, segments)
    ob.location = center
    ob.rotation_euler = rot
    return ob


def join(name, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for md in o.modifiers:
            pass
    # apply transforms & modifiers per object before join
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(objs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob


def bake_ao(ob, strength=0.72, samples=24):
    """Cycles ambient occlusion -> vertex colors (COLOR_0). Hollow parts, crevices, seams get darker."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.device = "CPU"
    if scene.world is None:
        scene.world = bpy.data.worlds.new("W")
    dims = max(ob.dimensions)
    scene.world.light_settings.distance = max(0.012, min(0.08, dims * 0.35))
    me = ob.data
    attr = me.color_attributes.new("AO", "BYTE_COLOR", "CORNER")
    me.color_attributes.active_color = attr
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    for d in attr.data:
        v = d.color[0]
        nv = 1.0 - strength * (1.0 - v) ** 1.2
        d.color = (nv, nv, nv, 1.0)


def _origin_to_center(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    for md in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")


def export(name, objs, separate=None, ao=True):
    """separate: dict node_name -> object kept as its own glTF node (e.g. wheels that spin)."""
    ob = join(name, objs)
    if ao:
        bake_ao(ob)
    seps = []
    for sname, so in (separate or {}).items():
        if isinstance(so, (list, tuple)):
            so = join(sname, list(so))
        _origin_to_center(so)
        so.name = sname
        if ao:
            bake_ao(so)
        seps.append(so)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    for so in seps:
        so.select_set(True)
    # .gltf + .bin; dokular gömülmez, ortak assets/textures klasörüne başvurur (paket küçülür, kopya yok)
    path = os.path.join(OUT, name.lower() + ".gltf")
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLTF_SEPARATE", export_texture_dir="../textures",
                              export_keep_originals=True, export_apply=True,
                              export_yup=True, export_image_format="AUTO", export_materials="EXPORT",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    dims = tuple(ob.dimensions)
    clear_scene()
    return path, dims
