"""Author review models in a separate Blender scene; no Roblox export or import."""
import bpy, math, os, tempfile, json
from mathutils import Vector
from math import sin, cos, pi

PREVIEW=os.path.join(tempfile.gettempdir(),'PaddlePanic-BlenderReview')
os.makedirs(PREVIEW,exist_ok=True)
palette={'navy':'193647','teal':'24BCAE','coral':'F07852','cream':'FFF0CB','wood':'AC754B','darkwood':'704A36','sand':'EACB8D','green':'359568','lime':'8BC66B','rock':'76858A','ice':'85CDE6','snow':'EDF7FA','lava':'FF6B35','basalt':'343944','purple':'80658F','gold':'E7B449','water':'329BAE'}
materials={}
def mat(key):
    if key in materials:return materials[key]
    rgb=palette.get(key,key);color=[int(rgb[i:i+2],16)/255 for i in (0,2,4)]
    linear=[c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in color]
    m=bpy.data.materials.new('PP_'+key);m.diffuse_color=(*linear,1);m.use_nodes=True
    bs=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED');bs.inputs[0].default_value=(*linear,1);bs.inputs['Roughness'].default_value=.6
    materials[key]=m;return m

def scene(name):
    s=bpy.data.scenes.get(name)
    assert s is None or len(s.objects)==0,'Review scene already contains objects: '+name
    s=s or bpy.data.scenes.new(name);bpy.context.window.scene=s
    s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=True
    s.render.resolution_x=1500;s.render.resolution_y=1000;s.render.resolution_percentage=100
    s.world=bpy.data.worlds.new(name+'_World');s.world.use_nodes=True
    bg=next(n for n in s.world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value=(.38,.47,.56,1)
    bg.inputs[1].default_value=.5
    s.view_settings.view_transform='AgX'
    return s

def root(name,loc=(0,0,0)):
    o=bpy.data.objects.new(name,None);bpy.context.scene.collection.objects.link(o);o.location=loc;o['review_asset']=True;return o

def finish(o,name,color,parent=None):
    o.name=name;o.data.materials.append(mat(color))
    if parent:o.parent=parent
    return o

def box(name,loc,size,color,parent=None,bevel=.07):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel:
        m=o.modifiers.new('SoftEdges','BEVEL');m.width=bevel;m.segments=2
        bpy.ops.object.modifier_apply(modifier=m.name)
    return finish(o,name,color,parent)

def cone(name,loc,r1,r2,depth,color,parent=None,n=8):
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r1,radius2=r2,depth=depth,location=loc)
    return finish(bpy.context.object,name,color,parent)

def mesh(name,verts,faces,color,parent=None):
    data=bpy.data.meshes.new(name+'_mesh');data.from_pydata(verts,[],faces);data.update()
    o=bpy.data.objects.new(name,data);bpy.context.scene.collection.objects.link(o);return finish(o,name,color,parent)

def tube(name,points,r,color,parent=None):
    data=bpy.data.curves.new(name+'_curve','CURVE');data.dimensions='3D';data.resolution_u=1;data.bevel_depth=r;data.bevel_resolution=1
    sp=data.splines.new('POLY');sp.points.add(len(points)-1)
    for p,v in zip(sp.points,points):p.co=(*v,1)
    o=bpy.data.objects.new(name,data);bpy.context.scene.collection.objects.link(o);finish(o,name,color,parent)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    bpy.ops.object.convert(target='MESH');o.select_set(False);return o

def rod(name,a,b,r,color,parent=None):
    mid=(Vector(a)+Vector(b))/2;d=Vector(b)-Vector(a)
    o=cone(name,mid,r,r,d.length,color,parent);o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o

def label(text,loc,size=.4,color='cream',parent=None,flat=False):
    data=bpy.data.curves.new('SignText','FONT');data.body=text;data.align_x='CENTER';data.size=size;data.extrude=.004
    o=bpy.data.objects.new(text,data);bpy.context.scene.collection.objects.link(o);o.location=loc
    if not flat:o.rotation_euler=(pi/2,0,0)
    return finish(o,'Label_'+text,color,parent)

def camera(s,loc,target,scale):
    data=bpy.data.cameras.new('ReviewCamera');o=bpy.data.objects.new('ReviewCamera',data);s.collection.objects.link(o)
    o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();data.type='ORTHO';data.ortho_scale=scale;s.camera=o
    for name,power,pos,sz in [('Key',2200,(-8,-10,18),10),('Fill',1400,(10,3,14),8)]:
        d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=sz;l=bpy.data.objects.new(name,d);s.collection.objects.link(l);l.location=pos;l.rotation_euler=(Vector(target)-l.location).to_track_quat('-Z','Y').to_euler()

def kayak(name,loc,solo=False,color='teal'):
    p=root(name,loc)
    sections=[(-5.75,.02),(-5.2,.65),(-4.2,1.38),(-2.7,1.92),(-1.2,2.12),(1.2,2.12),(2.7,1.92),(4.2,1.38),(5.2,.65),(5.75,.02)]
    # Continuous hollow cross-section: outer U, rim, inner U. No invisible caps in seat wells.
    verts=[]
    for y,w in sections:
        lift=.2*(abs(y)/5.75)**3
        cross=[(-w,.55),(-w*.98,.05),(-w*.70,-.43),(0,-.58),(w*.70,-.43),(w*.98,.05),(w,.55),(max(0,w-.13),.55),(max(0,w*.88-.09),.08),(w*.59,-.24),(0,-.35),(-w*.59,-.24),(-max(0,w*.88-.09),.08),(-max(0,w-.13),.55)]
        verts.extend((x,y,z+lift) for x,z in cross)
    n=14;faces=[]
    for i in range(len(sections)-1):
        for j in range(n):faces.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    faces.extend([tuple(range(n-1,-1,-1)),tuple((len(sections)-1)*n+j for j in range(n))])
    mesh(name+'_HullShell',verts,faces,color,p)
    for side in [-1,1]:tube('CreamGunwale',[(side*w,y,.58+.2*(abs(y)/5.75)**3) for y,w in sections],.075,'cream',p)
    for side in [-1,1]:
        a=[(side*y,w) for y,w in [(3.1,1.77),(4.2,1.38),(5.2,.65),(5.75,.02)]]
        v=[(-w,y,.57+.2*(abs(y)/5.75)**3) for y,w in a]+[(w,y,.57+.2*(abs(y)/5.75)**3) for y,w in reversed(a)]
        mesh('EndDeck',v,[tuple(range(len(v)))],color,p)
        tube('GrabHandle',[(-.25,side*5.05,.83),(-.25,side*5.25,.97),(.25,side*5.25,.97),(.25,side*5.05,.83)],.075,'navy',p)
    seats=[0] if solo else [-1.8,1.8]
    for y in seats:
        box('SeatCushion',(0,y,.27),(1.75,1.4,.22),'navy',p,.15)
        b=box('SeatBack',(0,y+.64,.73),(1.8,.26,.88),'navy',p,.13);b.rotation_euler.x=-.12
        box('SeatAccent',(0,y+.49,.81),(1.2,.04,.16),'coral',p,.025)
        for x in [-.68,.68]:box('FootBrace',(x,y-1.12,.12),(.37,.55,.28),'navy',p,.07)
    if solo:box('RearCargoDeck',(0,2,.47),(2.9,2.2,.2),color,p,.18)
    for i in [-1,0,1]:rod('DeckBungee',(-.6,3.65+i*.28,.77),(.6,4.1+i*.28,.77),.035,'navy',p)
    return p

def paddle(name,loc):
    p=root(name,loc);rod('Shaft',(-3.25,0,0),(3.25,0,0),.075,'navy',p)
    for x in [-.7,.7]:rod('Grip',(x-.23,0,0),(x+.23,0,0),.095,'cream',p)
    for s in [-1,1]:
        outline=[(2.4,-.12),(2.85,-.43),(3.75,-.55),(4.35,-.36),(4.52,0),(4.35,.36),(3.75,.55),(2.85,.43),(2.4,.12)]
        verts=[(s*x,y,z) for z in [-.055,.055] for x,y in outline];n=len(outline)
        mesh('PaddleBlade',verts,[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],'coral',p)
        box('BladeFlash',(s*4.12,0,.065),(.14,.65,.025),'cream',p,.03)
    return p

def build_vehicles():
    s=scene('PP_01_Vehicles_Review')
    box('ReviewGround',(0,0,-1.05),(25,22,.3),'cream',bevel=.3)
    kayak('TandemKayak',(-3.6,0,0),False,'teal');kayak('SoloKayak',(3.6,0,0),True,'coral')
    paddle('DoublePaddle',(0,-7,.2))
    label('PADDLE PANIC',(0,7,-.87),1,'navy',flat=True)
    label('TANDEM',(-3.6,-6.3,-.87),.5,'navy',flat=True);label('SOLO',(3.6,-6.3,-.87),.5,'navy',flat=True)
    camera(s,(16,-22,26),(0,0,0),23)
    return s

def rock(parent,pos,size,color='rock',name='ShoreRock'):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=pos)
    o=bpy.context.object;o.scale=size;o.rotation_euler=(.12,.15,.6);return finish(o,name,color,parent)

def palm(parent,x,y,z=0,scale=1):
    pts=[(x,y,z),(x+.13*scale,y,z+1.5*scale),(x+.45*scale,y,z+3.2*scale)]
    tube('PalmTrunk',pts,.16*scale,'wood',parent)
    cx,cy,cz=pts[-1]
    for k in range(6):
        a=k*pi/3;d=Vector((cos(a),sin(a),0));t=Vector((-sin(a),cos(a),0));c=Vector((cx,cy,cz))
        verts=[c,c+d*.75*scale+t*.33*scale+Vector((0,0,.22*scale)),c+d*2*scale+Vector((0,0,-.6*scale)),c+d*.75*scale-t*.33*scale+Vector((0,0,.22*scale)),c+d*.8*scale+Vector((0,0,.42*scale))]
        mesh('PalmFrond',verts,[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],'green' if k%2 else 'lime',parent)
    for dx in [-.15,.15]:rock(parent,(cx+dx,cy,cz-.15),(.2,.2,.2),'wood','Coconut')

def pine(parent,x,y,z=0):
    cone('TreeTrunk',(x,y,z+1),.15,.12,2,'wood',parent)
    for i in range(3):cone('PineCrown',(x,y,z+1.5+i*.6),1.1-i*.22,0,1.6,'green' if i%2 else 'lime',parent)

def buoy(parent,x,y):
    cone('BuoyBase',(x,y,.4),.35,.21,.65,'teal',parent)
    cone('BuoyStripe',(x,y,.5),.30,.26,.14,'cream',parent)
    rod('BuoyMast',(x,y,.7),(x,y,1.45),.035,'navy',parent)
    mesh('BuoyPennant',[(x,y,1.45),(x+.5,y,1.28),(x,y,1.08)],[(0,1,2)],'coral',parent)

def theme_asset(name,location):
    p=root(name,location);base='sand'
    if name in ['FrozenOcean']:base='ice'
    elif name in ['StormySea','VolcanicIsland','HauntedMansion']:base='basalt'
    elif name in ['Sewer','FloodedCity']:base='rock'
    elif name in ['WildRiver','RapidCanyon']:base='green'
    cone('ThemePlinth',(0,0,-.2),3.6,3.5,.4,base,p,n=12)
    if name in ['TropicalIsland','PirateBay']:
        palm(p,-1,.7);rock(p,(1.3,1,.3),(1.1,.8,.7),'rock');buoy(p,1.9,-1.3)
        if name=='PirateBay':
            box('TreasureChest',(.5,-.6,.45),(1.3,.8,.8),'wood',p,.12)
            for x in [.05,.95]:box('ChestBand',(x,-.6,.45),(.09,.84,.84),'gold',p,.02)
            rod('PirateMast',(-1,-1,0),(-1,-1,2.6),.09,'darkwood',p)
            mesh('PirateFlag',[(-1,-1,2.6),(.2,-1,2.5),(-.1,-1,1.9),(-1,-1,2)],[(0,1,2,3)],'navy',p)
    elif name in ['RapidCanyon','WildRiver']:
        for x,h in [(-1.5,3),(0,4),(1.5,2.7)]:cone('CanyonColumn',(x,1,h/2),1,.75,h,'wood' if name=='RapidCanyon' else 'rock',p,n=6)
        box('Waterfall',(0,-.05,1.9),(.85,.1,3.6),'ice',p,.02)
        for x in [-.26,0,.26]:box('FallingFoam',(x,-.12,2),(.035,.025,3.3),'snow',p,.005)
        pine(p,-2,-1);rock(p,(1,-1,.3),(1.2,.7,.5));buoy(p,2,-1.5)
    elif name=='FrozenOcean':
        for x,y,h in [(-1,1,3.8),(.6,.7,2.7),(1.7,1.1,1.9)]:
            cone('IceCrystal',(x,y,h/2),.85,0,h,'ice',p,n=5)
        for x,y in [(-1,-1),(1,-1)]:rock(p,(x,y,.15),(1.2,.7,.35),'snow','SnowShelf')
        buoy(p,0,-1.5)
    elif name=='FloodedCity':
        for x,h,c in [(-1,3.2,'teal'),(1.1,4.2,'navy')]:
            box('CanalBuilding',(x,.65,h/2),(1.6,1.7,h),c,p,.08)
            box('RoofCornice',(x,.65,h+.1),(1.85,1.95,.2),'cream',p)
            for z in [1,1.8,2.6]:
                for dx in [-.4,.4]:box('Window',(x+dx,-.22,z),(.38,.04,.45),'gold',p,.02)
        box('Quayside',(-.2,-1.2,.2),(4,1,.35),'wood',p);buoy(p,2,-1.7)
    elif name=='StormySea':
        for x,h in [(-1.6,2.8),(-.3,1.7),(1.1,2.5)]:rock(p,(x,.6,h/2),(.9,.9,h/1.7),'rock','SeaStack')
        cone('BeaconTower',(0,-1,1.3),.45,.3,2.6,'cream',p)
        cone('BeaconBand',(0,-1,1.75),.37,.34,.4,'coral',p)
        cone('BeaconLens',(0,-1,2.85),.46,.46,.5,'gold',p);cone('BeaconRoof',(0,-1,3.3),.7,0,.4,'navy',p)
    elif name=='VolcanicIsland':
        cone('VolcanoCone',(0,.6,1.4),2.1,.65,2.8,'basalt',p,n=9)
        cone('CraterLava',(0,.6,2.77),.58,.58,.05,'lava',p,n=9)
        tube('LavaStream',[(0,.05,2.75),(.4,-.4,1.8),(.1,-.95,.9),(.8,-1.5,.1)],.16,'lava',p)
        for x in [-2,2]:rock(p,(x,-1,.3),(.6,.6,.7),'basalt')
    elif name=='Sewer':
        box('PumpStation',(0,.6,1.2),(3,1.8,2.4),'green',p)
        for x in [-1,1]:
            tube('RustPipe',[(x,-.5,.3),(x,-.5,2.6),(x,.5,2.6)],.18,'wood',p)
            for z in [.6,1.7]:cone('PipeFlange',(x,-.5,z),.29,.29,.14,'gold',p)
        box('HazardPanel',(0,-.34,1.6),(1,.08,.8),'gold',p);label('!',(0,-.40,1.3),.65,'navy',p)
    elif name=='HauntedMansion':
        box('Manor',(0,.7,1.4),(2.7,1.8,2.8),'purple',p)
        mesh('GabledRoof',[(-1.6,-.4,2.8),(1.6,-.4,2.8),(0,-.4,4),(-1.6,1.8,2.8),(1.6,1.8,2.8),(0,1.8,4)],[(0,1,2),(3,5,4),(0,2,5,3),(2,1,4,5),(0,3,4,1)],'navy',p)
        for x in [-.75,.75]:box('HauntedWindow',(x,-.23,1.9),(.5,.05,.85),'gold',p)
        box('ManorDoor',(0,-.24,.6),(.65,.06,1.2),'navy',p)
        for x in [-2,2]:box('Gravestone',(x,-.8,.5),(.5,.22,1),'rock',p,.15)
    elif name=='EgyptianOasis':
        cone('Pyramid',(0,1,1.6),2.5,0,3.2,'sand',p,n=4)
        for x in [-1.7,1.7]:
            box('Obelisk',(x,-1,1.2),(.5,.5,2.4),'gold',p,.02);cone('ObeliskTip',(x,-1,2.7),.36,0,.6,'sand',p,n=4)
            for z in [.6,1.2,1.8]:box('Inlay',(x,-1.26,z),(.23,.03,.1),'teal',p,.01)
        palm(p,2,1,scale=.7)
    elif name=='LostOcean':
        for x in [-1.25,1.25]:cone('SunkenColumn',(x,.65,1.2),.4,.32,2.4,'ice',p)
        box('BrokenLintel',(0,.65,2.5),(3.4,.9,.4),'ice',p)
        for x in [-1.6,0,1.7]:
            tube('CoralStem',[(x,-1,0),(x,-1,.8),(x+.3,-1,1.4)],.11,'coral',p)
            rod('CoralBranch',(x,-1,.6),(x-.4,-1,1.1),.08,'coral',p)
        rock(p,(0,1,.15),(1,.6,.35),'sand')
    return p

def build_themes():
    s=scene('PP_02_Themes_Review')
    names=['TropicalIsland','RapidCanyon','FrozenOcean','FloodedCity','PirateBay','StormySea','VolcanicIsland','WildRiver','Sewer','HauntedMansion','EgyptianOasis','LostOcean']
    for i,name in enumerate(names):
        x=(i%4-1.5)*8.3;y=(1-i//4)*9
        theme_asset(name,(x,y,0));label(name,(x,y-3.65,.03),.45,'navy',flat=True)
    box('ReviewGround',(0,0,-.65),(38,31,.4),'cream',bevel=.3)
    camera(s,(22,-36,43),(0,0,.7),43);s.render.resolution_x=1800;s.render.resolution_y=1450
    return s

def build_marina():
    s=scene('PP_03_Marina_Review');p=root('MarinaKit')
    box('HarborWater',(0,0,-.7),(22,18,.3),'water',p,.3)
    box('DockFoundation',(0,0,-.2),(16,11,.5),'darkwood',p,.15)
    for i in range(33):box('DeckPlank',(-7.76+i*.485,0,.12),(.46,10.8,.18),'wood' if i%3 else 'sand',p,.025)
    for x in [-7.7,7.7]:
        for y in [-5,-2,1,4]:
            cone('DockPost',(x,y,.4),.18,.18,1.9,'darkwood',p)
        for z in [.65,1.05]:tube('DockRope',[(x,-5,z),(x,-2,z-.15),(x,1,z),(x,4,z-.1)],.035,'cream',p)
    for x in [-5.3,5.3]:
        box('KioskBase',(x,2,.35),(3.5,2.6,.4),'cream',p)
        for dx in [-1.4,1.4]:
            for y in [.9,3.1]:rod('KioskPost',(x+dx,y,.5),(x+dx,y,3.2),.09,'cream',p)
        for j in range(7):
            o=box('StripedCanopy',(x-1.5+j*.5,2,3.1),(.5,3,.13),'teal' if j%2 else 'cream',p,.025);o.rotation_euler.x=.12
        box('KioskCounter',(x,1.1,1.15),(3.1,.65,1.3),'navy',p,.08)
        label('GEAR SHOP' if x<0 else 'KAYAK CLUB',(x,.7,1.25),.32,'cream',p)
    for x in [-5.4,5.4]:
        for y in [-3.4,-2.3]:
            box('BenchSeat',(x,y,.7),(2.4,.6,.2),'cream',p)
            for dx in [-.9,.9]:box('BenchLeg',(x+dx,y,.4),(.15,.45,.6),'navy',p)
        cone('UmbrellaPole',(x,-2.9,1.8),.06,.06,3,'cream',p)
        cone('Sunshade',(x,-2.9,3.3),1.75,0,.65,'coral',p,n=8)
    for x in [-6.7,6.7]:
        cone('PalmPlanter',(x,4,.5),.65,.8,.8,'cream',p)
        palm(p,x,4,.8,.9)
    for x in [-2.7,2.7]:box('BoardSupport',(x,4.3,2.1),(.18,.18,4),'cream',p)
    box('RoundBoard',(0,4.3,3.2),(5.9,.25,1.7),'navy',p,.15)
    label('PADDLE PANIC',(0,4.14,3.45),.5,'cream',p);label('NEXT RACE  /  A + D',(0,4.13,2.95),.25,'teal',p)
    label('WELCOME ABOARD',(0,-3,.24),.6,'cream',p,flat=True)
    # The large central plaza stays empty for player circulation.
    camera(s,(17,-23,20),(0,0,1),26);return s

def render_review(scene_name,filename):
    s=bpy.data.scenes[scene_name];bpy.context.window.scene=s
    s.render.filepath=os.path.join(PREVIEW,filename);bpy.ops.render.render(write_still=True)
    print(json.dumps({'image':s.render.filepath,'scene':s.name,'objects':len(s.objects)}))

def audit():
    r={}
    for s in bpy.data.scenes:
        if not s.name.startswith('PP_'):continue
        tris=0;maximum=0
        for o in s.objects:
            if o.type=='MESH':
                o.data.calc_loop_triangles();n=len(o.data.loop_triangles);tris+=n;maximum=max(maximum,n)
        r[s.name]={'objects':len(s.objects),'triangles':tris,'maxMeshTriangles':maximum}
    print(json.dumps(r))
