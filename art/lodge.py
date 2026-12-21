"""Blender 4.5 — modular architecture for the existing 8 × 6 m footprints.
From project root: blender -b -P art/lodge.py. Metres, front +Y here, +Z in Godot.
"""
from math import sin, cos, pi, atan
from mathutils import Euler, Vector
import os
import random
import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(88489)
r = rng.uniform
groups = {}
exports = []
ink = '242728'
steel = '6b6c61'
trim = 'a29475'
wood = '664b38'
sides = [-1, 1]


def pt(x, y, h):
    return Vector((x, -y, h))


def solid(v, f, colour, kind):
    verts, faces, colours = groups.setdefault(kind, ([], [], []))
    n = len(verts)
    verts.extend(v)
    diffuse = [(k/255)**1.87 for k in bytes.fromhex(colour)]
    tone = r(.92, 1.06)
    for poly in f:
        faces.append(tuple(i+n for i in poly))
        colours.append([x*tone for x in diffuse]+[1.])


def box(x, y, h, a, b, c, col, kind='Wood', rot=(0, 0, 0)):
    m = Euler(rot).to_matrix() if isinstance(rot, tuple) else rot
    v = [pt(x,y,h) + m @ Vector((i*a/2, j*b/2, k*c/2))
         for k in sides for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))]
    solid(v, [(3,2,1,0), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)], col, kind)


def pipe(a, b, rad, col=steel, kind='Zinc', tip=None):
    u, v = pt(*a), pt(*b)
    m = (v-u).to_track_quat('Z', 'Y').to_matrix()
    ring = [m @ Vector((cos(i*pi/8),sin(i*pi/8),0)) for i in range(16)]
    pts = [u+q*rad for q in ring]+[v+q*(tip if tip is not None else rad) for q in ring]
    faces = [list(reversed(range(16))), list(range(16,32))]
    faces.extend((j,(j+1)%16,16+(j+1)%16,16+j) for j in range(16))
    solid(pts,faces,col,kind)


def export(name):
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    for kind, (v, f, palette) in groups.items():
        mesh = bpy.data.meshes.new(kind+'_'+name)
        mesh.from_pydata(v, [], f)
        mesh.update()
        colors = mesh.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER')
        for poly, rgb in zip(mesh.polygons, palette):
            for i in poly.loop_indices:
                colors.data[i].color = rgb
        obj = bpy.data.objects.new(mesh.name,mesh)
        collection.objects.link(obj)
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('models/lodge_'+name+'.glb'),
        use_selection=True, export_materials='NONE', export_vertex_color='ACTIVE',
        export_all_vertex_colors=True, export_active_vertex_color_when_no_material=True, export_yup=True)
    for obj in collection.objects:
        obj.select_set(False)
        obj.location = (len(exports)%3*11, len(exports)//3*9, 0)
    exports.append(name)
    groups.clear()


# Rafters, gable cladding, ornaments, deep eaves and gutters.
A = atan(.416)
def rise(y):
    return 4.35-abs(y)*.416


for s in sides:
    box(0,1.755*s,3.51,8.93,3.8,.162,'382f29',rot=(s*A,0,0))
    for i in range(14):
        y = s*(.12+i*.235)
        height = rise(y)-2.94
        box(4*s,y,2.745+height*.5,.18,.231,height,wood)
        box(-4*s,y,2.745+height*.5,.18,.231,height,wood)
    for i in range(17):
        x = -4.36+i*.545
        box(x,3.253*s,2.733,.099,.72,.142,wood,rot=(s*A,0,0))
        box(x,3.426*s,2.654,.115,.202,.095,'8a6b4d',rot=(s*A,0,0))
        box(x,3.615*s,2.78,.051,.175,.155,'504439','Zinc')
    box(0,3.507*s,2.815,9,.106,.242,'513d30')
    pipe((-4.52,3.609*s,2.797),(4.52,3.609*s,2.797),.075,'554a3e')
    for j in sides:
        box(4.47*j,1.77*s,3.57,.128,3.94,.213,wood,rot=(s*A,0,0))
        box(4.54*j,1.77*s,3.648,.045,3.94,.096,trim,rot=(s*A,0,0))
    box(4.135*s,0,2.756,.112,6.87,.176,'93755c')
    box(4.233*s,0,3.36,.092,1.015,.82,ink)
    for i in range(8):
        box(4.306*s,0,3.06+i*.087,.138,.873,.041,'89725c',rot=(0,.44*s,0))
    for j in sides:
        box(4.31*s,.48*j,3.36,.138,.074,.89,trim)
        box(4.31*s,0,3.36+.396*j,.138,1.09,.077,trim)
        box(4.251*s,1.24*j,3.128,.14,1.58,.139,'775a46',rot=(-.47*j,0,0))
export('frame')

# Split shakes, staggered courses, ridge cap and occasional missing tiles.
for s in sides:
    for row in range(16):
        y = .112+row*.221
        x = -4.46
        while x<4.459:
            w = min(r(.218,.38),4.46-x)
            if w>.02 and r(0,1)>.009:
                offset = y+r(-.012,.012)
                box(x+w*.5,s*offset,rise(offset)+r(-.007,.007),
                    w-.008,.275,.048,rng.choice(['a38a71','92765e','967560','897263','796457']),
                    'Slate',(s*(A+.094),r(-.04,.04),r(-.012,.012)))
            x += w
    for j in range(23):
        box(-4.29+j*.39,.095*s,4.396,.387,.266,.048,'978477','Slate',(s*A,0,0))
export('slate')

for s in sides:
    for i in range(15):
        x = -4.14+.591*i
        box(x,s*1.757,3.62,.59,3.813,.036,'998579','Sheet',(s*A,0,0))
        box(x+.289,s*1.757,3.657,.034,3.816,.062,'b7a188','Sheet',(s*A,0,0))
    box(0,.097*s,4.401,9.09,.266,.05,'907666','Sheet',(s*A,0,0))
export('tin')

# Stove stack, staggered courses of brick and rain hood.
box(0,0,.545,.518,.494,1.21,'958771','Masonry')
for i in range(12):
    for j in sides:
        for k in sides:
            box(.126*k+.039*(-1)**i,.234*j,.028+i*.096,.248,.079,.086,
                rng.choice(['8f5441','693e31','795044','9e6250']),'Masonry')
            box(.235*j,.106*k,.028+i*.096,.09,.201,.086,'864934','Masonry')
box(0,0,.04,.87,.836,.105,'49443b','Zinc',(A,0,0))
box(0,0,1.19,.703,.692,.13,'7a6d5a','Masonry')
pipe((0,0,1.23),(0,0,1.737),.183,ink)
for j in sides:
    pipe((.184*j,0,1.657),(.184*j,0,1.895),.017)
pipe((0,0,1.85),(0,0,2.035),.31,'534637',tip=.041)
export('stack')

# Projecting attic window, pitched lead roof.
box(0,1.75,3.82,1.398,1.51,1.14,wood)
for i in range(8):
    box(0,1.75,4.411+.066*i,1.411-.177*i,1.52,.075,'836950')
for s in sides:
    box(.43*s,1.735,4.649,1.1,1.99,.138,'504639','Zinc',(0,.614*s,0))
    box(.43*s,2.741,4.649,1.12,.096,.155,trim,rot=(0,.614*s,0))
    for i in range(4):
        box(.43*s,1.01+i*.45,4.744,1.095,.043,.052,steel,'Zinc',(0,.614*s,0))
    box(s*.546,2.56,3.984,.098,.166,.827,trim)
    box(0,2.56,3.984+.401*s,1.29,.20,.092,trim)
    for j in sides:
        box(.234*s,2.528,3.984+.183*j,.425,.034,.325,'405664','Glass')
box(0,2.57,3.984,.041,.048,.719,trim)
box(0,2.58,3.984,.97,.048,.042,trim)
export('dormer')

# Photovoltaic modules on aluminium rails.
def pitched(x, d, offset, a, b, c, col, kind='Zinc'):
    box(x,1.73+d*cos(A)+offset*sin(A),rise(1.73)-d*sin(A)+offset*cos(A),
        a,b,c,col,kind,(A,0,0))

for s in sides:
    pitched(0,.72*s,.127,6.263,.061,.135,steel)
for i in range(5):
    x = (i-2)*1.24
    pitched(x,0,.191,1.2,2.12,.079,'9a9b91')
    pitched(x,0,.235,1.145,2.06,.021,'192527','Glass')
    for u in range(6):
        for v in range(10):
            pitched(x+(u-2.5)*.187,(v-4.5)*.201,.252,.18,.194,.014,
                    rng.choice(['1c2f40','223748','2a4054']),'Glass')
export('solar')
pitched(0,0,.143,.51,2.23,.105,'eee8d7','Paint')
pitched(0,0,.152,2.23,.51,.105,'eeeadb','Paint')
export('clinic')

# High-frequency metalwork, rainwater pipes, thin cable and glazing.
for s in sides:
    x=3.829*s
    pipe((x,3.612,2.802),(x,3.612,2.437),.076)
    pipe((x,3.612,2.437),(x,3.326,2.202),.071)
    pipe((x,3.326,2.202),(x,3.326,.245),.066)
    pipe((x,3.326,.245),(x,3.587,.106),.072)
    for z in [.53,1.95,2.186]:
        pipe((x,3.326,z),(x,3.326,z+.069),.08,ink)
    for j in sides:
        for k in sides:
            box(s*2.6+j*.275,3.274,1.52+k*.241,.506,.012,.441,'33454b','Glass')
def wire(t):
    return (4.284,2.757*(2*t-1),2.594-.26*sin(t*pi))
for i in range(12):
    pipe(wire(i/12),wire((i+1)/12),.014,ink)
export('front')
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('art/Lodge.blend'))
