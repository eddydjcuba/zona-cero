"""Bake short-range anatomical occlusion and facial masks into the adult GLBs.
Run with Blender's Python after adults.py. Only rest-space attributes change.
"""
import json,math,struct
from pathlib import Path
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

def smooth(a,b,x):
    u=max(0.,min(1.,(x-a)/(b-a)))
    return u*u*(3.-2.*u)

def bake(path):
    blob=path.read_bytes()
    n=struct.unpack_from('<I',blob,12)[0]
    g=json.loads(blob[20:20+n])
    data=bytearray(blob[n+28:])
    def values(idx):
        a=g['accessors'][idx]
        view=g['bufferViews'][a['bufferView']]
        fmt='<'+{5123:'H',5125:'I',5126:'f'}[a['componentType']]*{'VEC3':3,'SCALAR':1}[a['type']]
        start=view.get('byteOffset',0)+a.get('byteOffset',0)
        size=struct.calcsize(fmt)
        assert view.get('byteStride',size)==size
        return list(struct.iter_unpack(fmt,data[start:start+size*a['count']]))
    points=[]
    triangles=[]
    parts=[]
    for mesh in g['meshes']:
        for p in mesh['primitives']:
            key=g['materials'][p['material']]['name'].split('_')[0]
            if key not in ['head','lower','upper','hands','boots','Hair','Briefs','Binding','Stitch']:continue
            attr=p['attributes']
            assert 'COLOR_0' not in attr,'Rebuild with adults.py first'
            pts=values(attr['POSITION'])
            base=len(points)
            points.extend(pts)
            indices=[v[0]+base for v in values(p['indices'])]
            triangles.extend(zip(*[iter(indices)]*3))
            if key in ['head','lower','upper','hands','boots','Hair']:parts.append((key,attr,pts))
    tree=BVHTree.FromPolygons(points,triangles,all_triangles=True)
    rays=[]
    for i in range(28):
        y=1.-(i+.5)/14
        r=math.sqrt(1.-y*y)
        rays.append(Vector((r*math.cos(i*2.39996),y,r*math.sin(i*2.39996))))
    for key,attr,pts in parts:
        colors=bytearray()
        # UV seams share positions. Only true open edges get a softer strand mask.
        border=set()
        if key=='Hair':
            from collections import Counter
            edges=Counter()
            primitive=next(p for m in g['meshes'] for p in m['primitives'] if p['attributes'] is attr)
            ids=[v[0] for v in values(primitive['indices'])]
            for a,b,c in zip(*[iter(ids)]*3):
                for j,k in ((a,b),(b,c),(c,a)):
                    edges[tuple(sorted((pts[j],pts[k])))]+=1
            border={v for pair,n in edges.items() if n==1 for v in pair}
        for pos,normal in zip(pts,values(attr['NORMAL'])):
            x,y,z=pos
            normal=Vector(normal)
            origin=Vector(pos)+normal*.0017
            radius=.042 if key=='head' else .061
            blocked=0.
            for ray in rays:
                weight=normal.dot(ray)
                if weight<=.05:continue
                d=tree.ray_cast(origin,ray,radius)[3]
                if d is not None:blocked+=weight*(1.-d/radius)
            ao=1.-min(.62,blocked*.101)
            flux=0.
            flush=stubble=0.
            if key=='head':
                flush=math.exp(-((abs(x)-.039)/.028)**2-((y-1.525)/.017)**2)*smooth(.086,.123,z)
                # Vary surface oil independently from blood flow or beard coverage.
                front=smooth(.097,.129,z)
                nose=math.exp(-(x/.017)**2-((y-1.533)/.023)**2)
                brow=math.exp(-(x/.049)**2-((y-1.577)/.020)**2)
                lips=math.exp(-(x/.025)**4-((y-1.493)/.006)**2)
                flux=front*min(1.,.9*nose+.62*brow+.96*lips)
                flush=min(1.,flush+front*(.35*nose+.75*lips))
                # Thin hair cards should not bake an opaque shadow into the forehead.
                ao+=.55*(1.-ao)*smooth(1.562,1.586,y)*front
                if path.stem.endswith(('bruno','dario')):
                    jaw=smooth(1.519,1.485,y)*smooth(1.413,1.46,y)
                    lip=math.exp(-((y-1.492)/.013)**2-(x/.029)**4)
                    sideburn=smooth(.044,.064,abs(x))*smooth(1.562,1.504,y)
                    stubble=max(jaw,sideburn)*smooth(.034,.092,z)*(1.-lip)
                    stubble*=.88 if 'bruno' in path.stem else .56
            if key=='Hair':
                flush=float(pos in border)
                stubble=smooth(1.54,1.66,y)
            colors.extend((int(255*ao),int(255*flush),int(255*stubble),int(255-210*flux)))
        g['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(colors),target=34962))
        data.extend(colors)
        attr['COLOR_0']=len(g['accessors'])
        g['accessors'].append(dict(bufferView=len(g['bufferViews'])-1,componentType=5121,normalized=True,count=len(pts),type='VEC4'))
    g['buffers'][0]['byteLength']=len(data)
    js=json.dumps(g,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(data),len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
    print(path.name,len(points),flush=True)

for name in ['bruno','ines','dario','vera']:bake(Path('models')/('adult_'+name+'.glb'))
