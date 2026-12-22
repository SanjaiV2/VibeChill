"""Maisons, échoppes, torii, lanternes, objets. Un seul fichier props.glb + props.json (collisions, lampes)."""
import sys, os, math, json, glob
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, bpy
from kit import lin, reset
OUT = os.path.join(os.path.dirname(__file__), '../../assets/models')
FONT = None
# Motifs dessinés par le shader
TILE, PLANKV, PLANKH, STONE, SHOJI, TINT, LEAF, STRAW = 1, 2, 3, 4, 5, 6, 7, 8
# Lumières : 1 fenêtre, 2 lanterne, 3 machine, 4 lanterne rouge
WOOD, WOOD2, DARK, CREAM, PLAST = '#8a5a3b', '#a9764c', '#4b3026', '#f1e4c8', '#e6d3ae'
STN, STN2, WHITE, RED, PAPER = '#a9a69c', '#8d8b84', '#f8f5ec', '#c8432f', '#ffe9b8'
META = {}; ALL = []

def fresh():
    META.clear(); ALL.clear()

def rot(r):
    a, b, c = (math.radians(x) for x in r)
    X = np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); Y = np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]); Z = np.array([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]])
    return Z @ Y @ X

class P:
    def __init__(s, name, boxes=None, lamps=None, **kw):
        s.n = name; s.v = []; s.f = []; s.c = []; s.u = []; s.sm = []
        META[name] = dict(boxes=boxes or [], lamps=lamps or [], **kw); ALL.append(s)
    def poly(s, vs, fs, col, pat=0, glow=0, smooth=False):
        c = lin(col) if isinstance(col, str) else col
        for f in fs:                                   # sommets séparés : arêtes franches, sauf formes rondes
            o = len(s.v); s.v += [tuple(map(float, vs[i])) for i in f]; s.f.append(tuple(range(o, o + len(f)))); s.sm.append(smooth)
            for i in f: s.c.append(c); s.u.append(((pat + .5) / 16, (glow + .5) / 16))
        return s
    def box(s, c, d, col, pat=0, glow=0, r=None, taper=1.0):
        h = np.array(d) / 2; M = rot(r) if r else np.eye(3)
        q = [np.array([x*(taper if z > 0 else 1), y*(taper if z > 0 else 1), z]) * h for z in (-1, 1) for x, y in ((-1,-1),(1,-1),(1,1),(-1,1))]
        return s.poly([np.array(c) + M @ p for p in q], [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)], col, pat, glow)
    def cyl(s, c, r, h, col, pat=0, glow=0, r2=None, seg=12, rt=None, smooth=True):
        """c : centre de la base ; axe z avant rotation"""
        r2 = r if r2 is None else r2; M = rot(rt) if rt else np.eye(3); vs = []
        for z, rr in ((0, r), (h, r2)): vs += [np.array(c) + M @ np.array([math.cos(2*math.pi*j/seg)*rr, math.sin(2*math.pi*j/seg)*rr, z]) for j in range(seg)]
        s.poly(vs, [(j, (j+1) % seg, seg+(j+1) % seg, seg+j) for j in range(seg)], col, pat, glow, smooth)
        return s.poly(vs, [tuple(range(seg))[::-1], tuple(range(seg, 2*seg))], col, pat, glow)
    def ball(s, c, r, col, pat=0, glow=0, seg=14, rings=9):
        r = np.array(r if hasattr(r, '__len__') else (r,)*3, float); vs = []
        for i in range(rings+1):
            t = math.pi*i/rings; vs += [np.array(c) + r*np.array([math.sin(t)*math.cos(2*math.pi*j/seg), math.sin(t)*math.sin(2*math.pi*j/seg), math.cos(t)]) for j in range(seg)]
        fs = []
        for i in range(rings):
            for j in range(seg):
                a, b = i*seg+j, i*seg+(j+1) % seg; f = [a, a+seg, b+seg, b]
                fs.append(tuple(f[:3]) if i == rings-1 else (a, a+seg, b+seg) if i == 0 else tuple(f))
        return s.poly(vs, fs, col, pat, glow, True)
    def rope(s, pts, r, col, glow=0, seg=6):
        for a, b in zip(pts[:-1], pts[1:]):
            a, b = np.array(a, float), np.array(b, float); d = b-a; L = np.linalg.norm(d); d /= L
            x = np.cross(d, [0,0,1] if abs(d[2]) < .9 else [1,0,0]); x /= np.linalg.norm(x); y = np.cross(d, x)
            vs = [p + (x*math.cos(2*math.pi*j/seg) + y*math.sin(2*math.pi*j/seg))*r for p in (a, b) for j in range(seg)]
            s.poly(vs, [(j, (j+1) % seg, seg+(j+1) % seg, seg+j) for j in range(seg)], col, 0, glow, True)
        return s
    def sheet(s, rows, col, pat=0, th=.0):
        """rows : lignes de points ; surface à deux faces avec épaisseur"""
        n = len(rows[0]); up = [np.array(p, float) for r in rows for p in r]; dn = [p - np.array([0,0,th]) for p in up]; k = len(up); fs = []; m = len(rows)
        for i in range(m-1):
            for j in range(n-1): a = i*n+j; fs += [(a, a+1, a+n+1, a+n), (k+a+n, k+a+n+1, k+a+1, k+a)]
        for i in range(m-1): a, b = i*n, i*n+n-1; fs += [(a, a+n, k+a+n, k+a), (b+n, b, k+b, k+b+n)]
        for j in range(n-1): a, b = j, (m-1)*n+j; fs += [(a+1, a, k+a, k+a+1), (b, b+1, k+b+1, k+b)]
        return s.poly(up+dn, fs, col, pat)
    def text(s, t, c, size, col, side=0, vertical=False, glow=0):
        """side 0 : lisible de face (-y) ; 1 : du côté +x ; 2 : du côté -x"""
        for k, ch in enumerate(t):
            cu = bpy.data.curves.new('t', 'FONT'); cu.font = FONT; cu.body = ch; cu.size = 1; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 2
            ob = bpy.data.objects.new('t', cu); bpy.context.collection.objects.link(ob); me = ob.to_mesh()
            dx, dz = (0, -(k-(len(t)-1)/2)*size*1.08) if vertical else ((k-(len(t)-1)/2)*size*1.05, 0); vs = []
            for v in me.vertices:
                x, z = v.co.x*size+dx, v.co.y*size+dz; vs.append((c[0]+x, c[1], c[2]+z) if side == 0 else (c[0], c[1]+x, c[2]+z) if side == 1 else (c[0], c[1]-x, c[2]+z))
            s.poly(vs, [tuple(p.vertices) for p in me.polygons], col, 0, glow); bpy.data.objects.remove(ob)
        return s
    def build(s):
        me = bpy.data.meshes.new(s.n); me.from_pydata(s.v, [], s.f); me.validate(clean_customdata=False)
        at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        for i, c in enumerate(s.c): at.data[i].color = c
        me.color_attributes.active_color = at; uv = me.uv_layers.new(name='UV')
        for l in me.loops: uv.data[l.index].uv = s.u[l.vertex_index]
        for p, k in zip(me.polygons, s.sm): p.use_smooth = k
        if any(s.sm):                                  # souder pour lisser les formes rondes
            import bmesh; b = bmesh.new(); b.from_mesh(me); lay = b.loops.layers.uv.active
            sm = {v for f in b.faces if f.smooth for v in f.verts}; bmesh.ops.remove_doubles(b, verts=list(sm), dist=.0004); b.to_mesh(me); b.free()
        ob = bpy.data.objects.new(s.n, me); bpy.context.collection.objects.link(ob); me.materials.append(MAT); return ob

def roof(p, w, d, z, h, over=.6, col='#4d5f78', gable=True, curve=.22, y0=0, wall=CREAM):
    """Toit à deux pans, légèrement relevé aux bords. Faîtage le long de x."""
    W, D = w/2+over, d/2+over; n = 6; xs = np.linspace(-W, W, 9)
    prof = lambda t: z + h*((1-t) - curve*math.sin(math.pi*t)*.9) - h*over/(d/2)*.28*t
    for sg in (-1, 1):
        rows = [[(x, y0 + sg*t*D, prof(t) + .16*(abs(x)/W)**3*t) for x in (xs if sg < 0 else xs[::-1])] for t in np.linspace(0, 1, n+1)]
        p.sheet(rows[::-1] if False else rows, col, TILE, .11)
        p.rope([(-W*.99, y0+sg*D*.99, prof(1)+.10), (0, y0+sg*D*.99, prof(1)-.05), (W*.99, y0+sg*D*.99, prof(1)+.10)], .055, DARK)
    p.box((0, y0, z+h+.07), (2*W-.1, .26, .22), col, TINT); p.box((0, y0, z+h+.20), (2*W, .15, .08), col, TINT)
    for sx in (-1, 1):
        p.box((sx*(W-.04), y0, z+h+.14), (.12, .36, .36), col, TINT)
        if gable:
            x = sx*(w/2-.02); ys = np.linspace(-1, 1, 9)*d/2
            top = [(x, y0+y, prof(abs(y)/D)-.10) for y in ys]; bot = [(x, y0+y, z-.35) for y in ys]
            p.poly(top+bot, [(i, i+1, 10+i, 9+i) if sx < 0 else (i+1, i, 9+i, 10+i) for i in range(8)], wall)
            p.box((x+sx*.03, y0, z+h*.40), (.05, .7, .42), DARK, SHOJI)

def skirt(p, w, d, z, col, over=.75, h=.5, y0=0):
    """Petit toit tout autour, entre deux étages."""
    a = [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]; b = [(x+math.copysign(over,x), y+math.copysign(over,y)) for x, y in a]
    for i in range(4):
        j = (i+1) % 4; m = lambda q, zz: (q[0], q[1]+y0, zz)
        top = [m(a[j], z+h), m(a[i], z+h)]; bot = [m(b[j], z), m(b[i], z)]; p.sheet([top, bot], col, TILE if i % 2 == 0 else TINT, .10)

def window(p, x, y, z, w, h, face, lit=True, frame=DARK, grid=SHOJI):
    """face : 0 devant (-y), 1 droite (+x), 2 derrière, 3 gauche"""
    n = [(0,-1),(1,0),(0,1),(-1,0)][face]; e = .05
    def bx(du, dz, su, sz, out, th, col, pat=0, glow=0):
        c = (x + n[0]*out + (du if n[0] == 0 else 0), y + n[1]*out + (du if n[1] == 0 else 0), z+dz)
        p.box(c, (su, th, sz) if n[0] == 0 else (th, su, sz), col, pat, glow)
    bx(0, 0, w, h, .02, .06, '#f3e6c2', grid, 1 if lit else 0)
    for k in (-1, 1): bx(k*(w/2), 0, .08, h+.12, .05, .10, frame); bx(0, k*(h/2), w+.12, .08, .05, .10, frame)
    bx(0, 0, .05, h, .045, .08, frame)

def house(name, w, d, floors=2, roofc='#4d5f78', wall=CREAM, wood=WOOD, engawa=False, shop=None, sign='', noren=None, extra=0, side_wing=False):
    top = .3 + 2.55 + (2.3 if floors == 2 else 0)
    lamps = []
    p = P(name, boxes=[[0, 0, w/2+.1, d/2+.1, top+1.8]], lamps=lamps, w=w, d=d, door=[-w*.22, -d/2-.9])
    p.box((0, 0, .02), (w+.25, d+.25, .62), STN, STONE)
    z0, h1 = .3, 2.55
    p.box((0, 0, z0+h1/2), (w, d, h1), wall)
    p.box((0, 0, z0+.48), (w+.05, d+.05, .96), wood, PLANKV)
    for sx in (-1, 1):
        for sy in (-1, 1): p.box((sx*(w/2), sy*(d/2), z0+h1/2), (.17, .17, h1), DARK)
    for zz in (z0+.98, z0+h1-.08): p.box((0, 0, zz), (w+.10, d+.10, .11), DARK)
    dx = -w*.22
    if shop:
        p.box((0, -d/2-.01, z0+1.05), (w-.5, .05, 2.05), '#5a3d2c'); p.box((0, -d/2-.03, z0+1.1), (w-.7, .05, 1.8), '#ffdf9e', 0, 1)   # intérieur chaud
        for k in np.linspace(-(w-.5)/2, (w-.5)/2, 5): p.box((k, -d/2-.06, z0+1.05), (.09, .10, 2.1), DARK)
        n = 9
        rows = [[(x, -d/2-.05-1.35*t, z0+2.35-.62*t) for x in np.linspace(-(w/2-.1), w/2-.1, n)] for t in (0, 1)]
        for k in range(n-1):
            a = [r[k:k+2] for r in rows]; p.sheet(a, (shop, WHITE)[k % 2], 0, .03)
            q = [a[1], [(x, y-.02, zz-.24) for x, y, zz in a[1]]]; p.sheet(q, (shop, WHITE)[k % 2], 0, .01)
        for k in (-1, 1): p.rope([(k*(w/2-.2), -d/2-.1, z0+1.75), (k*(w/2-.2), -d/2-1.32, z0+1.72)], .025, DARK)
        p.box((0, -d/2-.12, z0+2.78), (w*.72, .10, .62), wood, PLANKH); p.box((0, -d/2-.16, z0+2.78), (w*.68, .06, .50), WHITE)
        if sign: p.text(sign, (0, -d/2-.20, z0+2.78), .42, '#2d2320')
        for k in (-1, 1):
            c = (k*(w/2-.05), -d/2-1.0, z0+1.45); p.ball(c, (.20, .20, .26), RED if shop != '#3b6aa0' else PAPER, 0, 4 if shop != '#3b6aa0' else 2); p.cyl((c[0], c[1], c[2]+.24), .10, .05, DARK); p.cyl((c[0], c[1], c[2]-.29), .10, .05, DARK); lamps.append([c[0], c[1], c[2], 1 if shop != '#3b6aa0' else 0])
    else:
        window(p, dx, -d/2, z0+1.0, 1.7, 1.95, 0)
        window(p, w*.24, -d/2, z0+1.42, w*.30, 1.15, 0)
        p.sheet([[(x, -d/2-.02, z0+2.42) for x in (dx-1.2, dx+1.2)], [(x, -d/2-1.0, z0+2.18) for x in (dx-1.25, dx+1.25)]], roofc, TILE, .07)
        p.box((dx, -d/2-.55, .1), (1.9, .75, .22), STN2, STONE)
        c = (dx+1.12, -d/2-.24, z0+1.72); p.box(c, (.20, .20, .34), PAPER, 0, 2); p.box((c[0], c[1], c[2]+.20), (.26, .26, .05), DARK); p.box((c[0], c[1], c[2]-.19), (.24, .24, .04), DARK); lamps.append([c[0], c[1], c[2], 0])
        if engawa:
            p.box((w*.24, -d/2-.5, .42), (w*.46, 1.0, .10), WOOD2, PLANKH)
            for k in (.05, .43): p.box((w*k, -d/2-.9, .2), (.10, .10, .42), DARK)
    if noren:
        nw = 1.7 if not shop else w*.5; x0 = dx if not shop else 0
        for k in range(4):
            x = x0 + (k-1.5)*nw/4; p.sheet([[(x-nw/8+.015, -d/2-.13, z0+2.02), (x+nw/8-.015, -d/2-.13, z0+2.02)], [(x-nw/8+.015, -d/2-.17, z0+1.38), (x+nw/8-.015, -d/2-.17, z0+1.38)]], noren, 0, .008)
        p.rope([(x0-nw/2-.1, -d/2-.12, z0+2.03), (x0+nw/2+.1, -d/2-.12, z0+2.03)], .022, DARK)
    for f, x in ((1, w/2), (3, -w/2)): window(p, x, d*.12, z0+1.6, 1.3, .95, f)
    window(p, w*.1, d/2, z0+1.6, 1.6, .95, 2)
    # climatiseur, tuyau, pots
    p.box((w/2-.75, d/2+.25, .62), (.8, .32, .58), '#e8e6de'); p.cyl((w/2-.85, d/2+.41, .62), .20, .02, '#b9b8b0', rt=(-90, 0, 0))
    p.rope([(w/2+.09, -d/2+.25, .3), (w/2+.09, -d/2+.25, top-.1)], .04, '#6b5a4c')
    if floors == 2:
        z1 = z0+h1; w2, d2 = w*.86, d*.84; skirt(p, w*.9, d*.9, z1-.12, roofc, .95, .46)
        p.box((0, 0, z1+1.15), (w2, d2, 2.3), wall); p.box((0, 0, z1+.62), (w2+.04, d2+.04, .62), wood, PLANKH)
        for sx in (-1, 1):
            for sy in (-1, 1): p.box((sx*w2/2, sy*d2/2, z1+1.15), (.15, .15, 2.3), DARK)
        for zz in (z1+.95, z1+2.2): p.box((0, 0, zz), (w2+.08, d2+.08, .10), DARK)
        for x in ((-w2*.24, w2*.24) if w > 6 else (0,)):
            window(p, x, -d2/2, z1+1.52, 1.5, 1.0, 0)
            p.box((x, -d2/2-.34, z1+.98), (1.7, .06, .06), wood); p.box((x, -d2/2-.34, z1+.72), (1.7, .06, .06), wood)
            for k in np.linspace(-.82, .82, 9): p.box((x+k, -d2/2-.34, z1+.80), (.035, .035, .40), wood)
            p.box((x, -d2/2-.18, z1+.60), (1.75, .36, .05), wood)
        for f, x in ((1, w2/2), (3, -w2/2)): window(p, x, 0, z1+1.5, 1.2, .9, f)
        roof(p, w2, d2, z1+2.28, 1.45, .72, roofc, wall=wall); META[name]['roof'] = [0, 0, z1+2.28+1.45+.28]
    else: roof(p, w, d, top, 1.65, .85, roofc, wall=wall); META[name]['roof'] = [0, 0, top+1.65+.28]
    return p

def make():
    house('house0', 7.2, 5.6, 2, '#46607e', CREAM, WOOD)
    house('house1', 8.4, 5.8, 1, '#5a5f66', PLAST, '#6d4a36', engawa=True)
    house('house2', 6.4, 5.4, 2, '#8a4a3c', '#efe9d8', '#7b5138', noren='#35507e')
    house('house3', 7.6, 6.0, 2, '#3f5c58', '#e9d9b6', '#5d3f30', engawa=True)
    house('house4', 5.6, 5.2, 2, '#57506e', '#f4ead2', '#93603d')
    house('shop0', 6.8, 5.4, 2, '#46607e', CREAM, WOOD, shop='#c8432f', sign='ラーメン', noren='#a83428')
    house('shop1', 7.4, 5.6, 2, '#5a5f66', PLAST, '#6d4a36', shop='#3f7d5a', sign='やおや')
    house('shop2', 6.4, 5.4, 1, '#46607e', '#e9e2d0', '#7b5138', shop='#3b6aa0', sign='自転車')
    house('shop3', 6.2, 5.2, 2, '#8a4a3c', '#f6ecd6', '#93603d', shop='#d98a9c', sign='だんご')
    f = house('farm', 11.0, 7.0, 1, '#8b7350', PLAST, '#5d3f30', engawa=True)
    # étable
    b = P('barn', boxes=[[0, 0, 4.6, 3.1, 6]], lamps=[[0, -3.3, 2.7, 0]], w=9, d=6, door=[0, -4])
    b.box((0, 0, 1.6), (9, 6, 3.2), '#93503d', PLANKV); b.box((0, -3.02, 1.35), (3.0, .06, 2.7), '#3a2620'); b.box((-2.3, -3.12, 1.35), (1.5, .08, 2.6), '#f1e4c8', PLANKV); b.box((2.3, -3.12, 1.35), (1.5, .08, 2.6), '#f1e4c8', PLANKV)
    for sx in (-1, 1): [b.box((sx*4.5, sy*3, 1.6), (.2, .2, 3.2), DARK) for sy in (-1, 1)]
    roof(b, 9, 6, 3.15, 2.0, .7, '#6b6f76', wall='#93503d'); b.box((0, -3.25, 2.95), (.3, .3, .34), PAPER, 0, 2)
    # sanctuaire
    s = P('shrine', boxes=[[0, .4, 3.1, 2.6, 7], [0, -2.6, 1.3, .5, .55]], lamps=[[-2.2, -2.9, 2.2, 0], [2.2, -2.9, 2.2, 0]], w=6, d=6, door=[0, -4.4])
    s.box((0, .2, .3), (7.2, 6.2, .6), STN, STONE)
    for k in range(3): s.box((0, -3.1-.32*k, .5-.17*k), (2.6, .34, .18), STN2, STONE)
    s.box((0, .4, .85), (6.0, 5.0, .16), WOOD2, PLANKH); s.box((0, 1.0, 2.1), (4.6, 3.4, 2.4), '#f4ecd8')
    for x in (-2.7, -.9, .9, 2.7): s.cyl((x, -1.9, .9), .13, 2.4, '#b5402f'); 
    for x in (-2.3, 2.3): [s.cyl((x, y, .9), .13, 2.4, '#b5402f') for y in (-.7, 2.7)]
    s.box((0, -.72, 1.95), (2.2, .08, 1.9), '#f3e6c2', SHOJI, 1); s.box((0, -1.9, 3.2), (6.2, .22, .22), '#b5402f'); s.box((0, -1.55, 1.12), (1.2, .55, .5), DARK, PLANKV)
    roof(s, 6.0, 5.8, 3.3, 2.5, 1.05, '#3f5c58', curve=.34, y0=.3, wall='#f4ecd8')
    s.rope([(0, -2.35, 3.1), (0, -2.35, 1.6)], .05, '#d9b45a'); s.ball((0, -2.35, 3.15), .16, '#e3bd55')
    s.rope([(-2.6, -2.12, 3.0), (-1.3, -2.14, 2.78), (0, -2.15, 2.9), (1.3, -2.14, 2.78), (2.6, -2.12, 3.0)], .075, '#e6d6a4')
    for x in (-1.9, -.7, .7, 1.9): s.box((x, -2.17, 2.55), (.16, .02, .34), WHITE, r=(0, 12, 0))
    for x in (-2.2, 2.2): s.ball((x, -2.9, 2.2), (.22, .22, .30), PAPER, 0, 2); s.rope([(x, -2.9, 2.5), (x, -2.9, 3.4)], .015, DARK)
    # torii
    def torii(n, w, h, r):
        t = P(n, boxes=[[-w/2, 0, r*1.5, r*1.5, h], [w/2, 0, r*1.5, r*1.5, h]])
        for k in (-1, 1): t.cyl((k*w/2, 0, 0), r*1.45, .32, '#4a4542'); t.cyl((k*w/2, 0, .3), r*1.05, h-.3, '#d0482f', r2=r*.92, rt=(0, -k*1.2, 0), seg=16)
        t.box((0, 0, h*.80), (w+r*5, r*1.1, r*1.8), '#d0482f'); W = w/2+r*6; xs = np.linspace(-W, W, 9)
        for dz, th, dep, c in ((0, r*1.5, r*2.0, '#d0482f'), (r*1.5, r*.9, r*2.6, '#352c2c')):
            for a, bb in zip(xs[:-1], xs[1:]):
                z = lambda x: h + dz + .30*r*4*(abs(x)/W)**2.4; vs = [(x, y, z(x)+q) for x in (a, bb) for y, q in ((-dep/2, 0), (dep/2, 0), (dep/2, th), (-dep/2, th))]
                t.poly(vs, [(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(3,2,1,0),(4,5,6,7)], c)
        t.box((0, -r*.8, h*.90), (r*3.2, r*.6, h*.12), '#352c2c'); return t
    torii('torii', 4.2, 4.3, .20); torii('torii_s', 2.5, 2.7, .11)
    # lanternes
    t = P('toro', boxes=[[0, 0, .3, .3, 1.6]], lamps=[[0, 0, 1.12, 0]]); t.box((0,0,.08),(.62,.62,.16),STN2); t.box((0,0,.22),(.46,.46,.14),STN); t.cyl((0,0,.28),.11,.55,STN,seg=8); t.box((0,0,.88),(.44,.44,.12),STN)
    t.box((0,0,1.10),(.30,.30,.32),PAPER,0,5); [t.box((x*.16,y*.16,1.10),(.07,.07,.34),STN) for x in (-1,1) for y in (-1,1)]; t.box((0,0,1.34),(.72,.72,.20),STN2,taper=.42); t.ball((0,0,1.50),(.09,.09,.11),STN2)
    t = P('lamp', boxes=[[0, 0, .14, .14, 2.9]], lamps=[[0, -.55, 2.28, 0]]); t.box((0,0,.12),(.30,.30,.24),STN2); t.box((0,0,1.45),(.13,.13,2.9),DARK); t.box((0,-.32,2.72),(.09,.85,.09),DARK); t.rope([(0,-.05,2.35),(0,-.4,2.68)],.03,DARK)
    t.rope([(0,-.55,2.7),(0,-.55,2.5)],.015,DARK); t.box((0,-.55,2.28),(.28,.28,.38),PAPER,SHOJI,2); t.box((0,-.55,2.50),(.38,.38,.07),DARK,taper=.6); t.box((0,-.55,2.07),(.30,.30,.05),DARK)
    # guirlande de lanternes au-dessus d'une ruelle (8 m)
    t = P('string', lamps=[[x, 0, 3.55-.55*(1-(x/4)**2), 1] for x in (-2.4, 0, 2.4)]); z = lambda x: 4.0-.55*(1-(x/4)**2)
    for k in (-1, 1): t.box((k*4, 0, 2.05), (.11, .11, 4.1), DARK)
    t.rope([(x, 0, z(x)) for x in np.linspace(-4, 4, 13)], .018, '#2c2422')
    for i, x in enumerate(np.linspace(-3.2, 3.2, 7)): t.ball((x, 0, z(x)-.30), (.19, .19, .23), PAPER if i % 2 else '#e2553c', 0, 2 if i % 2 else 4, 12, 8); t.cyl((x, 0, z(x)-.10), .09, .05, DARK); t.cyl((x, 0, z(x)-.56), .09, .05, DARK)
    # distributeur
    t = P('vending', boxes=[[0, 0, .52, .42, 1.8]], lamps=[[0, -.7, 1.2, 2]]); t.box((0,0,.93),(1.0,.72,1.78),RED,TINT); t.box((0,0,.03),(.92,.66,.06),'#333333'); t.box((0,-.365,1.28),(.86,.03,.92),'#f5fbff',0,3)
    cols = ['#d8402f','#2f7d4f','#3b6ac0','#f0b03a','#8a5a3b','#e88aa0','#5bb5c9','#f7f5ee']
    for r_ in range(3):
        for c_ in range(7): k = cols[(c_*3+r_*2) % 8]; t.cyl((-.36+c_*.12, -.41, .92+r_*.28), .038, .15, k, 0, 3, seg=8); t.box((-.36+c_*.12, -.385, .88+r_*.28), (.09, .02, .035), '#3a4048')
    t.box((0,-.37,.62),(.90,.03,.30),WHITE); t.text('つめたい', (0,-.392,.66), .12, '#2f6ac0'); t.box((-.05,-.37,.26),(.62,.04,.24),'#26282c'); t.box((.37,-.375,.60),(.10,.03,.20),'#c9ccd0'); t.box((0,-.02,1.84),(1.02,.74,.06),WHITE)
    # bancs et mobilier
    t = P('bench', boxes=[[0, 0, .85, .25, .5]], seat=[0, -.05, .44]); [t.box((0,y,.44),(1.7,.13,.05),WOOD2) for y in (-.17,0,.17)]; [t.box((x,0,.21),(.09,.42,.42),DARK) for x in (-.65,.65)]
    t.box((0,.25,.78),(1.7,.05,.13),WOOD2,r=(-10,0,0)); t.box((0,.23,.62),(1.7,.05,.10),WOOD2,r=(-10,0,0)); [t.box((x,.235,.62),(.07,.05,.50),DARK,r=(-10,0,0)) for x in (-.65,.65)]
    t = P('busstop', boxes=[[0, .55, 1.6, .12, 2.5], [-1.55, 0, .1, .6, 2.5], [0, .2, 1.2, .25, .5], [2.1, -.5, .15, .15, 2.4]], seat=[0, .1, .46], lamps=[[0, -.1, 2.15, 0]])
    t.box((0,.6,1.2),(3.2,.08,2.4),WOOD,PLANKV); t.box((-1.55,0,1.2),(.08,1.2,2.4),WOOD,PLANKV); [t.box((x,-.6,1.2),(.12,.12,2.4),DARK) for x in (-1.55,1.55)]; t.box((1.55,.55,1.2),(.12,.12,2.4),DARK)
    t.sheet([[(x,.95,2.35) for x in (-1.95,0,1.95)],[(x,-1.05,2.62) for x in (-1.95,0,1.95)]],'#7b8c94',TINT,.08); t.box((0,.2,.44),(2.4,.42,.06),WOOD2,PLANKH); [t.box((x,.2,.2),(.08,.36,.42),DARK) for x in (-1,1)]
    t.box((.6,.55,1.55),(.9,.03,.55),WHITE); t.box((0,-.1,2.3),(.5,.16,.08),PAPER,0,2)
    t.cyl((2.1,-.5,0),.22,.10,STN2); t.cyl((2.1,-.5,.1),.035,2.2,'#d8d5cc'); t.cyl((2.1,-.47,2.25),.30,.06,'#e2943a',rt=(90,0,0),seg=20); t.text('バス',(2.1,-.54,2.27),.22,WHITE); t.box((2.1,-.5,1.72),(.42,.04,.46),WHITE); t.box((2.1,-.525,1.80),(.32,.01,.05),'#3b6aa0'); t.box((2.1,-.525,1.68),(.32,.01,.05),'#8fa0a8')
    t = P('pole', boxes=[[0, 0, .16, .16, 7]]); t.cyl((0,0,0),.15,7.6,'#8f8a80',r2=.10,seg=10); [t.box((0,0,z),(1.7,.10,.10),'#6d655c') for z in (6.9,6.3)]; [t.cyl((x,0,z+.05),.05,.14,WHITE,seg=8) for x in (-.7,.7,-.3,.3) for z in (6.9,6.3)]; t.cyl((.26,0,5.2),.20,.75,'#a5a8a6',seg=10); t.box((0,-.16,1.9),(.26,.02,.7),'#3f7d5a')
    # ponts (le tablier est en z=0 aux deux bouts, bombé de .9 m)
    def bridge(n, L, W, up, col, deck, rail=True):
        t = P(n, bridge=[L, W, up]); N = 14; f = lambda x: up*(1-(2*x/L)**2); xs = np.linspace(-L/2, L/2, N+1)
        for a, b_ in zip(xs[:-1], xs[1:]):
            vs = [(x, y, f(x)+z) for x in (a, b_) for y, z in ((-W/2,-.22),(W/2,-.22),(W/2,.02),(-W/2,.02))]; t.poly(vs, [(0,1,5,4),(1,2,6,5),(3,0,4,7)], col); t.poly(vs, [(2,3,7,6)], deck, PLANKV)
        for y in (-W/2+.08, W/2-.08):
            for i, x in enumerate(np.linspace(-L/2+.2, L/2-.2, 9)): t.box((x, y, f(x)+.42), (.15, .15, .95), col); t.ball((x, y, f(x)+.98), (.10,.10,.13), '#3a3030')
            q = np.linspace(-L/2+.2, L/2-.2, N+1); [t.rope([(x, y, f(x)+z) for x in q], r, col) for z, r in ((.80,.055),(.45,.035))]
        for x in (-L/4, L/4): [t.box((x, y, -1.2), (.24, .24, 2.6+f(x)*2), col) for y in (-W/2+.3, W/2-.3)]
    bridge('bridge', 17, 6.0, .95, '#c2452f', WOOD2); bridge('bridge_s', 15, 2.6, 1.05, WOOD, WOOD2)
    t = P('pier', deck=[1.1, 5.0, .55]); [t.box((0,y,.5),(2.1,.36,.08),WOOD2 if i % 3 else WOOD) for i, y in enumerate(np.arange(-4.8,4.9,.40))]; [t.cyl((x,y,-3.5),.10,4.4,DARK,seg=8) for x in (-1,1) for y in (-4.6,-1.6,1.6,4.6)]
    t = P('boat'); n = 10; rows = []
    for i in range(n+1): k = -1+2*i/n; w_ = .62*(1-abs(k)**2.6)+.03; z = .18*k*k+.0; rows.append([(-w_,k*1.9,.42+z),(-w_*.75,k*1.8,.08+z),(0,k*1.75,-.05+z),(w_*.75,k*1.8,.08+z),(w_,k*1.9,.42+z)])
    t.sheet(rows,'#6f8f9a',PLANKH,.04); [t.box((0,y,.32),(1.05,.22,.05),WOOD2) for y in (-.7,.5)]
    # campagne
    t = P('scarecrow'); t.box((0,0,.9),(.07,.07,1.9),WOOD2); t.box((0,0,1.32),(1.35,.06,.06),WOOD2); t.box((0,0,1.18),(.46,.22,.55),'#4a6a9c'); [t.box((k*.42,0,1.32),(.45,.18,.18),'#4a6a9c') for k in (-1,1)]; t.ball((0,0,1.70),(.19,.18,.20),'#f2e3bd'); t.cyl((0,0,1.80),.40,.16,'#e6c679',r2=.04,seg=14); [t.box((k*.07,-.175,1.72),(.03,.02,.05),DARK) for k in (-1,1)]; [t.box((k*.68,0,1.30),(.14,.1,.03),'#e6c679') for k in (-1,1)]
    t = P('well', boxes=[[0,0,.65,.65,1.0]]); t.cyl((0,0,0),.62,.72,STN,STONE,seg=14,smooth=False); t.cyl((0,0,.70),.50,.03,'#26343c',seg=14); [t.box((x*.62,0,1.1),(.10,.10,2.0),DARK) for x in (-1,1)]; roof(t,1.3,1.0,2.05,.42,.22,'#6d4a36',gable=False); t.rope([(-.6,0,1.75),(.6,0,1.75)],.05,WOOD2); t.cyl((.15,-.2,.78),.12,.2,WOOD2,seg=10)
    t = P('jizo', boxes=[[0,0,.25,.2,.8]]); t.box((0,0,.08),(.5,.42,.16),STN2); t.ball((0,0,.38),(.17,.15,.26),STN); t.ball((0,0,.74),.145,STN); t.cyl((0,0,.52),.15,.13,RED,r2=.13); t.ball((0,-.01,.82),(.152,.152,.09),RED); [t.box((k*.05,-.143,.74),(.045,.01,.012),DARK) for k in (-1,1)]
    t = P('fence', boxes=[[0,0,1.5,.08,.9]]); [t.box((x,0,.5),(.11,.11,1.0),WOOD) for x in (-1.45,0,1.45)]; [t.box((0,-.03,z),(3.0,.05,.12),WOOD2) for z in (.45,.80)]
    t = P('wall', boxes=[[0,0,2.0,.2,1.2]]); t.box((0,0,.55),(4.0,.30,1.1),PLAST); t.box((0,0,.16),(4.02,.36,.42),STN,STONE); t.sheet([[(x,-.34,1.10) for x in (-2,2)],[(x,0,1.30) for x in (-2,2)],[(x,.34,1.10) for x in (-2,2)]],'#5a5f66',TILE,.07)
    t = P('crates', boxes=[[0,0,.6,.35,.5]]); fr = ['#d8402f','#e8953a','#7fae45']
    for i in range(3):
        x = -.42+i*.42; t.box((x,0,.20),(.40,.52,.22),WOOD2,PLANKH,r=(14,0,0)); [t.ball((x-.11+(k%3)*.11,-.13+(k//3)*.13,.34+(k//3)*.03),.062,fr[i],seg=8,rings=6) for k in range(9)]
    t = P('pots'); 
    for x, y, r_, h_, g in ((-.35,0,.16,.26,'#4f8a3a'),(.05,.05,.13,.20,'#6aa042'),(.38,-.04,.18,.30,'#3f7a3a')): t.cyl((x,y,0),r_*.75,h_,'#b56a48',r2=r_,seg=10); [t.ball((x+math.cos(k*2.1)*r_*.5,y+math.sin(k*2.1)*r_*.5,h_+.10+.05*(k%2)),r_*.68,g,LEAF,seg=9,rings=7) for k in range(4)]; [t.ball((x+math.cos(k*1.3+x)*r_*.9,y+math.sin(k*1.3+x)*r_*.9,h_+.16+.04*(k%3)),.034,('#f2a0b4','#ffd36a','#b7a5f0')[k%3],seg=6,rings=5) for k in range(5)]
    t = P('laundry'); [t.box((x,0,.95),(.05,.05,1.9),'#b9b5aa') for x in (-1.3,1.3)]; t.rope([(-1.3,0,1.85),(1.3,0,1.85)],.018,'#b9b5aa')
    for x, w_, h_, c in ((-.9,.55,.7,WHITE),(-.25,.45,.55,'#8fb7d8'),(.35,.5,.8,'#f3c1b4'),(.95,.4,.5,WHITE)): t.sheet([[(x-w_/2,0,1.86),(x+w_/2,0,1.86)],[(x-w_/2,.05,1.86-h_/2),(x+w_/2,-.03,1.86-h_/2)],[(x-w_/2,.01,1.86-h_),(x+w_/2,.06,1.86-h_)]],c,0,.008)
    t = P('bike')
    for x in (-.45,.45): n=16; [t.rope([(x+math.cos(a)*.29,0,.30+math.sin(a)*.29) for a in np.linspace(0,2*math.pi,n+1)],.018,'#2e2e32')]; [t.rope([(x,0,.3),(x+math.cos(a)*.28,0,.3+math.sin(a)*.28)],.004,'#b9bcc0',seg=3) for a in np.linspace(0,2*math.pi,9)]
    for a, b_ in (((-.45,.3),(-.12,.28)),((-.12,.28),(.34,.62)),((-.12,.28),(-.22,.68)),((-.22,.62),(.33,.68)),((-.45,.3),(-.21,.62)),((.45,.3),(.32,.82))): t.rope([(a[0],0,a[1]),(b_[0],0,b_[1])],.020,'#4f8aa0')
    t.box((-.23,0,.74),(.24,.13,.06),DARK); t.rope([(.30,-.24,.90),(.32,0,.84),(.30,.24,.90)],.016,'#b9bcc0'); t.box((.52,0,.72),(.26,.30,.20),'#c9a36a',PLANKV)
    t = P('tractor', boxes=[[0,0,.75,1.2,1.5]]); t.box((0,-.55,.85),(.62,1.1,.5),'#d8492f'); t.box((0,.35,.75),(.8,.8,.35),'#d8492f'); t.box((0,.45,1.05),(.5,.42,.10),DARK); t.box((0,.66,1.28),(.5,.08,.4),DARK); t.rope([(0,-.02,1.05),(0,.12,1.38)],.02,DARK); t.cyl((0,.12,1.38),.17,.02,DARK,rt=(-20,0,0)); t.rope([(.2,-.8,1.1),(.2,-.8,1.6)],.03,'#444444')
    for x in (-.55,.55): t.cyl((x-.13,.5,.52),.52,.26,'#2e2e32',rt=(0,90,0),seg=18); t.cyl((x-.14,.5,.52),.24,.28,'#f0c14a',rt=(0,90,0)); t.cyl((x*.85-.09,-.85,.32),.32,.18,'#2e2e32',rt=(0,90,0),seg=16); t.cyl((x*.85-.10,-.85,.32),.15,.20,'#f0c14a',rt=(0,90,0))
    t = P('hay', boxes=[[0,0,.75,.75,1.3]]); t.cyl((-.6,0,.72),.72,1.2,'#dcb866',STRAW,rt=(0,90,0),seg=18)
    for i, (a, b_, c) in enumerate(((.7,.55,.45),(1.2,.9,.8),(.4,.35,.28))):
        t = P(f'rock{i}', boxes=[[0,0,a*.8,b_*.8,c]] if i < 2 else []); rs = np.random.RandomState(i); t.ball((0,0,c*.35),(a,b_,c),'#96948c',STONE*0,seg=9,rings=6); t.v = [tuple(np.array(v)*(1+.13*math.sin(v[0]*9+i)*math.cos(v[1]*7+v[2]*8))) for v in t.v]; t.sm = [False]*len(t.sm)
    t = P('step'); t.box((0,0,-.2),(3.2,.52,.4),STN,STONE)
    t = P('phone', boxes=[[0,0,.5,.5,2.3]], lamps=[[0,0,1.9,0]]); t.box((0,0,.06),(1,1,.12),STN2); [t.box((x*.46,y*.46,1.15),(.07,.07,2.1),'#b8432f') for x in (-1,1) for y in (-1,1)]; t.box((0,0,2.25),(1.06,1.06,.16),'#b8432f'); t.box((0,0,2.15),(.8,.8,.04),PAPER,0,2); t.box((0,.36,1.25),(.36,.16,.5),'#4f9a6a'); t.rope([(-.1,.26,1.36),(.1,.26,1.36)],.035,'#2f6a48'); [t.box((0,.47*k,z),(.9,.03,.05),'#b8432f') for k in (1,) for z in (.5,1.2,1.8)]; [t.box((k*.47,0,z),(.03,.9,.05),'#b8432f') for k in (-1,1) for z in (.5,1.2,1.8)]
    t = P('melon', boxes=[[0,0,1.7,1.7,3]]); t.ball((0,0,1.75),(2.0,2.0,1.85),'#3f8a44',LEAF*0,seg=24,rings=14); [t.rope([(math.cos(a+.09*math.sin(e*5))*2.02*math.cos(e),math.sin(a+.09*math.sin(e*5))*2.02*math.cos(e),1.75+1.87*math.sin(e)) for e in np.linspace(-1.25,1.5,34)],.07,'#22582f') for a in np.linspace(0,2*math.pi,13)[:-1]]; t.rope([(0,0,3.55),(.1,.1,3.9),(.4,.1,4.05)],.08,'#6a7a3a')
    # bus
    t = P('bus', boxes=[]); CR='#f3ead2'; GR='#4f8f86'
    t.box((0,0,.66),(2.26,7.36,.10),'#8a7768')                                    # plancher
    for x in (-1,1):
        t.box((x*1.12,0,.75),(.10,7.44,.72),GR); t.box((x*1.12,0,1.28),(.09,7.42,.36),CR); t.box((x*1.135,0,1.13),(.10,7.46,.07),'#c8432f'); t.box((x*1.12,0,2.52),(.09,7.42,.36),CR)
        for y in (-3.58,-2.05,-.95,.15,1.25,2.35,3.55): t.box((x*1.12,y,1.90),(.09,.26 if abs(y)>3 else .15,.92),CR)
        for y in np.linspace(-1.5,2.9,5): t.box((x*.62,y,.90),(.74,.46,.36),'#a5483c'); t.box((x*.62,y,1.12),(.78,.50,.09),'#c45c48'); t.box((x*.62,y+.26,1.40),(.78,.09,.52),'#c45c48'); t.box((x*.62,y+.26,1.68),(.70,.10,.08),'#f3ead2')
    t.box((0,-3.68,.80),(2.30,.10,.82),GR); t.box((0,-3.68,1.30),(2.28,.09,.22),CR); t.box((0,-3.68,2.55),(2.28,.09,.34),CR); t.box((0,3.68,.80),(2.30,.10,.82),GR); t.box((0,3.68,1.34),(2.28,.09,.30),CR); t.box((0,3.68,2.50),(2.28,.09,.40),CR)
    t.box((0,0,2.74),(2.30,7.44,.10),'#f8f5ec'); t.box((0,0,2.82),(2.0,7.0,.08),'#f8f5ec'); t.box((0,.4,2.67),(.16,5.6,.03),'#fff0c4',0,2)
    t.cyl((-.55,-3.05,1.18),.20,.03,'#3a3230',rt=(60,0,0)); t.box((-.55,-3.2,.85),(.7,.35,.75),'#6d6058')
    t.box((0,-3.76,2.55),(1.3,.06,.26),'#20242c'); t.text('海のほう',(0,-3.80,2.55),.20,'#ffb45a',glow=2)
    for x in (-.8,.8): t.cyl((x,-3.70,.85),.15,.06,'#fff3c9',0,2,rt=(90,0,0)); t.box((x,3.74,.95),(.22,.04,.14),'#d8402f',0,2)
    for y in (-2.3,2.3): [t.cyl((x*1.02-.13,y,.42),.42,.26,'#2e2e32',rt=(0,90,0),seg=18) for x in (-1,1)]
    META['bus']['lamps'] = []
    # petits objets tenus en main
    t = P('can'); t.cyl((0,0,-.05),.030,.10,RED,TINT,seg=12); t.cyl((0,0,.05),.026,.004,'#d5d8da')
    t = P('cup'); t.cyl((0,0,-.04),.030,.07,'#5f8a78',r2=.040,seg=12); t.cyl((0,0,.028),.034,.003,'#a8bf5a')
    t = P('fish'); t.ball((0,0,-.02),(.075,.055,.085),'#bfe3f0'); t.ball((.01,-.045,-.03),(.032,.012,.018),'#f0592f'); t.box((-.035,-.045,-.03),(.02,.008,.035),'#f0592f'); t.rope([(0,0,.06),(0,0,.14)],.006,RED)
    t = P('fruit'); t.ball((0,0,0),(.042,.042,.037),'#f2952f'); t.box((.012,0,.040),(.035,.018,.006),'#4f8a3a')
    t = P('candy'); t.ball((0,0,0),(.024,.018,.018),'#e8708c'); [t.cyl((k*.022,0,0),.002,.022,'#f6b9c6',r2=.015,rt=(0,k*90,0),seg=7) for k in (-1,1)]
    t = P('dango'); t.cyl((0,0,-.09),.004,.22,WOOD2,seg=5); [t.ball((0,0,z),.026,c) for z, c in ((.0,'#8fb45a'),(.048,'#f8f3e6'),(.096,'#f2a5b5'))]
    t = P('ice'); t.cyl((0,0,-.07),.006,.09,'#d9a45c',r2=.028,seg=10); t.ball((0,0,.035),(.036,.036,.038),'#fdf1f2'); t.ball((0,0,.075),(.024,.024,.024),'#fdf1f2')
    t = P('jar'); t.cyl((0,0,-.06),.042,.10,'#d6eef0',seg=12); t.cyl((0,0,.04),.036,.02,'#c9a36a'); t.ball((0,0,-.01),.022,'#e9ff9a',0,2)
    t = P('bowl'); t.cyl((0,0,-.03),.035,.06,'#b83a2c',r2=.080,seg=14); t.cyl((0,0,.026),.074,.004,'#e8b85a'); t.ball((.02,-.02,.032),(.022,.022,.008),'#fdf8ea'); t.box((-.025,.015,.034),(.05,.03,.008),'#b5653f')
    t = P('umbrella'); n=10; rim=[(math.cos(2*math.pi*j/n)*.58,math.sin(2*math.pi*j/n)*.58,.52) for j in range(n)]; mid=[(math.cos(2*math.pi*j/n)*.34,math.sin(2*math.pi*j/n)*.34,.70) for j in range(n)]
    for j in range(n): c = ('#e8b23c','#f0c358')[j%2]; k=(j+1)%n; t.poly([rim[j],rim[k],mid[k],mid[j],(0,0,.78)],[(0,1,2,3),(3,2,4),(3,2,1,0),(4,2,3)],c)
    t.cyl((0,0,-.10),.009,.92,'#7b5138',seg=6)
    t = P('hoe'); t.cyl((0,0,-.55),.014,1.25,WOOD2,seg=6); t.box((0,-.09,.68),(.12,.18,.02),'#7d8488')
    t = P('rod'); t.rope([(0,0,-.1),(0,-.5,.42),(0,-1.1,.85),(0,-1.75,1.05)],.009,WOOD); t.rope([(0,-1.75,1.05),(0,-1.85,-.35)],.003,WHITE,seg=3); t.ball((0,-1.85,-.38),.028,RED)
    t = P('watering'); t.cyl((0,0,-.12),.075,.14,'#5f8fa8',seg=12); t.rope([(0,-.06,-.08),(0,-.2,.05)],.014,'#5f8fa8'); t.rope([(0,.07,-.09),(0,.13,-.02),(0,.03,.05),(0,-.04,.02)],.010,'#5f8fa8')
    t = P('ball'); t.ball((0,0,0),.11,WHITE,seg=16,rings=10); [t.ball(np.array(v)/np.linalg.norm(v)*.092,.03,'#2e2e32',seg=8,rings=6) for v in ((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1),(1,1,1),(-1,-1,1),(1,-1,-1),(-1,1,-1))]
    t = P('stone'); t.ball((0,0,0),(.05,.04,.016),'#8f938f',seg=9,rings=6)
    t = P('icecart', boxes=[[0,0,.4,.9,1]]); t.box((0,-.3,.62),(.7,.8,.6),'#f3ead2'); t.box((0,-.3,.42),(.72,.82,.16),'#8fc4d0'); t.box((0,-.3,.94),(.74,.84,.05),'#8fc4d0'); t.text('アイス',(-.38,-.3,.70),.19,'#d8556a',side=2); t.text('アイス',(.38,-.3,.70),.19,'#d8556a',side=1)
    for y,x in ((-.3,-.40),(-.3,.36),(.62,-.02)): t.cyl((x,y,.30),.30,.05,'#2e2e32',rt=(0,90,0),seg=16)
    t.rope([(0,.1,.4),(0,.62,.3)],.025,'#4f8aa0'); t.rope([(0,.45,.4),(0,.5,.8)],.022,'#4f8aa0'); t.box((0,.5,.84),(.15,.24,.06),DARK); t.rope([(-.28,.12,1.0),(.28,.12,1.0)],.018,'#b9bcc0'); t.rope([(0,-.3,.95),(0,-.3,2.0)],.018,WHITE)
    for j in range(8): a,b_=2*math.pi*j/8,2*math.pi*(j+1)/8; q=[(math.cos(a)*.8,-.3+math.sin(a)*.8,1.72),(math.cos(b_)*.8,-.3+math.sin(b_)*.8,1.72),(0,-.3,2.02)]; t.poly(q,[(0,1,2),(2,1,0)],('#f08a9a',WHITE)[j%2])

if __name__ == '__main__':
    reset(); MAT = bpy.data.materials.new('vc'); MAT.use_nodes = True
    nd = MAT.node_tree.nodes.new('ShaderNodeVertexColor'); nd.layer_name = 'Col'; MAT.node_tree.links.new(nd.outputs[0], next(x for x in MAT.node_tree.nodes if x.type == 'BSDF_PRINCIPLED').inputs['Base Color'])
    fs = [f for f in glob.glob('/System/Library/Fonts/*.ttc') if 'W6' in f or 'W7' in f]; FONT = bpy.data.fonts.load(sorted(fs)[-1]); print('police', FONT.name)
    make(); obs = [p.build() for p in ALL]
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'props.glb'), export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False)
    json.dump(META, open(os.path.join(OUT, 'props.json'), 'w'), separators=(',', ':'))
    print('objets', len(obs), 'sommets', sum(len(o.data.vertices) for o in obs), 'maison0', len(obs[0].data.vertices))
    if '--preview' in sys.argv:
        sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'VERTEX'; sc.display.shading.show_cavity = True
        sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = 1900; sc.render.resolution_y = 1150; sc.world = bpy.data.worlds.new('w'); sc.display.shading.background_type = 'VIEWPORT'; sc.display.shading.background_color = (.75, .85, .9)
        small = {'can','cup','fish','fruit','candy','dango','ice','jar','bowl','umbrella','hoe','rod','watering','ball','stone'}
        cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'
        for g, (sel, step, per) in enumerate((([o for o in obs if o.name[:4] in ('hous','shop','farm','barn','shri')], 13, 5), ([o for o in obs if o.name not in small and o.name[:4] not in ('hous','shop','farm','barn','shri')], 6.2, 8), ([o for o in obs if o.name in small], .75, 8))):
            for o in obs: o.hide_render = o not in sel
            for i, o in enumerate(sel): o.location = ((i % per)*step, 0, -(i//per)*step*.86); o.rotation_euler.z = math.radians(-28)
            n = -(-len(sel)//per); cam.location = ((per-1)*step/2, -120, -(n-1)*step*.43 + step*.25 + 32); cam.rotation_euler = (math.radians(90-15), 0, 0); cam.data.ortho_scale = per*step*1.05
            sc.render.filepath = os.path.join(sys.argv[-1], f'props{g}.png'); bpy.ops.render.render(write_still=True)
