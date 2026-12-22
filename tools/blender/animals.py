"""Chats, vaches, chèvres, poules, l'esprit de la forêt et la baleine du ciel. Pièces séparées : le jeu les anime."""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, props
from props import *
K = {}
def part(kind, name, at): K.setdefault(kind, {})[name] = [at[0], at[2], -at[1]]; return P(f'{kind}_{name}')
def eye(p, c, r, side=0):
    p.ball(c, (r, r*.45, r*1.25), '#241814', seg=10, rings=7); p.ball((c[0]+r*.3, c[1]-r*.42, c[2]+r*.45), (r*.36, r*.2, r*.36), '#ffffff', seg=6, rings=5)
def animals():
    W = '#f7f1e6'
    b = part('cat', 'body', (0,0,.17)); b.ball((0,0,0), (.075,.15,.075), W, TINT); b.ball((0,-.09,.01), (.068,.075,.078), W, TINT); b.ball((0,-.03,-.035), (.055,.12,.045), W)
    h = part('cat', 'head', (0,-.17,.24)); h.ball((0,0,0), (.082,.072,.072), W, TINT); h.ball((0,-.052,-.022), (.036,.030,.026), W)
    for s in (-1,1): h.cyl((s*.048,.0,.045), .030, .055, W, TINT, r2=.003, seg=6, rt=(0,s*14,0)); eye(h, (s*.034,-.062,.008), .013); [h.rope([(s*.03,-.075,-.024),(s*.085,-.07,-.018+k*.014)], .0014, '#fffaf0', seg=3) for k in (-1,0,1)]
    h.ball((0,-.081,-.012), (.008,.005,.006), '#e98a84', seg=6, rings=5)
    for i,(x,y) in enumerate(((.04,-.10),(-.04,-.10),(.04,.10),(-.04,.10))): l = part('cat', f'leg{i}', (x,y,.15)); l.cyl((0,0,-.14), .017, .15, W, TINT, r2=.024, seg=8); l.ball((0,-.008,-.135), (.021,.027,.016), W, seg=8, rings=6)
    t = part('cat', 'tail', (0,.14,.20)); t.rope([(0,0,0),(0,.06,.03),(0,.10,.10),(0,.105,.18),(0,.085,.24)], .016, W, seg=7); t.u = [((TINT+.5)/16, .5/16)]*len(t.u); [t.ball(c, .0162, W, TINT, seg=7, rings=5) for c in ((0,.06,.03),(0,.10,.10),(0,.105,.18),(0,.085,.24))]
    b = part('cow', 'body', (0,0,.92)); b.ball((0,0,0), (.36,.72,.36), W, TINT, seg=18, rings=12); b.ball((0,-.45,.04), (.30,.34,.33), W, TINT); b.ball((0,.5,.03), (.33,.30,.33), W, TINT); b.ball((0,.32,-.30), (.15,.16,.12), '#efb0a4')
    for c, r in (((.27,-.1,.12),(.12,.24,.20)),((-.26,.25,.14),(.13,.26,.19)),((.24,.45,.02),(.12,.16,.20)),((-.22,-.42,.08),(.12,.17,.18))): b.ball(c, r, '#3d302c', seg=10, rings=8)
    h = part('cow', 'head', (0,-.82,1.18)); h.ball((0,0,0), (.17,.22,.18), W, TINT); h.ball((0,-.20,-.08), (.13,.12,.10), '#efb8aa'); h.ball((.07,-.04,.08), (.10,.12,.09), '#3d302c', seg=9, rings=7)
    for s in (-1,1): h.ball((s*.23,.04,.05), (.10,.03,.05), W, TINT, seg=8, rings=6); h.cyl((s*.10,.02,.15), .030, .13, '#e6d9b8', r2=.006, seg=7, rt=(0,s*25,0)); eye(h, (s*.135,-.12,.03), .028); h.ball((s*.045,-.31,-.06), (.018,.01,.014), '#8a5248', seg=6, rings=5)
    h.ball((0,-.10,-.25), (.05,.04,.06), '#d9a83c', seg=8, rings=6)
    for i,(x,y) in enumerate(((.20,-.46),(-.20,-.46),(.20,.50),(-.20,.50))): l = part('cow', f'leg{i}', (x,y,.72)); l.cyl((0,0,-.66), .065, .70, W, TINT, r2=.10, seg=9); l.cyl((0,-.01,-.72), .078, .10, '#4a3a34', r2=.070, seg=9)
    t = part('cow', 'tail', (0,.78,1.08)); t.rope([(0,0,0),(0,.05,-.25),(0,.03,-.55)], .018, W, seg=6); t.ball((0,.03,-.62), (.035,.035,.08), '#3d302c', seg=7, rings=6)
    b = part('goat', 'body', (0,0,.52)); b.ball((0,0,0), (.17,.34,.18), W, TINT); b.ball((0,-.22,.04), (.15,.16,.17), W, TINT); b.ball((0,0,-.06), (.16,.30,.15), W, TINT)
    h = part('goat', 'head', (0,-.38,.78)); h.rope([(0,.12,-.16),(0,0,0)], .075, W, seg=8); h.ball((0,0,0), (.085,.12,.09), W, TINT); h.ball((0,-.10,-.03), (.055,.06,.05), W); h.cyl((0,-.08,-.17), .008, .10, W, r2=.024, seg=6)
    for s in (-1,1): h.ball((s*.12,.02,.0), (.06,.02,.03), W, TINT, seg=7, rings=5); h.rope([(s*.035,.02,.07),(s*.05,.06,.16),(s*.06,.13,.20)], .015, '#8f8470', seg=6); eye(h, (s*.066,-.06,.02), .015)
    for i,(x,y) in enumerate(((.09,-.22),(-.09,-.22),(.09,.24),(-.09,.24))): l = part('goat', f'leg{i}', (x,y,.42)); l.cyl((0,0,-.40), .024, .42, W, TINT, r2=.042, seg=8); l.cyl((0,0,-.42), .028, .05, '#4a3a34', seg=8)
    t = part('goat', 'tail', (0,.33,.62)); t.ball((0,.03,.03), (.025,.05,.05), W, TINT, seg=7, rings=6)
    b = part('hen', 'body', (0,0,.20)); b.ball((0,0,0), (.085,.13,.095), W, TINT); b.ball((0,.11,.06), (.03,.07,.09), W, TINT, seg=8, rings=7); [b.ball((s*.075,.01,.0), (.025,.085,.055), W, TINT, seg=8, rings=6) for s in (-1,1)]
    h = part('hen', 'head', (0,-.10,.33)); h.rope([(0,.03,-.10),(0,0,0)], .042, W, seg=8); h.ball((0,0,0), (.045,.05,.048), W, TINT, seg=10, rings=8); h.cyl((0,-.045,-.005), .014, .035, '#eda33a', r2=.001, seg=5, rt=(90,0,0)); [h.ball((0,y,.052), (.010,.018,.022), '#d8402f', seg=6, rings=5) for y in (-.02,.008,.03)]; h.ball((0,-.045,-.035), (.010,.010,.018), '#d8402f', seg=6, rings=5); [eye(h, (s*.036,-.028,.010), .008) for s in (-1,1)]
    for i, x in enumerate((.035,-.035)): l = part('hen', f'leg{i}', (x,0,.13)); l.cyl((0,0,-.12), .007, .12, '#eda33a', seg=5); l.box((0,-.015,-.122), (.035,.05,.008), '#eda33a')
    # esprit : une grosse colline de mousse endormie, une feuille en guise de chapeau
    b = part('esprit', 'body', (0,0,0)); b.ball((0,0,1.5), (1.55,1.35,1.75), '#7fa06a', seg=28, rings=18); b.ball((0,-.42,1.12), (1.12,1.02,1.20), '#e9e6c8', seg=24, rings=14)
    for s in (-1,1): b.ball((s*.75,-.75,.18), (.42,.55,.24), '#6b8c58'); b.ball((s*1.42,-.25,1.35), (.30,.42,.72), '#7fa06a')
    for k in range(9): a = k*.7; b.ball((math.cos(a)*1.2,.25+math.sin(a)*.7,2.2+.3*math.sin(k*2)), (.22,.22,.12), '#93b873', LEAF, seg=9, rings=7); b.ball((math.cos(a+.3)*1.1,.3+math.sin(a+.3)*.7,2.45+.2*math.sin(k)), .045, ('#fff6e6','#ffd4de')[k%2], seg=6, rings=5)
    h = part('esprit', 'head', (0,-.15,2.75)); h.ball((0,0,.25), (.95,.88,.80), '#7fa06a', seg=24, rings=16); h.ball((0,-.42,.15), (.66,.52,.50), '#e9e6c8', seg=18, rings=12)
    for s in (-1,1): h.rope([(s*.27+d*.13,-.95+abs(d+s*.6)*.05,.30-.06*(1-d*d)) for d in (-1,-.5,0,.5,1)], .026, '#33402a'); h.ball((s*.41,-.83,.08), (.10,.05,.06), '#f0a48e', seg=9, rings=7)
    h.ball((0,-.96,.17), (.07,.05,.05), '#4a3a34'); h.rope([(-.10,-.94,.02),(0,-.96,-.02),(.10,-.94,.02)], .016, '#4a3a34'); h.sheet([[(x,-.1+y*.55,1.10+.10*math.cos(x*2)-.12*abs(x)-y*y*.12) for x in np.linspace(-1,1,7)*(1-abs(y)**1.6*.96)*.75] for y in np.linspace(-1,1,8)], '#5fa045', 0, .02); h.rope([(0,-.1,1.15),(.05,-.05,1.5)], .03, '#5a7a3a')
    # baleine
    b = part('baleine', 'body', (0,0,0)); b.ball((0,-1,0), (2.6,6.2,2.2), '#5f86b4', seg=30, rings=20); b.ball((0,-2.0,-.75), (2.2,5.0,1.65), '#e6eaf0', seg=26, rings=16); b.ball((0,4.2,.35), (1.1,3.2,.95), '#5f86b4', seg=18, rings=12)
    for s in (-1,1): eye(b, (s*2.28,-4.0,.05), .16); b.ball((s*2.9,-1.6,-.8), (1.5,.8,.14), '#4f749f', seg=12, rings=8)
    for k in range(24): a = k*2.4; b.ball((math.cos(a)*1.7,-1+4.2*math.sin(k*1.7)*.8,2.02-.55*abs(math.cos(a))**2-.10*abs(math.sin(k*1.7))**3*6), .07, '#fff2c4', 0, 5*0+2, seg=6, rings=5)
    t = part('baleine', 'tail', (0,6.6,.6)); [t.ball((s*1.25,1.2,0), (1.5,.75,.13), '#4f749f', seg=12, rings=8) for s in (-1,1)]; t.ball((0,.3,0), (.55,1.1,.38), '#5f86b4', seg=12, rings=8)
if __name__ == '__main__':
    reset(); props.MAT = bpy.data.materials.new('vc'); props.MAT.use_nodes = True
    nd = props.MAT.node_tree.nodes.new('ShaderNodeVertexColor'); nd.layer_name = 'Col'; props.MAT.node_tree.links.new(nd.outputs[0], next(x for x in props.MAT.node_tree.nodes if x.type == 'BSDF_PRINCIPLED').inputs['Base Color'])
    animals(); obs = [p.build() for p in ALL]; bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'animals.glb'), export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False); json.dump(K, open(os.path.join(OUT, 'animals.json'), 'w'))
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'VERTEX'; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = 1700; sc.render.resolution_y = 500
    x = {'cat': (0, 3.2), 'cow': (2.4, 1), 'goat': (4.4, 1.5), 'hen': (6, 3), 'esprit': (8.6, .62), 'baleine': (12.5, .24)}
    for o in obs: k, n = o.name.split('_'); X, s = x[k]; a = K[k][n]; o.rotation_euler.z = math.radians(-55); v = props.rot((0,0,-55)) @ np.array([a[0], -a[2], a[1]]) * s; o.location = (X+v[0], v[1], v[2]+(0 if k != 'baleine' else 1)); o.scale = (s,)*3
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 15.5; cam.location = (6.6,-60,8.2); cam.rotation_euler = (math.radians(83),0,0); sc.render.filepath = os.path.join(sys.argv[-1], 'animals.png'); bpy.ops.render.render(write_still=True)
