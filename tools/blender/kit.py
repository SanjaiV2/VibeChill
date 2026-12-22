"""Petite boîte à outils : maillages lisses, couleurs par sommet, poids de squelette."""
import bpy, math
import numpy as np

def lin(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c) + (1.0,)

class Mesh:
    def __init__(s): s.v = []; s.f = []; s.c = []; s.w = []
    def add(s, verts, faces, color, weights):
        o = len(s.v); s.v += [tuple(map(float, p)) for p in verts]
        s.f += [tuple(i + o for i in f) for f in faces]
        for k, p in enumerate(verts):
            s.c.append(color(p, k) if callable(color) else color)
            s.w.append(weights(p) if callable(weights) else {weights: 1.0})

    def ellipsoid(s, c, r, color, weights, seg=24, rings=16, fn=None):
        vs, fs = [], []
        for i in range(rings + 1):
            t = math.pi * i / rings
            for j in range(seg):
                a = 2 * math.pi * j / seg
                p = np.array([math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)])
                q = p * r
                if fn is not None: q = fn(p, q)
                vs.append(np.array(c) + q)
        for i in range(rings):
            for j in range(seg):
                a, b = i * seg + j, i * seg + (j + 1) % seg
                fs.append((a, a + seg, b + seg, b))
        s.add(vs, fs, color, weights)

    def tube(s, pts, radii, color, weights, seg=14, up=(0, 1, 0), cap=True):
        """pts : centre des anneaux ; radii : (largeur, profondeur) de chaque anneau."""
        pts = [np.array(p, float) for p in pts]; n = len(pts); vs, fs = [], []
        for i, p in enumerate(pts):
            t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]; t /= np.linalg.norm(t)
            y = np.array(up, float); y -= t * y.dot(t); y /= np.linalg.norm(y); x = np.cross(y, t)
            rx, ry = radii[i] if hasattr(radii[i], '__len__') else (radii[i],) * 2
            for j in range(seg):
                a = 2 * math.pi * j / seg
                vs.append(p + x * math.cos(a) * rx + y * math.sin(a) * ry)
        for i in range(n - 1):
            for j in range(seg):
                a, b = i * seg + j, i * seg + (j + 1) % seg
                fs.append((a, b, b + seg, a + seg))
        if cap:
            vs += [pts[0], pts[-1]]; k = n * seg
            for j in range(seg):
                fs.append((k, (j + 1) % seg, j)); fs.append((k + 1, (n - 1) * seg + j, (n - 1) * seg + (j + 1) % seg))
        s.add(vs, fs, color, weights)

    def lock(s, p0, p1, p2, w, th, color, weights, up=(0, 1, 0), n=8, seg=8):
        """Une mèche de cheveux : courbe effilée."""
        p0, p1, p2 = (np.array(p, float) for p in (p0, p1, p2)); pts, rad = [], []
        for i in range(n + 1):
            t = i / n; pts.append((1-t)**2 * p0 + 2*t*(1-t) * p1 + t*t * p2)
            k = (min(1, .55 + t * 2)) * (1 - t ** 2.2) + .02
            rad.append((w * k, th * k))
        s.tube(pts, rad, color, weights, seg=seg, up=up)

    def build(s, name, armature=None):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); me.validate()
        at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        for i, c in enumerate(s.c): at.data[i].color = c
        me.color_attributes.active_color = at
        ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
        for p in me.polygons: p.use_smooth = True
        bpy.context.view_layer.objects.active = ob; ob.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
        mat = bpy.data.materials.get('vc') or bpy.data.materials.new('vc')
        mat.use_nodes = True; nt = mat.node_tree
        if not nt.nodes.get('VC'):
            nd = nt.nodes.new('ShaderNodeVertexColor'); nd.name = 'VC'; nd.layer_name = 'Col'
            nt.links.new(nd.outputs[0], next(x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED').inputs['Base Color'])
        me.materials.append(mat)
        if armature:
            for i, w in enumerate(s.w):
                for b, k in w.items():
                    if k > 0: (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([i], k, 'REPLACE')
            ob.parent = armature; ob.modifiers.new('Armature', 'ARMATURE').object = armature
        return ob

def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)

def armature(bones):
    """bones : [(nom, parent, tête, queue)]"""
    a = bpy.data.armatures.new('Rig'); ob = bpy.data.objects.new('Rig', a); bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob; bpy.ops.object.mode_set(mode='EDIT')
    for n, p, h, t in bones:
        b = a.edit_bones.new(n); b.head = h; b.tail = t
        if p: b.parent = a.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT'); return ob

def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_animations=False, export_yup=True,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_materials='EXPORT')

def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)
