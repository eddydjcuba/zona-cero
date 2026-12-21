"""Zona Cero • Patrol 4x4. Run blender -b -P art/rover.py from the project root.
Coordinates in metres, X across, Y towards the radiator, Z up.
"""
import bpy
import bmesh
import os
from math import cos, sin, pi, tau
from mathutils import Vector, Euler

bpy.ops.wm.read_factory_settings(use_empty=True)
V = Vector
palette = {
    'Enamel':'a6a48b', 'Roof':'c5c0a6', 'Steel':'575b55', 'Tire':'242522',
    'Gasket':'16191a', 'Glass':'354950', 'Rim':'afa990', 'Lens':'f1e3bd',
    'Amber':'ee8225', 'Brake':'a02718', 'Canvas':'886340', 'Case':'5d5e44'
}
parts = {k:([],[]) for k in palette}


def loft(key, rings):
    """Connected rings with solid end caps."""
    verts, faces = parts[key]
    n, start = len(rings[0]), len(verts)
    for j, ring in enumerate(rings):
        p = len(verts)
        verts.extend((x,-y,z) for x,y,z in ring)
        if j:
            for i in range(n):
                a, b = p+i, p+(i+1)%n
                faces.append((a-n, b-n, b, a))
    faces.append(list(range(start,start+n))[::-1])
    faces.append(list(range(p,p+n)))


def shell(key, levels):
    # A series of horizontal rounded rectangles describe the stampings.
    rings = []
    for z, half, back, front, radius in levels:
        pts = []
        for j, (x,y) in enumerate([(half-radius,front-radius),
                                  (radius-half,front-radius),
                                  (radius-half,back+radius),
                                  (half-radius,back+radius)]):
            for i in range(6):
                a = pi/2*(j+i/5)
                pts.append((x+radius*cos(a),y+radius*sin(a),z))
        rings.append(pts)
    loft(key, rings)


def box(key, p, size, angle=(0,0,0), bevel=0.):
    rot = Euler(angle).to_matrix()
    a,b,c = [n*.5 for n in size]
    r = min(bevel, .92*min(a,b,c))
    rings = []
    for z,d in ([(-c,.03),(-c+r*.72,.95),(-c+r,1),(c-r,1),(c-r*.72,.95),(c,.03)]
                if r else [(-c,0),(c,0)]):
        ring = []
        for j,(x,y) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
            for i in range(4 if r else 1):
                t = (j+i/3)*pi*.5
                ring.append(V(p)+rot@V((x*(a-r)+d*r*cos(t),y*(b-r)+d*r*sin(t),z)))
        rings.append(ring)
    loft(key,rings)


def turned(key, p, axis, profile, n=32):
    normal = V(axis).normalized()
    u = normal.orthogonal().normalized()
    v = normal.cross(u)
    radial = [u*cos(tau*i/n)+v*sin(tau*i/n) for i in range(n)]
    loft(key, [[V(p)+normal*depth+r*ray for ray in radial] for depth,r in profile])


def bar(key, a, b, r, n=10):
    axis = V(b)-V(a)
    turned(key,a,axis,[(0,r),(axis.length,r)],n)


def pipe(key, points, radius):
    for a,b in zip(points,points[1:]):
        bar(key,a,b,radius)


def wheel(p, axis):
    # Sidewall followed by a recessed dished rim.
    c, out = V(p), V(axis)
    u, v = V((-out.y,out.x,0)), V((0,0,1))
    turned('Tire',p,axis,[(-.145,.259),(-.154,.312),(-.138,.357),(-.108,.383),
                         (-.072,.391),(.087,.391),(.124,.382),(.148,.344),
                         (.159,.31),(.151,.254),(.14,.216)],48)
    turned('Rim',p,axis,[(.141,.234),(.164,.233),(.168,.219),(.146,.204),
                        (.148,.174),(.177,.138),(.187,.097)],40)
    turned('Steel',p,axis,[(.186,.082),(.203,.075),(.214,.062)],16)
    for j in range(10):
        ray = u*cos(tau*j/10)+v*sin(tau*j/10)
        turned('Gasket',c+ray*.167,out,[(.137,.031),(.166,.026)],12)
        if j%2==0:
            turned('Steel',c+ray*.11,out,[(.18,.017),(.198,.016)],6)
    for j in range(36):
        t = tau*j/36
        ray = u*cos(t)+v*sin(t)
        tangent = v*cos(t)-u*sin(t)
        for side in [-1,1]:
            rings=[]
            for dist, length in [(.371,.03),(.403,.023)]:
                rings.append([c+ray*dist+out*side*a+tangent*(b+a*.23+.012*side)
                              for a,b in [(.005,-length),(.135,-length),
                                          (.135,length),(.005,length)]])
            loft('Tire',rings)


# Chassis with a deep recess behind each wheel.
box('Gasket',(0,.075,.508),(1.39,3.72,.45),bevel=.08)
box('Enamel',(0,.055,.636),(1.836,1.58,.53),bevel=.054)
for y in [-1.77,1.936]:
    box('Steel',(0,y,.666),(1.83,.212,.44),bevel=.085)
for y in [-1.207,1.325]:
    bar('Steel',(-.832,y,.39),(.832,y,.39),.103)
    for s in [-1,1]:
        wheel((s*.852,y,.393),(s,0,0))
        for material,x0,x1,r0,r1 in [('Gasket',.713,1.01,.424,.498),
                                      ('Enamel',.86,1.022,.462,.514)]:
            rings=[]
            for i in range(29):
                a=pi*i/28
                rings.append([(x*s,y+r*cos(a),.407+r*sin(a)) for x,r in
                              [(x0,r0),(x1,r0),(x1+.012,(r0+r1)*.5),(x1,r1),(x0,r1)]])
            loft(material,rings)
        box('Tire',(.839*s,y-.461,.339),(.283,.031,.315),(.112,0,0))
        for j in [-1,1]:
            box('Enamel',(.805*s,y+j*.509,.658),(.229,.109,.458),bevel=.035)

wheel((0,-1.968,1.06),(0,-1,0))
shell('Enamel',[(.846,.882,-1.863,1.996,.149),(.912,.934,-1.884,2.015,.117),
                (1.065,.926,-1.88,1.999,.128),(1.109,.887,-1.865,1.965,.152),
                (1.128,.854,-1.844,1.941,.151)])
# Hood, pressed shoulders and cowl air intake.
shell('Gasket',[(1.116,.716,.977,1.944,.078),(1.135,.715,.978,1.94,.081)])
shell('Enamel',[(1.134,.707,.976,1.933,.081),(1.151,.672,.99,1.921,.082),
                (1.181,.604,1.09,1.886,.096),(1.19,.427,1.119,1.865,.104)])
for j in range(17):
    box('Gasket',(.058*(j-8),1.073,1.178),(.027,.092,.017))
shell('Glass',[(1.12,.871,-1.846,1.019,.103),(1.736,.759,-1.754,.528,.084)])
shell('Gasket',[(1.71,.779,-1.775,.577,.091),(1.747,.787,-1.791,.596,.097)])
shell('Roof',[(1.742,.806,-1.81,.605,.107),(1.773,.809,-1.815,.596,.116),
              (1.817,.772,-1.787,.556,.141),(1.835,.649,-1.731,.491,.141)])
for i in range(-3,4):
    box('Roof',(i*.166,-.574,1.833),(.052,1.907,.021),bevel=.01)

for s in [-1,1]:
    # Pillars and rubber seals. Front corner follows the windshield rake.
    for y,top,r in [(-1.784,-1.688,.104),(-1.164,-1.112,.058),
                    (-.362,-.375,.058),(.953,.48,.081)]:
        bar('Gasket',(s*.851,y,1.121),(s*.744,top,1.742),r)
        bar('Enamel',(s*.874,y,1.112),(s*.767,top,1.75),r*.77)
    bar('Gasket',(s*.874,.709,1.115),(s*.806,.71,1.515),.016)
    box('Steel',(s*.892,-.404,1.102),(.038,2.699,.046),bevel=.016)
    box('Gasket',(s*.927,.061,.62),(.035,1.44,.083),bevel=.011)
    box('Rim',(s*.948,.061,.638),(.01,1.43,.012))
    box('Steel',(s*.913,.058,.343),(.207,1.429,.082),bevel=.037)
    for y in [-.354,.727]:
        box('Gasket',(s*.92,y,.746),(.035,.014,.664))
    for y in [-.893,-.198]:
        box('Gasket',(s*.932,y,1.005),(.03,.206,.069),bevel=.014)
        box('Rim',(s*.958,y,1.013),(.032,.157,.022),bevel=.01)
    bar('Steel',(.857*s,.759,1.192),(1.015*s,.711,1.253),.024)
    box('Gasket',(1.005*s,.736,1.308),(.177,.113,.179),bevel=.049)
    box('Glass',(1.005*s,.68,1.308),(.15,.01,.144),bevel=.005)
    box('Amber',(.929*s,1.722,.99),(.022,.115,.043),bevel=.01)
    box('Brake',(.724*s,-1.885,.94),(.21,.075,.284),bevel=.029)
    # Wiper arm and blade converge at a different angle.
    x=.386*s
    bar('Steel',(x-.252,1.037,1.147),(x,.939,1.264),.013)
    bar('Gasket',(x-.276,.976,1.212),(x+.266,.896,1.308),.016)
    # Roof rails with rubber feet.
    for y in [-1.54,-.653,.318]:
        box('Gasket',(s*.629,y,1.878),(.076,.19,.116),bevel=.025)
    pipe('Steel',[(s*.629,y,z) for y,z in
                  [(-1.68,1.806),(-1.577,1.944),(.36,1.944),(.465,1.806)]],.032)
for y in [-1.491,-1.083,-.676,-.27,.176]:
    bar('Steel',(-.725,y,1.951),(.725,y,1.951),.024)
box('Case',(-.105,-1.029,2.107),(1.012,.745,.273),bevel=.077)
box('Case',(-.105,-1.029,2.205),(1.034,.772,.066),bevel=.032)
for x in [-.44,.219]:
    box('Gasket',(x,-1.029,2.112),(.047,.786,.283),bevel=.018)
    box('Rim',(x,-.627,2.127),(.054,.023,.06))
turned('Canvas',(0,-.407,2.109),(1,0,0),[(-.539,.096),(-.522,.13),(-.376,.137),
       (-.303,.124),(-.109,.134),(.156,.143),(.301,.122),(.468,.138),(.546,.111)])
for x in [-.306,.289]:
    bar('Gasket',(x,-.407,2.109),(x+.036,-.407,2.109),.139)

# Front fascia, louvres, headlight buckets, indicators and impact guard.
for y in [2.016,-1.869]:
    box('Gasket',(0,y,.491),(1.957,.211,.228),bevel=.079)
    box('Steel',(0,y,.567),(1.951,.218,.062),bevel=.026)
box('Gasket',(0,2.003,.855),(1.7,.061,.385),bevel=.029)
for i in range(8):
    box('Steel',(0,2.045,.708+.041*i),(1.034,.025,.016))
for i in range(-4,5):
    box('Steel',(i*.109,2.041,.848),(.016,.022,.302))
for s in [-1,1]:
    pt=(s*.681,2.036,.865)
    turned('Rim',pt,(0,1,0),[(-.036,.156),(.023,.153),(.046,.13)])
    turned('Lens',pt,(0,1,0),[(.046,.119),(.057,.102),(.065,.072),(.071,.04)])
    for i in range(-4,5):
        box('Rim',(.681*s+.022*i,2.105-.001*i*i,.866),(.004,.004,.142))
    box('Amber',(s*.855,2.006,.874),(.077,.076,.184),bevel=.031)
    box('Steel',(s*.424,2.11,.547),(.065,.096,.251),bevel=.021)
    box('Gasket',(s*.74,2.121,.485),(.205,.026,.106),bevel=.012)
    box('Lens',(s*.74,2.137,.485),(.139,.019,.061),bevel=.009)
pipe('Steel',[(x,2.121,z) for x,z in [(-.429,.59),(-.393,.863),(-.337,.926),
                                      (.337,.926),(.393,.863),(.429,.59)]],.03)
box('Rim',(0,2.137,.487),(.434,.031,.113),bevel=.012)
for i in range(-3,4):
    box('Gasket',(.047*i,2.155,.49),(.024,.009,.053))

# Each object shares its origin with the vehicle for projection in Godot.
for name,(verts,faces) in parts.items():
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    bm=bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    for f in bm.faces:
        f.smooth=True
    for edge in bm.edges:
        edge.smooth=edge.calc_face_angle(pi)<.64
    bm.to_mesh(data)
    bm.free()
    data.update()
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=[(c/255)**2.2 for c in bytes.fromhex(palette[name])]+[1.]
    data.materials.append(mat)
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('models/rover.glb'),export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('art/Rover.blend'))
