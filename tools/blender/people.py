"""Le petit garçon et les habitants. Tous sortent du même moule, avec des tenues différentes."""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from kit import *

OUT = os.path.join(os.path.dirname(__file__), '../../assets/models')

def person(name, H=1.2, heads=3.85, skin='#f7cfae', hair='#4a2f27', shirt='#fbf6ea', pants='#3f5478', shoes='#c9503f',
           style='boy', sleeves='short', legs='short', hat=None, pack=None, apron=None, girth=1.0, smile=True, wrinkles=False, old=False, skirt=False):
    reset(); M = Mesh()
    hh = H / heads; hr = hh * .5                    # tête
    hc = np.array([0, -.004 * H, H - hr * 1.02])
    neck = H - hh * .98; sh = neck - .035 * H; hip = H * (.43 if heads < 5 else .46); knee = hip * .52
    ax = .098 * H * (1.0 if heads < 5 else 1.14) * (1 + (girth-1)*.5); lx = .043 * H * girth
    elb, wri = sh - .145 * H, sh - .262 * H
    SK, HA, SH, PA, SO = map(lin, (skin, hair, shirt, pants, shoes))
    mul = lambda c, k: (c[0]*k, c[1]*k, c[2]*k, 1)
    bones = [('hips', None, (0, 0, hip), (0, 0, hip + .06*H)), ('spine', 'hips', (0, 0, hip + .06*H), (0, 0, hip + .17*H)),
             ('chest', 'spine', (0, 0, hip + .17*H), (0, 0, neck)), ('head', 'chest', (0, 0, neck), (0, 0, H))]
    for s, x in (('L', 1), ('R', -1)):
        bones += [(f'arm{s}', 'chest', (x*ax, 0, sh), (x*ax, 0, elb)), (f'fore{s}', f'arm{s}', (x*ax, 0, elb), (x*ax, 0, wri)),
                  (f'hand{s}', f'fore{s}', (x*ax, 0, wri), (x*ax, 0, wri - .05*H)),
                  (f'leg{s}', 'hips', (x*lx, 0, hip), (x*lx, 0, knee)), (f'shin{s}', f'leg{s}', (x*lx, 0, knee), (x*lx, 0, .05*H)),
                  (f'foot{s}', f'shin{s}', (x*lx, 0, .05*H), (x*lx, -.06*H, .02*H))]
    rig = armature(bones)

    # ---- tête : crâne rond, joues pleines, petit menton
    R = np.array([hr * .93, hr * .95, hr])
    def shape(p, q):
        q = q.copy(); z = p[2]
        if z < 0:
            k = 1 - .30 * (-z) ** 1.7; q[0] *= k; q[1] *= 1 - .20 * (-z) ** 1.6
            if p[1] < 0: q[1] -= hr * .05 * math.sin(math.pi * min(1, -z * 1.1))
        return q
    M.ellipsoid(hc, R, SK, 'head', 32, 22, shape)
    def face(x, z, off=.0):
        """Point de la surface du visage à l'aplomb de (x, z), en unités de rayon."""
        pz = max(-.98, min(.98, z)); k = 1 - .30 * (-pz) ** 1.7 if pz < 0 else 1
        px = x / (.93 * k); py = -math.sqrt(max(.0, 1 - pz*pz - px*px))
        q = shape(np.array([px, py, pz]), np.array([px, py, pz]) * R); q[0] = x * hr
        return hc + q + np.array([x * .25, -1, 0]) * off * hr
    def patch(outline, color, off):
        cx = sum(p[0] for p in outline) / len(outline); cz = sum(p[1] for p in outline) / len(outline)
        vs = [face(cx, cz, off)]; fs = []; n = len(outline)
        for r in (.5, 1): vs += [face(cx + (x-cx)*r, cz + (z-cz)*r, off) for x, z in outline]
        for j in range(n):
            a, b = 1 + j, 1 + (j+1) % n; fs += [(0, a, b), (a, a+n, b+n, b)]
        M.add(vs, fs, lin(color), 'head')
    def oval(cx, cz, rx, rz, n=20, a0=0, a1=2*math.pi): return [(cx + rx*math.cos(a0+(a1-a0)*i/n), cz + rz*math.sin(a0+(a1-a0)*i/n)) for i in range(n)]
    def stroke(pts, w, color, off):
        n = len(pts); up, dn = [], []
        for i, (x, z) in enumerate(pts):
            k = w * (.35 + .65 * math.sin(math.pi * (i + .5) / n)); up.append((x, z + k)); dn.append((x, z - k))
        vs = [face(*p, off) for p in up + dn]; M.add(vs, [(i, i+1, n+i+1, n+i) for i in range(n-1)], lin(color), 'head')
    ex, ez = .36, -.14
    for s in (-1, 1):
        if old:
            stroke([(s*(ex + d), ez + .05 - 3.4*d*d) for d in np.linspace(-.15, .15, 9)], .026, '#4a3029', .025)
        else:
            patch(oval(s*ex, ez, .135, .205), '#fffdf8', .012)
            patch(oval(s*ex*.985, ez - .012, .108, .182), '#3a2219', .018)
            patch(oval(s*ex*.985, ez - .075, .078, .10), '#8a5230', .022)
            patch(oval(s*ex*.985, ez - .01, .048, .085), '#1c0f0c', .026)
            patch(oval(s*ex + .045, ez + .085, .043, .055, 12), '#ffffff', .032)
            patch(oval(s*ex - .045, ez - .105, .022, .026, 10), '#ffffff', .032)
            stroke([(s*ex + d, ez + .215 - 2.6*d*d - (.03 if d*s > .1 else 0)) for d in np.linspace(-.165, .165, 11)], .030, '#2a1712', .030)
        stroke([(s*ex + d, ez + .40 - 1.3*d*d - s*d*.10) for d in np.linspace(-.13, .13, 7)], .020, hair if not old else '#d8d2c8', .02)
        patch(oval(s*.55, -.40, .13, .066), '#ea8b78', .022)
        # oreilles
        M.ellipsoid(hc + np.array([s*hr*.93, hr*.06, -hr*.14]), (hr*.10, hr*.15, hr*.20), SK, 'head', 12, 8)
        if wrinkles: stroke([(s*(.60+.05*i), ez - .13 - .03*i) for i in range(4)], .010, '#d79a7c', .015)
    M.ellipsoid(face(0, -.33, -.01), (hr*.045, hr*.05, hr*.04), mul(SK, .93), 'head', 10, 8)
    stroke([(d, -.555 + (2.6*d*d if smile else 0)) for d in np.linspace(-.12, .12, 9)], .024, '#8a3a30', .034)

    # ---- cheveux
    def hp(az, el, k=1.0):
        """Point sur le crâne : az 0 = devant, el 1 = sommet."""
        a = math.radians(az); r = math.sqrt(max(0, 1 - el*el)); p = np.array([math.sin(a)*r, -math.cos(a)*r, el])
        return hc + shape(p, p * R) * k
    dark = mul(HA, .80)
    if style != 'bald':
        def cap(p, q):
            back = p[1] * .5 + .5; low = -.74 if style != 'girl' else -.70
            lim = .42 * (1 - back) ** 1.2 + low * back if p[1] > -.95 else .4      # ligne d'implantation
            z = max(p[2], lim); r = math.sqrt(max(0, 1 - z*z)); n = math.hypot(p[0], p[1]) or 1
            pp = np.array([p[0]/n*r, p[1]/n*r, z]) if p[2] < lim else p
            return shape(pp, pp * R) * (1.075 if p[2] >= lim else .99)
        M.ellipsoid(hc, R, HA, 'head', 32, 22, cap)
        rs = np.random.RandomState(7)
        if style in ('boy', 'girl', 'kid'):
            fr = [(-62, .16), (-44, .24), (-27, .20), (-9, .27), (9, .19), (26, .27), (44, .20), (62, .15)]
            for k, (az, drop) in enumerate(fr):          # frange
                e0, e1 = .74, .30 - drop * .55; bend = 9 * (1 if k % 2 else -1)
                M.lock(hp(az*.55, e0, 1.05), hp(az*.95, (e0+e1)/2+.16, 1.20), hp(az + bend, e1, 1.07), hr*.185, hr*.062, HA if k % 2 else dark, 'head', up=hp(az, .4) - hc)
            for k, az in enumerate(range(80, 281, 20)):   # côtés et nuque
                e1 = (-.62 if 110 < az < 250 else -.24) if style != 'girl' else -.80
                M.lock(hp(az, .55, 1.04), hp(az, .1, 1.22), hp(az + rs.uniform(-9, 9), e1, 1.13), hr*.21, hr*.075, HA if k % 2 else dark, 'head', up=hp(az, .1) - hc)
            for k in range(9):                            # épis
                az = k * 40 + 12; M.lock(hp(az, .90, 1.02), hp(az, .80, 1.24), hp(az + 14, .52, 1.22 if style != 'girl' else 1.12), hr*.20, hr*.07, HA if k % 2 else dark, 'head', up=hp(az, .7) - hc)
            if style == 'boy': M.lock(hp(150, .97, 1.0), hp(150, .99, 1.30), hp(100, .93, 1.42), hr*.085, hr*.04, HA, 'head')
            if style == 'girl':
                for s in (-1, 1):
                    b = hp(s*118, -.10, 1.16); M.ellipsoid(b, (hr*.13,)*3, lin('#e2574c'), 'head', 10, 8)
                    M.lock(b, b + np.array([s*hr*.45, hr*.10, -hr*.25]), b + np.array([s*hr*.30, hr*.05, -hr*1.0]), hr*.19, hr*.16, HA, 'head')
        elif style == 'bun':
            M.ellipsoid(hc + np.array([0, hr*.72, hr*.78]), (hr*.36, hr*.34, hr*.32), HA, 'head', 16, 12)
            for az in (-40, -14, 14, 40): M.lock(hp(az*.3, .88, 1.05), hp(az, .66, 1.12), hp(az*2.0, .22, 1.08), hr*.25, hr*.05, HA, 'head', up=hp(az, .5) - hc)
        elif style == 'short':
            for az in range(-50, 51, 20): M.lock(hp(az, .80, 1.05), hp(az, .66, 1.16), hp(az + 8, .42, 1.09), hr*.16, hr*.05, HA, 'head', up=hp(az, .5) - hc)
    if style == 'bald':
        for s in (-1, 1): M.ellipsoid(hc + np.array([s*hr*.80, hr*.42, -hr*.10]), (hr*.20, hr*.40, hr*.28), HA, 'head', 12, 10)

    # ---- chapeaux
    if hat == 'straw' or hat == 'cone':
        ST, BD = lin('#ecc878'), lin('#b5483c'); vs, fs, cs = [], [], []; n = 32
        prof = [(1.75, .30), (1.72, .345), (1.05, .47), (1.02, .60), (.93, .95), (.70, 1.15), (.0, 1.20)] if hat == 'straw' else [(1.95, .10), (1.93, .14), (1.3, .52), (.65, .98), (.12, 1.36), (.0, 1.38)]
        prof = [(prof[0][0]*.55, prof[1][1]+.04)] + prof
        for i, (r, z) in enumerate(prof):
            for j in range(n):
                a = 2*math.pi*j/n; vs.append(hc + np.array([math.cos(a)*r*hr, math.sin(a)*r*hr + hr*.05, z*hr + .03*hr*math.sin(a*2)*(r > 1.2)]))
                cs.append(BD if hat == 'straw' and i in (4,) else mul(ST, .94 if j % 2 else 1.0))
        for i in range(len(prof)-1):
            for j in range(n): a, b = i*n+j, i*n+(j+1) % n; fs.append((a, b, b+n, a+n))
        M.add(vs, fs, lambda p, k: cs[k], 'head')
    if hat == 'towel':
        M.tube([hc + np.array([0, .02*hr, hr*z]) for z in (.40, .46, .60, .66)], [hr*.96, hr*1.10, hr*1.03, hr*.90], lin('#f4f1e8'), 'head', 24, cap=False)

    # ---- corps
    def tw(p):
        z = p[2]; a, b = hip + .06*H, hip + .17*H
        if z < b: k = smooth(a - .05*H, a + .05*H, z); return {'hips': 1-k, 'spine': k}
        k = smooth(b - .04*H, b + .05*H, z); return {'spine': 1-k, 'chest': k}
    M.tube([(0, 0, neck - .05*H), (0, -.003*H, neck + .05*H)], [.031*H, .030*H], mul(SK, .94), 'head', 12)
    g = girth; T = neck - .012*H
    wd = ax / (.098*H)
    prof = [(hip-.028*H, .100*g, .078*g), (hip-.030*H, .108*g, .085*g), (hip+.02*H, .099*g, .076*g), (hip+.075*H, .087*g, .066*g), (hip+.14*H, .084*g, .062*g), (sh-.06*H, .087*wd, .061), (sh-.022*H, .086*wd, .056), (sh+.002*H, .070*wd, .049), (sh+.018*H, .050*wd, .042), (T+.004*H, .036, .034)]
    M.tube([(0, 0, z) for z, _, _ in prof], [(a*H, b*H) for _, a, b in prof], SH, tw, 20)
    M.tube([(0, 0, T - .014*H), (0, -.002*H, T + .004*H), (0, -.002*H, T + .008*H)], [(.046*H, .044*H), (.043*H, .041*H), (.036*H, .034*H)], mul(SH, .90), 'chest', 18, cap=False)
    if sleeves == 'kimono':
        for s in (-1, 1): M.tube([(s*.040*H, -.036*H, T), (0, -.072*H*g, sh - .06*H), (-s*.045*H, -.074*H*g, hip + .13*H)], [(.010*H, .006*H)]*3, lin('#f4efe2'), tw, 8)
        M.tube([(0, 0, hip + z*H) for z in (.075, .085, .125, .135)], [(.095*g*H, .072*g*H), (.099*g*H, .076*g*H), (.099*g*H, .076*g*H), (.095*g*H, .072*g*H)], lin('#7b3f45'), tw, 20, cap=False)
    elif style != 'girl':
        for z, y in ((.03, -.0745), (.085, -.0655), (.14, -.0625)): M.ellipsoid((0, y*H*g, hip + z*H), (.006*H, .004*H, .006*H), mul(SH, .72), tw, 8, 6)
    # short, pantalon, jupe
    M.tube([(0, 0, hip + z*H) for z in (.025, .0, -.035, -.055)], [(.088*H*g, .066*H*g), (.095*H*g, .072*H*g), (.099*H*g, .076*H*g), (.070*H*g, .055*H*g)], PA, 'hips', 20)
    for s, x in (('L', 1), ('R', -1)):
        X = x*lx
        def lw(p, s=s):
            z = p[2]
            if z > knee: k = smooth(knee + .035*H, knee - .035*H, z) if False else 1 - smooth(knee - .03*H, knee + .03*H, z); return {f'leg{s}': 1-k, f'shin{s}': k}
            k = 1 - smooth(knee - .03*H, knee + .03*H, z); return {f'leg{s}': 1-k, f'shin{s}': k}
        end = {'short': knee + .035*H, 'long': .045*H, 'kimono': .06*H}[legs]
        if not skirt:
            zs = np.linspace(hip + .005*H, end, 9)
            fl = lambda z: (.044 + (.010 if legs == 'short' else -.008) * (hip - z) / (hip - end)) * H * g
            M.tube([(X*(1.0), 0, z) for z in zs] + [(X, 0, end + .004*H)], [(fl(z), fl(z)*1.04) for z in zs] + [(fl(end)*.80,)*2], PA, lw, 14)
        zs = np.linspace(hip - .03*H, .035*H, 14)
        def lr(z):
            t = (hip - z) / hip; return (.032 - .009*t + .005*math.exp(-((t-.68)/.12)**2) + .002*math.exp(-((t-.48)/.05)**2)) * H
        M.tube([(X, .004*H, z) for z in zs], [lr(z) for z in zs], SK, lw, 12)
        if legs != 'kimono': M.tube([(X, .004*H, z*H) for z in (.035, .085, .092)], [.0275*H, .0290*H, .026*H], lin('#fdfbf4'), f'shin{s}', 12)
        # chaussure et semelle
        def shoe(p, q): q = q.copy(); q[2] = max(q[2], -.026*H); q[1] *= 1.0 if p[1] > 0 else 1.18; return q
        M.ellipsoid((X, -.014*H, .036*H), (.034*H, .052*H, .032*H), SO, f'foot{s}', 18, 12, shoe)
        M.tube([(X, -.018*H, z*H) for z in (.002, .003, .014, .016)], [(.030*H, .054*H), (.036*H, .061*H), (.036*H, .061*H), (.032*H, .056*H)], lin('#f7f3e8'), f'foot{s}', 18)
        # ---- bras
        def aw(p, s=s):
            k = 1 - smooth(elb - .025*H, elb + .025*H, p[2]); return {f'arm{s}': 1-k, f'fore{s}': k}
        def sw_(p, s=s):
            k = smooth(ax - .045*H, ax - .010*H, abs(p[0])); w = aw(p); w = {n: v*k for n, v in w.items()}; w['chest'] = 1-k; return w
        A = x*ax; zs = np.linspace(sh - .01*H, wri, 12)
        M.tube([(A, 0, z) for z in zs], [(.0215 - .006*(sh - z)/(sh - wri))*H for z in zs], SK, aw, 12)
        if sleeves == 'short': S = [(ax-.050*H, sh-.012*H, .022), (ax-.030*H, sh-.012*H, .028), (ax-.010*H, sh-.020*H, .031), (ax+.001*H, sh-.040*H, .032), (ax+.005*H, sh-.070*H, .034), (ax+.008*H, sh-.102*H, .038), (ax+.008*H, sh-.099*H, .027)]
        elif sleeves == 'kimono': S = [(ax-.050*H, sh-.012*H, .022), (ax-.030*H, sh-.012*H, .029), (ax-.010*H, sh-.020*H, .033), (ax+.001*H, sh-.045*H, .035), (ax+.003*H, elb, .042), (ax+.004*H, wri+.03*H, .056), (ax+.004*H, wri+.034*H, .034)]
        else: S = [(ax-.050*H, sh-.012*H, .022), (ax-.030*H, sh-.012*H, .028), (ax-.010*H, sh-.020*H, .031), (ax+.001*H, sh-.045*H, .031), (ax+.001*H, elb, .030), (ax, wri+.02*H, .027), (ax, wri+.022*H, .020)]
        M.tube([(x*a, 0, z) for a, z, _ in S], [r*H for *_, r in S], SH, sw_, 14, cap=False)
        M.ellipsoid((A, -.002*H, wri - .020*H), (.017*H, .025*H, .031*H), SK, f'hand{s}', 14, 10)
        M.ellipsoid((A - x*.004*H, -.024*H, wri - .012*H), (.009*H, .010*H, .018*H), SK, f'hand{s}', 10, 8)
    if skirt:
        n = 24; pr = [(.02, .097, .074), (-.02, .112, .092), (-.10, .135, .118), (-.17, .152, .136), (-.165, .12, .11)]
        def skw(p):
            k = smooth(hip - .02*H, hip - .16*H, p[2]) if False else 1 - smooth(hip - .16*H, hip - .02*H, p[2]); t = smooth(-.05*H, .05*H, p[0])
            return {'hips': 1 - k*.6, 'legL': k*.6*t, 'legR': k*.6*(1-t)}
        M.tube([(0, 0, hip + z*H) for z, *_ in pr], [(a*H*g, b*H*g) for _, a, b in pr], PA, skw, n)
    if apron:
        AP = lin(apron); vs, fs = [], []
        rows = [(sh-.05*H, .055, .071), (hip+.15*H, .062, .074), (hip+.07*H, .085, .076), (hip, .092, .081), (hip-.09*H, .092, .086), (hip-.16*H, .090, .088)]
        for z, w, y in rows:
            for k in range(9): t = -1 + k/4; vs.append((t*w*H*g, -(y*g + .004)*H*math.sqrt(max(0, 1-.42*t*t)), z))
        for i in range(len(rows)-1):
            for k in range(8): a = i*9+k; fs.append((a, a+1, a+10, a+9))
        M.add(vs, fs, AP, tw)
    if pack:                                                # cartable
        PK = lin(pack); by = .105*H; vs, fs = [], []
        def box(c, r, col, bevel=.35):
            def f(p, q):
                e = 5.0; n = sum(abs(p[i])**e for i in range(3)) ** (1/e); return p / n * np.array(r)
            M.ellipsoid(c, r, col, 'chest', 24, 16, f)
        box((0, by, sh - .085*H), (.080*H, .042*H, .098*H), PK)
        box((0, by + .010*H, sh - .045*H), (.083*H, .042*H, .062*H), mul(PK, .86))
        box((0, by + .053*H, sh - .098*H), (.012*H, .005*H, .016*H), lin('#f2cf7a'))
        for x in (-1, 1):
            M.tube([(x*.052*H, .055*H, sh+.0*H), (x*.054*H, .02*H, sh+.022*H), (x*.056*H, -.025*H, sh+.012*H), (x*.058*H, -.062*H, sh-.03*H), (x*.062*H, -.068*H, sh-.09*H), (x*.074*H, -.040*H, sh-.14*H), (x*.074*H, .03*H, sh-.155*H), (x*.06*H, .07*H, sh-.15*H)],
                   [(.011*H, .006*H)]*8, mul(PK, .80), 'chest', 8, up=(0, -.5, 1))
    M.build(name, rig); export(os.path.join(OUT, name + '.glb'))
    if '--preview' in sys.argv:
        import bpy
        sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'VERTEX'
        sc.display.shading.show_object_outline = True; sc.render.resolution_x = 1500; sc.render.resolution_y = 900; sc.view_settings.view_transform = 'Standard'
        cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.collection.objects.link(cam); sc.camera = cam
        cam.data.type = 'ORTHO'; cam.data.ortho_scale = H * 2.0
        src = bpy.data.objects[name]
        for k, ang in enumerate((35, 150)):
            for o in (rig,):
                d = src.copy(); d.data = src.data; d.modifiers.clear(); d.parent = None; d.location.x = (-.62, .62)[k]*H; d.rotation_euler.z = math.radians(ang); bpy.context.collection.objects.link(d)
        cam.location = (0, -5, H*.52); cam.rotation_euler = (math.pi/2, 0, 0)
        sc.render.filepath = os.path.join(sys.argv[-1], name + '.png'); bpy.ops.render.render(write_still=True)

AD = dict(H=1.6, heads=5.3)
CAST = {
    'boy': dict(pack='#9c4632'),
    'enfant': dict(H=1.14, style='short', hair='#2c2322', shirt='#e8b84a', pants='#5a6b4a', shoes='#3f6fa0'),
    'fille': dict(H=1.12, style='girl', hair='#6a3f2c', shirt='#fdf6ee', pants='#d8606a', shoes='#a33f3a', skirt=True),
    'papi': dict(H=1.46, heads=4.8, style='bald', hair='#ece8e0', shirt='#7d8f86', pants='#6a5d52', shoes='#5a4636', sleeves='long', legs='long', old=True, wrinkles=True, skin='#f0c3a0'),
    'mamie': dict(H=1.38, heads=4.6, style='bun', hair='#dcd8d4', shirt='#8a6f9c', pants='#6d5a80', shoes='#5a4636', sleeves='kimono', legs='kimono', old=True, wrinkles=True, apron='#f6f1e4', skin='#f2c8a8', girth=1.08),
    'fermier': dict(**AD, style='short', hair='#2f2826', shirt='#5f82a8', pants='#4a5568', shoes='#3a4a3c', sleeves='long', legs='long', hat='cone', skin='#e2ac82', girth=1.05),
    'fermiere': dict(H=1.52, heads=5.1, style='bun', hair='#3a2c28', shirt='#d98a78', pants='#5d6b58', shoes='#3a4a3c', sleeves='long', legs='long', hat='straw', apron='#efe6cf', skin='#eab892'),
    'eleveur': dict(**AD, style='short', hair='#7a5236', shirt='#c9574a', pants='#46648a', shoes='#6b4a34', sleeves='long', legs='long', hat='straw', skin='#ecbd98', girth=1.14),
    'marchand': dict(**AD, style='short', hair='#2a2322', shirt='#f7f2e6', pants='#3c4656', shoes='#3a3230', sleeves='short', legs='long', hat='towel', apron='#35507e', girth=1.12),
    'marchande': dict(H=1.52, heads=5.1, style='bun', hair='#4a3026', shirt='#e6a9a0', pants='#5a4a58', shoes='#4a3530', sleeves='long', legs='long', apron='#fbf6ea'),
    'pecheur': dict(**AD, style='short', hair='#8d8a86', shirt='#d9cfae', pants='#6d7a5a', shoes='#4a4038', sleeves='short', legs='long', hat='straw', skin='#dda77e'),
    'glacier': dict(**AD, style='short', hair='#50382c', shirt='#8fd0d4', pants='#f3ecdc', shoes='#c9503f', sleeves='short', legs='long', hat='straw'),
}
if __name__ == '__main__':
    want = [a for a in sys.argv[sys.argv.index('--')+1:] if a in CAST] or list(CAST)
    for n in want: person(n, **CAST[n])
