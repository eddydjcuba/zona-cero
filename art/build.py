"""Zona Cero • Arquitectura, utilería y vegetación originales.
Ejecutar Blender -b -P art/build.py desde la raíz del proyecto."""
import bpy, random, math, os
from mathutils import Vector, Euler
from math import sin, cos, pi
bpy.ops.wm.read_factory_settings(use_empty=True)
out=os.path.abspath('models')
random.seed(43)
R=random.uniform
parts=[]
def tone(rgb,k=1):
    return [min(1,(u/255)**1.24*k) for u in bytes.fromhex(rgb)]+[1]
def mesh(verts,faces,color):
    base=len(V)
    V.extend(verts)
    for f in faces:
        F.append([n+base for n in f])
        C.append(tone(color,R(.92,1.07)))
def start():
    global V,F,C
    V,F,C=[],[],[]
def end(name):
    m=bpy.data.meshes.new(name)
    m.from_pydata(V,[],F)
    m.update()
    attr=m.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER')
    for i,p in enumerate(m.polygons):
        for j in p.loop_indices: attr.data[j].color=C[i]
    o=bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o
    o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out,name+'.glb'),use_selection=True,export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_active_vertex_color_when_no_material=True,export_yup=True)
    o.select_set(False)
    o.location=(len(parts)%5*12,len(parts)//5*12,0)
    parts.append(o)
def at(points,p,r):
    rot=Euler(r).to_matrix()
    return [rot@Vector(v)+Vector((p[0],-p[1],p[2])) for v in points]
def box(x,y,z,a,b,c,col,r=(0,0,0)):
    pts=[(i*a/2,j*b/2,k*c/2) for k in [-1,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    mesh(at(pts,(x,y,z),r),[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],col)
def cyl(x,y,z,a,b,h,col,n=12,r=(0,0,0),jitter=0):
    pts=[(cos(i*2*pi/n)*s*R(1-jitter,1+jitter),sin(i*2*pi/n)*s*R(1-jitter,1+jitter),k*h/2+R(-jitter,jitter)*h*.3) for k,s in [(-1,a),(1,b)] for i in range(n)]
    faces=[list(reversed(range(n))),list(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh(at(pts,(x,y,z),r),faces,col)

# All dimensions in metres. A single vertex colour mesh per prefab.
from mathutils import Quaternion
choice=random.choice
def beam(a,b,w,c):
    u=Vector((a[0],-a[1],a[2]))
    v=Vector((b[0],-b[1],b[2]))
    mid=(u+v)*.5
    box(mid.x,-mid.y,mid.z,w,w,(v-u).length,c,(v-u).to_track_quat('Z','Y').to_euler())
def hull(rings,c):
    vs=[]
    for z,a,b,y in rings:
        clip=min(.125,b*.28,a*.28)
        vs.extend([(x,-y+dy,z) for x,dy in [(a-clip,-b),(a,-b+clip),(a,b-clip),(a-clip,b),(-a+clip,b),(-a,b-clip),(-a,-b+clip),(-a+clip,-b)]])
    fs=[tuple(reversed(range(8))),tuple(range(len(vs)-8,len(vs)))]
    for i in range(0,len(vs)-8,8):
        for j in range(8):
            k=(j+1)%8
            fs.append((i+j,i+k,i+k+8,i+j+8))
    mesh(vs,fs,c)
def rust(x,y,z,w,h,n=12):
    for j in range(n):
        a=R(.04,.18)
        box(x+R(-w,w),y+R(-h,h),z,a,R(.02,.07),.008,choice(['62422f','995536','b77843','564438']),(0,0,R(-.4,.4)))

start()
# Abandoned rescue truck with weathered glass and roof gear.
ink='252b2a'
paint='77806d'
hull([(.33,.87,1.96,0),(.55,1.01,2.13,0),(.94,.99,2.09,0),(1.035,.942,2.03,0)],paint)
box(0,0,.39,1.85,3.87,.24,ink)
hull([(1.024,.937,1.57,-.48),(1.67,.842,1.224,-.65)],'344649')
hull([(1.65,.87,1.27,-.65),(1.737,.888,1.28,-.65),(1.782,.793,1.22,-.65)],'c4bda0')
box(0,1.562,1.055,1.6,.88,.064,'778578')
rust(0,1.54,1.094,.71,.38,28)
for i in [-1,1]:
    for y in [-1.8,-.87,.026,.572]:
        beam((i*.92, y if y!=.572 else 1.055,1.05),(i*.831,y,1.65),.083,paint)
    box(i*.997,0,.728,.042,3.88,.067,'c9bb94')
    box(i*.99,.04,.84,.035,.022,.38,ink)
    box(i*1.067,.853,1.173,.21,.125,.213,'3a4037')
    box(0,2.134*i,.51,2.09,.178,.17,'424542')
    box(0,2.15*i,.602,2.09,.145,.043,'787568')
    box(i*.83,-2.12,.85,.22,.07,.24,'a62919')
    box(i*.61,-.64,1.842,.058,2.04,.091,'313638')
    for j in [-1,1]:
        cyl(i*.92,1.345*j,.425,.424,.424,.35,'242523',14,(0,pi/2,0))
        for r,off,c in [(.272,1.098,'454438'),(.202,1.116,'948975'),(.124,1.138,'4b4638'),(.06,1.156,'aea284')]:
            cyl(i*off,1.345*j,.425,r,r,.031,c,10,(0,pi/2,0))
        for k in [-1,1]:
            box(i*1.013,1.345*j+.415*k,.695,.143,.14,.405,ink,(k*j*.12,0,0))
        box(i*.982,1.345*j,.91,.216,.95,.087,ink)
        box(i*1.018,.57*j,.946,.065,.186,.037,'403932')
    cyl(i*.738,2.121,.834,.188,.188,.077,ink,12,(pi/2,0,0))
    cyl(i*.738,2.166,.834,.133,.133,.055,'d8b980' if i>0 else '615439',12,(pi/2,0,0))
    beam((i*.74,1.061,1.073),(i*.41,.875,1.309),.024,'29272a')
    box(i*.517,1.874,1.112,.08,.26,.047,ink)
for i in range(10):box(-.504+i*.112,2.132,.834,.064,.036,.278,ink)
box(0,2.233,.501,.54,.032,.131,'d1bb94')
for y in [-1.55,-1.05,-.55,-.05,.31]:
    box(0,y,1.905,1.58,.058,.06,ink)
box(0,-1.09,2.092,1.22,.79,.36,'5b5642')
for i in [-.42,.42]:
    box(i,-1.09,2.092,.058,.811,.378,ink)
cyl(0,-.44,2.101,.19,.19,1.3,'8d5734',10,(0,pi/2,0))
end('wagon')

start()
# Salvaged crates and hazard drums
box(0,0,.535,2.14,1.4,1.07,'57432e')
for n in range(9):
    box(-.976+n*.244,0,1.098,.234,1.36,.064,choice(['867052','937449','957853']))
for i in [-1,1]:
    for z in [.12,1.01]:
        box(0,i*.7,z,2.23,.07,.155,'90704a')
        box(i*1.09,0,z,.07,1.385,.149,'90714c')
    for j in [-1,1]:
        box(i*1.01,j*.7,.585,.154,.09,.82,'987749')
        for z in [.19,.91]:box(i*1.02,j*.748,z,.045,.023,.048,ink)
    box(0,i*.74,.58,2.046,.075,.117,'a88854',(0,.39,0))
    box(i*.84,0,.575,.107,1.578,1.125,'43443b')
    box(i*.84,0,1.14,.124,1.47,.028,'626251')
    box(.46,i*.772,.706,.411,.023,.207,'ceba90')
    for n in range(3):box(.42,i*.787,.646+.052*n,.22,.013,.023,ink)
box(-.37,-.16,1.25,.675,.54,.201,'484c39')
box(-.37,-.16,1.367,.718,.568,.041,'5a644b')
for i in [-.6,-.14]:box(i,-.16,1.269,.07,.582,.25,'342c25')
end('crate')
start()
for x,y,c in [(-.31,-.28,'8a3d30'),(.32,.29,'4f6562')]:
    cyl(x,y,.55,.395,.395,1.1,c)
    for z in [.025,.312,.79,1.085]:cyl(x,y,z,.41,.41,.047,'443e33')
    cyl(x,y,.57,.401,.401,.159,'c4b48c')
    cyl(x+.2,y,1.12,.072,.072,.04,'242824')
    rust(x,y,1.106,.22,.2,9)
end('barrel')
start()
hull([(.022,2.75,.334,0),(.27,2.75,.324,0),(.52,2.75,.182,0),(.997,2.75,.171,0)],'938d7c')
for i in [-1,1]:
    for j in range(12):
        box(-2.49+j*.45,i*.186,.759,.221,.024,.422,'292a27' if j%2 else 'db9532',(0,.26,0))
    cyl(i*2.37,0,1.044,.132,.132,.09,'3c322b')
    cyl(i*2.37,0,1.143,.092,.081,.166,'ff641d')
    for j in range(24):
        box(R(-2.53,2.53),i*.332,R(.06,.237),R(.03,.24),.023,.027,'524c41')
end('barrier')

start()
for i in range(5):
    x,y=R(-.46,.46),R(-.28,.28)
    r=R(.43,.71)
    cyl(x,y,.342,r,.327,R(.74,1.662),choice(['79776a','686b65','737565']),6,(R(-.27,.27),R(-.3,.3),0),.22)
for i in range(12):
    a=R(0,2*pi)
    cyl(cos(a)*.93,sin(a)*.77,.075,R(.132,.28),.097,.2,'77725f',6,jitter=.19)
end('rock')

# Pine boughs with drooping branch tips, uneven whorls, lit upper fans.
def sprig(origin,angle,length,width,dz,col):
    d=Vector((cos(angle),sin(angle),0))
    r=Vector((-sin(angle),cos(angle),0))
    u=Vector((0,0,1))
    p=Vector(origin)
    tip=p+d*length+dz*u
    mid=p+d*length*.46+dz*.44*u
    left=mid+r*width-.12*u
    right=mid-r*width-.12*u
    mesh([p,right,mid+u*width*.31,left,tip],[(0,1,2),(0,2,3),(1,4,2),(2,4,3),(0,3,4),(0,4,1)],col)
for k in range(3):
    start()
    cyl(0,0,3.52,.208,.043,7.04,'523d2c',8)
    for n in range(9):
        a=R(0,pi*2)
        beam((0,0,.53),(cos(a)*.64,sin(a)*.64,.015),.095,'473523')
    for l in range(9):
        z=2.13+.565*l
        rad=(1.93-l*.161)*R(.91,1.09)
        col=[['233931','254635','33513d','426046','617044'],['203431','28483e','2b5449','396453','547452'],['473b22','79512a','a76021','be7329','d59234']][k]
        cyl(0,0,z+.23,rad*.473,.069,1.31,col[l//2],8,jitter=.205)
        for n in range(7):
            a=n*2*pi/7+l*1.48+R(-.16,.16)
            length=rad*R(.78,1.12)
            tint=col[min(4,(l+random.randint(0,1))//2)]
            fall=R(-.62,-.18)*length
            sprig((0,0,z+.27),a,length,length*.288,fall,tint)
            for j in [-1,1]:
                sprig((cos(a)*length*.34,sin(a)*length*.34,z+.28+fall*.29),a+j*.39,length*.672,length*.194,fall*.93,tint)
            if n%2==0:
                sprig((cos(a)*length*.27,sin(a)*length*.27,z+.49+fall*.16),a-.15,length*.565,length*.143,fall*.65,col[min(4,l//2+1)])
    end('fir'+str(k))

# Patched corrugated panels, gutters, roof vent, flue.
start()
for i in [-1,1]:
    a=.395
    box(0,1.73*i,3.52,8.98,3.84,.18,'493933',(i*a,0,0))
    for j in range(12):
        x=-4.07+j*.74
        for m in [0,1]:
            off=.94+m*1.91
            y=i*off*cos(a)
            z=4.369-off*sin(a)
            panel=choice(['735048','795643','805247','65433a','815548','945d46'])
            if (m,j) in [(0,2),(1,10)]:panel='5d6b66'
            box(x,y,z,.732,1.91,.055,panel,(i*a,0,0))
            for dx in [-.28,-.094,.094,.28]:
                box(x+dx,y,z+.045,.031,1.885,.063,'95694e' if panel!='5d6b66' else '869084',(i*a,0,0))
            for n in range(4):
                streak=R(-.73,.73)
                box(x+R(-.316,.316),y+i*streak*cos(a),z+.037-streak*sin(a),R(.036,.119),R(.095,.43),.01,choice(['60433a','a05d39','60543b']),(i*a,0,0))
    box(0,i*3.51,2.814,9.06,.145,.206,'443931')
    box(0,i*3.595,2.824,9.11,.072,.07,'787560')
    for j in range(14):
        box(i*3.99,0,2.811+j*.098,.17,6.29-j*.44,.111,'59483b')
    for j in range(5):
        box(i*4.11,0,3.17+j*.09,.06,.784,.053,'272c29')
    for j in [-1,1]:
        box(j*4.437,1.75*i,3.641,.12,3.88,.19,'665a4b',(i*a,0,0))
box(0,0,4.419,9.09,.232,.196,'785143')
box(-2.2,-1.35,4.27,.68,.75,1.84,'685143')
box(-2.2,-1.35,5.19,.85,.9,.18,'483832')
for i in range(6):box(-2.2,-1.35,4.26+i*.15,.695,.76,.025,'59453b')
cyl(-2.2,-1.35,5.41,.241,.225,.44,ink)
end('roof')

# Segmented cabins: wall elements can be cut away without hiding props behind them.
def creeper(x,y,z,n):
    for i in range(n):
        base=x+R(-.42,.42)
        for j in range(random.randint(3,15)):
            px=base+sin(i+1.73*j)*.079
            py=y+R(-.08,.08)
            pz=z-j*.119
            r=R(.064,.158)
            c=choice(['4a572f','4b693a','63723d','748347','394c36','a78232'])
            cyl(px,py,pz,r,r*.65,.054,c,5,(R(-1,1),R(-.8,.8),R(0,pi)))
def pane(x,y,s,boarded):
    box(x,y,1.52,1.345,.114,1.294,'2c2d28')
    box(x,y+.065*s,1.52,1.183,.034,1.115,'192827')
    for i in [-1,1]:
        for j in [-1,1]:
            box(x+i*.275,y+.094*s,1.52+j*.241,.506,.021,.441,choice(['253735','344548','273638']))
        box(x+i*.595,y+.118*s,1.52,.085,.135,1.27,'857559')
        box(x,y+.099*s,1.52+i*.523,1.24,.151,.072,'93836b')
    box(x,y+.099*s,1.52,1.19,.102,.073,'9a8767')
    box(x,y+.134*s,1.52,.06,.102,1.16,'937c5f')
    box(x,y+.115*s,.87,1.455,.356,.096,'8a6b48')
    if boarded:
        for i in range(2):
            box(x,y+(.207+i*.066)*s,1.2+i*.4,1.59,.065,.165,'906442' if i else '6f533b',(0,.151 if i else -.283,0))
def wall(name,w):
    start()
    box(0,0,1.42,w,.27,2.754,'493c30')
    for j in range(12):
        col=choice(['6b6852','726951','716c54','787155','625f49','777057'])
        box(0,0,.394+j*.21,w,.315,.194,col,(.053,0,0))
    for j in range(int(w*6)):
        box(R(-w*.458,w*.458),.17,.421+random.randint(0,10)*.21+R(-.04,.04),R(.041,.169),.011,R(.015,.054),'594734')
    box(0,0,.195,w,.388,.39,'545348')
    for i in [-1,1]:
        box(i*(w*.5-.079),0,1.408,.154,.429,2.808,'503e2e')
        box(i*(w*.5-.079),0,.336,.177,.457,.201,'383936')
        box(0,0,2.695,w,.407,.18,'44392b')
    if w>=5:
        for i in [-1,1]:
            for s in [-1,1]:pane(i*w*.25,.155*s,s,s==1 and i==1)
        box(0,-.239,1.56,1.167,.167,.899,'61472d')
        box(0,-.345,1.56,1.013,.06,.77,'baaa7b')
        for i in [-1,1]:
            for j in [-1,1]:box(.24*i,-.387,1.58+.177*j,.369,.012,.246,'9d885e')
    elif name=='porch':
        pane(0,.156,1,True)
        pane(0,-.156,-1,False)
        creeper(-.63,.251,2.621,7)
        for k in range(6):
            cyl(-.841+k*.294,.289,.313,.259,.214,R(.37,.591),'52583a',7,jitter=.22)
    else:
        # breaker panel, conduit and faded safety placards
        box(-.309,.252,1.47,.58,.272,.757,'343e3a')
        box(-.309,.409,1.47,.485,.064,.68,'535c55')
        for i in range(4):box(-.309,.45,1.633+i*.041,.281,.031,.022,'282e2d')
        box(-.312,.456,1.383,.17,.031,.114,'cc7920')
        for x in [-.445,-.32]:
            cyl(x,.284,1.34,.032,.032,2.64,'5d5645',6)
        box(.396,.193,1.617,.48,.055,.654,'b1a381',(0,.12,0))
        box(.388,.229,1.748,.417,.022,.109,'9f462b',(0,.12,0))
        for j in range(3):box(.401,.23,1.634-j*.081,.27,.022,.027,'473e31',(0,.12,0))
        creeper(.61,.28,2.62,6)
    end(name)
for name,w in [('back',8.3),('wing',6),('porch',2.8),('service',2)]:wall(name,w)
start()
# hand-made station awning & two metal lanterns
for i in [-1,1]:
    box(i*1.282,0,1.197,.194,.455,2.394,'49382d')
    box(i*1.282,.19,1.953,.249,.278,.447,'313331')
    box(i*1.282,.366,1.978,.209,.221,.297,'ffc254')
    box(i*1.282,.366,2.149,.311,.269,.094,'2f3129')
    for j in [-1,1]:box(i*1.282+j*.081,.478,1.972,.028,.045,.291,ink)
box(0,.018,2.396,3.376,.411,.729,'302c24')
box(0,.256,2.393,3.331,.092,.599,'213933')
for i in [-1,1]:
    box(0,.324,2.396+i*.272,3.332,.058,.035,'cbb67c')
    for x in [-1.54,1.54]:box(x,.342,2.396+i*.195,.064,.047,.051,'b4a476')
box(0,.166,.1,2.437,.83,.165,'75624a')
end('gateway')
start()
# Utility mast, transformer, insulators, lamp with a peaked hood.
cyl(0,0,3.224,.159,.093,6.448,'5d4937',9)
for k in range(2):
    z=5.42+k*.658
    box(0,0,z,.149,1.922,.151,'4a4033')
    for i in [-1,1]:
        beam((0,0,z-.56),(0,i*.62,z),.074,'45423a')
        cyl(0,.801*i,z+.143,.072,.072,.253,'333b39',7)
        for n in range(3):cyl(0,.801*i,z+.101+n*.069,.108,.108,.031,'768780',8)
cyl(0,-.29,4.5,.259,.253,.865,'56594b',10)
for z in [4.073,4.841,4.922]:cyl(0,-.29,z,.29,.29,.061,'423f36',10)
for z in [.33,.577,.844,1.125]:cyl(0,0,z,.171,.171,.123,'bf8528',8)
beam((0,0,3.763),(0,1.21,4.167),.09,'414639')
beam((0,0,3.228),(0,.751,4.008),.056,'414639')
cyl(0,1.186,4.049,.338,.099,.24,'45493f')
cyl(0,1.186,3.921,.217,.231,.102,'f8bf70')
end('pole')
start()
for i in [-1,1]:
    for n in range(4):
        box(i*2.61,0,.195+n*.34,.192,.3,.343,'5c4934')
    box(i*2.61,0,1.401,.271,.365,.124,'675640')
for j in range(3):
    box(0,0,.311+j*.403,5.417,.108,.164,'7a6042')
for i in range(15):
    x=-2.33+i*.338
    if i in [1,6,10]:continue
    h=R(.947,1.363)
    box(x,.12,h*.5,.269,.113,h,choice(['7e6846','9c805a','856a4d','8a7152']),(0,R(-.084,.084),0))
    box(x,.192,.691,.034,.021,.046,ink)
beam((-.821,.229,.232),(1.99,.229,1.092),.142,'6a4e38')
creeper(-1.37,.222,1.142,6)
end('fence')

# Interior furnishings hugging the collision planes.
start()
for i in range(4):
    z=.19+.387*i
    box(-2.539,-2.661,z,2.142,.511,.073,'715438')
    for j in range(4):
        if R(0,1)<.3:continue
        box(-3.309+j*.505,-2.64,z+.171,.419,.362,.274,choice(['806745','4e5843','6c4836','7c785c']))
for x in [-3.604,-1.5]:
    box(x,-2.425,.865,.073,.071,1.677,'454338')
for i in range(6):
    box(-3.679,1.423+i*.151,.342,.441,.138,.391,'614e37')
box(-3.68,1.81,.607,.463,1.013,.176,'756041')
box(-3.65,1.898,.728,.419,.778,.086,'958669')
for i in range(8):
    box(R(-2,2),R(-1.877,1.87),.146+i*.001,R(.182,.318),R(.18,.48),.006,'b4a175',(0,0,R(-pi,pi)))
end('interior')
start()
box(0,0,.029,.437,.437,.055,'302e29')
cyl(0,0,.068,.2,.186,.044,'3e3631',24)
for j in range(7):
    z=[.085,.215,.278,.346,.434,.496,.582,.615]
    a,b=z[j:j+2]
    cyl(0,0,(a+b)/2,.204-.26*a,.204-.26*b,b-a,'c64e1d' if j%2==0 else 'c9c7af',32)
cyl(0,0,.611,.053,.055,.018,'b44219',28)
cyl(0,0,.621,.037,.037,.005,'2a231f',24)
end('cone')
# Scavenged supplies. Retain distinct profiles and accent colours at map scale.
for gun in ['rifle','shotgun']:
    start()
    hull([(.0,.648,.235,0),(.136,.655,.246,0),(.158,.622,.243,0)],'5d5c41')
    box(0,0,.173,1.258,.418,.026,'484b42')
    for j in range(-15,16):
        box(.037*j,0,.188,.015,.393,.011,'535448')
    for s in [-1,1]:
        box(0,s*.225,.16,1.218,.024,.073,'727253')
        for j in range(-4,5):
            box(.081*j,s*.244,.068,.021,.014,.082,'4e503e')
        for j in [-1,1]:
            box(.579*s,.205*j,.108,.093,.058,.141,'31352c')
            box(.579*s,.205*j,.18,.031,.027,.012,'807e69')
    box(0,.286,.089,.27,.024,.031,'2c312d')
    for s in [-1,1]:box(s*.126,.27,.089,.016,.067,.025,'888470')
    for i in [-1,1]:
        box(i*.432,0,.071,.062,.514,.149,'262c2a')
        box(i*.432,.254,.084,.082,.02,.066,'ad9563')
        box(i*.611,0,.164,.048,.472,.066,'6e6c56')
    for k in range(5):box(-.21+k*.036,-.162,.209,.025,.115,.026,'cb9e4b')
    box(-.185,.016,.229,.38,.142,.09,ink)
    box(-.295,.071,.234,.059,.189,.059,'392d20',(0,0,-.34))
    box(-.359,-.004,.223,.19,.069,.049,'574636',(0,0,-.1))
    box(-.567,-.013,.22,.018,.158,.087,'292c28')
    for j in range(10):
        box(-.333+j*.022,.013,.278,.012,.046,.009,'585652')
    cyl(-.175,.016,.281,.015,.015,.008,'908368',14)
    for j in range(6):
        box(.059+.032*j,-.004,.282,.013,.104,.011,'33332d')
    box(-.468,-.013,.22,.193,.15,.083,'77442a')
    box(.104,.006,.236,.33,.112,.083,'5f422a' if gun=='shotgun' else '333935')
    cyl(.37,-.027,.24,.026,.026,.393,ink,8,(0,pi/2,0))
    if gun=='rifle':
        box(-.09,.124,.235,.081,.149,.059,'292f30')
        cyl(-.167,-.107,.244,.04,.04,.203,ink,8,(0,pi/2,0))
    else:cyl(.36,.029,.244,.029,.029,.407,ink,8,(0,pi/2,0))
    end('drop_'+gun)
start()
for x,y,c in [(-.124,.04,'b23a1c'),(.121,-.057,'929742')]:
    cyl(x,y,.165,.122,.122,.325,c,16)
    for h in [.028,.165,.313]:cyl(x,y,h,.125,.125,.041,'c0ac7e',16)
    cyl(x,y,.331,.113,.111,.014,'a5a394',16)
    cyl(x,y,.344,.09,.09,.009,'878677',24)
    cyl(x+.039,y,.351,.033,.033,.008,'414340',22)
    box(x-.003,y,.358,.069,.021,.009,'bcc4b1')
    for j in range(6):
        cyl(x,y,.086+.013*j,.123,.123,.003,'937050',24)
end('drop_food')
start()
for x,y in [(-.113,.031),(.121,-.041)]:
    cyl(x,y,.19,.116,.112,.361,'537884',14)
    cyl(x,y,.404,.114,.056,.09,'a1b4b0')
    cyl(x,y,.471,.052,.051,.071,'3f6eb3')
    for i in range(4):cyl(x,y,.052+i*.094,.12,.12,.019,'bdd7d1')
    cyl(x,y,.199,.122,.122,.157,'36618a',24)
    for j in range(2):
        cyl(x,y,.169+j*.011,.124,.124,.004,'dee2d8',24)
    for j in range(4):
        cyl(x,y,.451+j*.012,.055,.055,.004,'284576',24)
end('drop_water')
start()
hull([(.0,.275,.228,0),(.241,.284,.231,0),(.32,.269,.22,0)],'802d20')
box(0,0,.332,.456,.359,.024,'a33e2d')
box(0,0,.351,.262,.088,.012,'f7e3c5')
box(0,0,.353,.085,.261,.011,'f7e3c5')
box(0,.226,.193,.278,.053,.051,'e5d7b6')
for x in [-.181,.181]:box(x,.231,.205,.051,.023,.091,'292e2b')
end('drop_med')
start()
box(0,0,.167,.564,.374,.322,'58613b')
box(0,0,.339,.592,.412,.073,'6d7147')
box(0,.209,.199,.381,.01,.083,'ceae61')
box(0,0,.398,.269,.048,.054,ink)
for i in range(5):cyl(.028*i,.277,.028,.022,.021,.15,'cb9e4b',7,(pi/2,0,0))
end('drop_ammo')
start()
box(0,0,.127,.571,.712,.221,'454a3e')
for i in [-1,1]:
    box(.196*i,-.412,.13,.084,.293,.148,'6b6a50')
    box(.172*i,.084,.269,.205,.384,.146,'65634a')
    box(.172*i,.084,.321,.217,.063,.067,'342c26')
end('drop_armor')
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('art/ZonaCero.blend'))
