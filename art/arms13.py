"""Original nonfunctional prop silhouettes. Run blender -b -P art/arms13.py.
X points forward. The origin is the palm anchor, shared by all three props.
"""
import bpy
from math import sin, cos, pi
from pathlib import Path
from random import Random

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(431)
out = Path.cwd() / 'models'
mats = []
for name, rgb, metal, rough in [
        ('Blued steel','343b40',.72,.41), ('Patina','646763',.63,.49),
        ('Grip','1a1b1a',.05,.82), ('Canvas','776b4f',.04,.86),
        ('Timber','79482e',.06,.51), ('Teal lens','235761',.6,.11),
        ('Paint','bd763a',.24,.59), ('Inset','090d10',.07,.54)]:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    color = [pow(c/255,2.2) for c in bytes.fromhex(rgb)] + [1]
    mat.diffuse_color = color
    p = mat.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = color
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = rough
    mats.append(mat)


def span(material, sections, power=.41, y=0):
    # Superellipse sections perpendicular to X. Per-corner colors age the edges.
    n = 20
    start = len(vertices)
    def curve(t):
        return (1 if t>=0 else -1)*pow(abs(t),power)
    def face(indices, smooth, gain):
        faces.append(indices)
        tags.append((material,smooth,gain*rng.uniform(.94,1.06)))
    for i,(x,z,w,h) in enumerate(sections):
        k = len(vertices)
        for j in range(n):
            t = j*2*pi/n
            vertices.append((x,y+w*curve(cos(t)),z+h*curve(sin(t))))
        if i:
            smooth = abs(x-sections[i-1][0])>.0015
            for j in range(n):
                a,b = k+j,k+(j+1)%n
                face((a-n,b-n,b,a),smooth,1 if smooth else 1.29)
    face(tuple(reversed(range(start,start+n))),False,.87)
    face(tuple(range(k,k+n)),False,.93)


def trim(mat,x,z,length,w,h,y=0,roundness=.42):
    a,b = x-length*.5,x+length*.5
    d = min(.002,length*.16)
    span(mat,[(a,z,.88*w,.88*h),(a+d,z,w,h),
              (b-d,z,w,h),(b,z,.88*w,.88*h)],roundness,y)


def ring(mat,x,z,length,r):
    trim(mat,x,z,length,r,r,roundness=1)


def detail(x,z,length,side,count):
    for s in [-1,1]:
        for i in range(count):
            px = x+length*rng.uniform(-.45,.45)
            pz = z+rng.uniform(-.012,.012)
            trim(rng.choice([1,2,1]),px,pz,rng.uniform(.002,.011),.00045,.00055,side*s)


def build(kind):
    short = kind=='pistol'
    pump = kind=='shotgun'
    tip = {'pistol':.19,'rifle':.665,'shotgun':.779}[kind]
    # Palm, heel and side panels.
    trim(2,0,.0,.051,.018,.064)
    trim(0,-.004,-.064,.057,.02,.007)
    for i in range(8):
        trim(0,0,-.044+i*.01,.041,.019,.0025)
    trim(0,.042,.041,.169,.021,.019)
    if short:
        trim(0,.065,.07,.231,.02,.023)
        trim(1,.056,.091,.161,.012,.003)
        trim(2,-.027,.098,.019,.018,.007)
        trim(1,.153,.098,.01,.004,.005)
        for i in range(7):
            trim(2,-.041+i*.008,.068,.004,.021,.015)
        trim(2,.096,.015,.067,.015,.01)
        detail(.085,.068,.158,.02,11)
    else:
        wood = 4 if pump else 3
        # Worn shoulder pad, wrapped cheek piece and stitched seam.
        span(wood,[(-.266,.018,.021,.061),(-.222,.029,.025,.052),
                   (-.135,.039,.024,.039),(-.093,.058,.016,.022),
                   (-.015,.055,.017,.024)])
        trim(2,-.271,.018,.018,.024,.063)
        trim(2,-.193,.072,.104,.027,.013)
        for x in [-.239,-.161]:
            trim(3,x,.028,.016,.027,.052)
        ring(0,(.16+tip)/2,.07,tip-.16,.014 if pump else .011)
        trim(0,.068,.065,.265,.025,.033)
        trim(1,.093,.079,.123,.026,.007)
        detail(.066,.059,.223,.025,14)
        if pump:
            ring(0,.34,.032,.376,.017)
            trim(4,.276,.03,.193,.029,.033)
            for i in range(11):
                trim(4,.204+i*.014,.03,.007,.031,.034)
            for i in range(6):
                trim(1,.223+i*.096,.087,.009,.009,.005)
            trim(0,.486,.093,.543,.009,.003)
            trim(6,.737,.099,.013,.004,.006)
        else:
            span(2,[(.067,-.116,.016,.012),(.079,-.061,.019,.081),
                    (.122,-.055,.019,.077),(.153,-.095,.017,.024)])
            for i in range(4):
                trim(0,.082+i*.011,-.05,.006,.02,.068)
            trim(3,.107,-.104,.072,.021,.014)
            trim(0,.326,.056,.317,.027,.042)
            for i in range(13):
                x=.187+i*.023
                trim(7,x,.075,.014,.028,.006)
                trim(1,x,.041,.014,.028,.003)
            for i in range(3):
                trim(3,.256+i*.021,.056,.018,.03,.045)
            trim(0,.201,.101,.493,.013,.007)
            for i in range(33):
                trim(0,-.029+i*.014,.11,.008,.018,.004)
            for x in [.014,.125]:
                trim(1,x,.124,.023,.022,.017)
            span(2,[(-.059,.152,.023,.023),(-.037,.152,.023,.023),
                    (-.018,.152,.017,.017),(.115,.152,.017,.017),
                    (.167,.152,.032,.032),(.208,.152,.032,.032)],1)
            for x,r in [(-.043,.025),(.015,.022),(.125,.022),(.197,.034)]:
                ring(0,x,.152,.017,r)
            ring(5,.208,.152,.003,.027)
            ring(5,-.059,.152,.003,.019)
            trim(0,.079,.174,.027,.014,.012,roundness=.83)
            ring(0,.59,.07,.033,.017)
        for x in [tip-.04,tip-.016]:
            ring(0,x,.07,.019,.0185)
    ring(0,tip-.007,.07,.012,.015)
    ring(7,tip-.001,.07,.002,.009)


for row,kind in enumerate(['pistol','rifle','shotgun']):
    vertices,faces,tags = [],[],[]
    build(kind)
    mesh = bpy.data.meshes.new(kind)
    mesh.from_pydata(vertices,[],faces)
    for mat in mats:
        mesh.materials.append(mat)
    color = mesh.color_attributes.new(name='Wear',type='FLOAT_COLOR',domain='CORNER')
    for f,(index,smooth,gain) in zip(mesh.polygons,tags):
        f.material_index=index
        f.use_smooth=smooth
        for j in f.loop_indices:
            v = min(1,.88*gain*rng.uniform(.91,1.08))
            color.data[j].color=(v,v,v,1.)
    mesh.update()
    obj = bpy.data.objects.new(kind,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out/('held_'+kind+'.glb')),
                              export_vertex_color='ACTIVE', export_yup=True,
                              use_selection=True)
    obj.select_set(False)
    obj.location.y=row*.26
bpy.ops.wm.save_as_mainfile(filepath=str(Path.cwd()/'art/Equipment.blend'))
