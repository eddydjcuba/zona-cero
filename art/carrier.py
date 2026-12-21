"""Original removable chest equipment. Fit in the same coordinates as athletes.py."""
import bpy, bmesh
from pathlib import Path
from math import atan2, hypot
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
mats=[]
for name,col in [('Canvas','505443'),('Trim','30352c'),('Strap','686a53'),('Buckle','242823'),('Loop','888470'),('Signal','b98448')]:
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=[(c/255)**2.2 for c in bytes.fromhex(col)]+[1]
    p.inputs['Roughness'].default_value=.78
    mats.append(m)
mesh=bpy.data.meshes.new('Carrier')
model=bpy.data.objects.new('Carrier',mesh)
bpy.context.collection.objects.link(model)
for m in mats:mesh.materials.append(m)
bm=bmesh.new()
def pad(i,x,y,z,w,d,h,r=.004,angle=0):
    from mathutils import Matrix, Vector
    verts=bmesh.ops.create_cube(bm,size=1.)['verts']
    edges={e for v in verts for e in v.link_edges}
    for v in verts:
        v.co=Matrix.Rotation(angle,3,'X')@Vector((v.co.x*w,v.co.y*d,v.co.z*h))+Vector((x,y,z))
        for f in v.link_faces:f.material_index=i
    bmesh.ops.bevel(bm,geom=list(edges),offset=min(r,min(w,d,h)*.39),segments=3,affect='EDGES',material=i)
def band(i,x,y,z,u,v,width,depth):
    pad(i,x,(y+u)/2,(z+v)/2,width,depth,hypot(u-y,v-z)+.011,.006,atan2(y-u,v-z))
# Padded carriers, reinforcement tape, small stitched channels, ID tabs.
for side,yy in [(-1,-.163),(1,.095)]:
    pad(1,0,yy,1.164,.294,.041,.295,.018)
    pad(0,0,yy+side*.016,1.164,.277,.023,.274,.011)
    for row in range(5):
        h=1.059+row*.036
        pad(2,0,yy+side*.029,h,.263,.006,.021,.002)
        for i in range(-3,4):
            pad(1,i*.037,yy+side*.033,h,.003,.003,.021,.001)
    pad(1,0,yy+side*.029,1.256,.162,.008,.055)
    pad(4,0,yy+side*.034,1.256,.14,.003,.037)
    for i in range(3):
        pad(3,-.048+i*.013,yy+side*.036,1.256,.007,.003,.026)
for sign in [-1,1]:
    x=sign*.103
    band(0,x,-.161,1.284,-.092,1.389,.061,.028)
    band(0,x,-.092,1.389,-.03,1.414,.061,.028)
    band(0,x,-.03,1.414,.057,1.392,.061,.028)
    band(0,x,.057,1.392,.095,1.287,.061,.028)
    band(2,x,-.18,1.29,-.111,1.391,.042,.008)
    pad(3,x,-.15,1.332,.056,.021,.035,.004,-.57)
    pad(2,x,-.163,1.339,.035,.01,.015,.003,-.57)
    pad(0,sign*.151,-.03,1.097,.035,.271,.132,.012)
    for z in [1.06,1.105,1.148]:
        pad(2,sign*.17,-.03,z,.008,.256,.022)
    pad(3,sign*.17,-.104,1.099,.013,.045,.095)
for i in [-1,0,1]:
    x=i*.083
    pad(1,x,-.216,1.108,.077,.047,.149,.009)
    pad(0,x,-.23,1.098,.074,.036,.122,.009)
    pad(2,x,-.246,1.14,.072,.012,.055,.004)
    pad(3,x,-.254,1.118,.025,.009,.034)
    pad(5,x,-.26,1.106,.017,.005,.014)
bm.to_mesh(mesh)
bm.free()
mesh.update()
bpy.ops.export_scene.gltf(filepath=str(Path.cwd()/'models'/'carrier.glb'),export_format='GLB',export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=str(Path.cwd()/'art'/'Carrier.blend'))
