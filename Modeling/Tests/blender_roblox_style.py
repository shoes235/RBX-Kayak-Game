"""Style revision using local meshes only. Run after blender_redesign definitions."""
palette.update(teal='00D7BC',coral='FF6336',cream='FFF7DB',navy='17324B',green='20B958',lime='9ADD37',water='26BCD4',sand='FFE19B',gold='FFD33E',wood='C88C50',ice='70DFFF')
materials.clear()

def roblox_lighting(s):
    s.view_settings.view_transform='Standard'
    s.view_settings.look='None'
    s.view_settings.exposure=-.35
    bg=next(n for n in s.world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value=(.6,.75,1,1);bg.inputs[1].default_value=.7
    d=bpy.data.lights.new('SunnyDay','SUN');d.energy=1.7;d.angle=.15
    o=bpy.data.objects.new('SunnyDay',d);s.collection.objects.link(o);o.rotation_euler=(.45,-.6,-.3)

def avatar(boat,y,shirt='gold'):
    p=root('ScalePreview_BlockAvatar',(0,y,0));p.parent=boat;p['preview_only']=True
    box('BlockTorso',(0,0,1.55),(1.65,.85,1.5),'coral',p,.11)
    for x in [-.47,.47]:
        box('LifeJacketPanel',(x,-.47,1.58),(.7,.16,1.23),shirt,p,.09)
        box('Buckle',(x,-.58,1.44),(.38,.09,.12),'navy',p,.02)
        box('SeatedLeg',(x,-.65,.62),(.68,1.5,.65),'navy',p,.07)
        box('Shoe',(x,-1.43,.45),(.72,.4,.7),'cream',p,.07)
    box('BlockHead',(0,-.05,2.77),(1.16,1.06,1.12),'gold',p,.19)
    for x in [-.22,.22]:box('Eye',(x,-.594,2.86),(.09,.035,.15),'navy',p,.03)
    tube('Smile',[(-.23,-.599,2.61),(-.12,-.62,2.53),(.12,-.62,2.53),(.23,-.599,2.61)],.025,'navy',p)
    for x in [-1,1]:
        a=Vector((x*.98,0,1.96));b=Vector((x*.88,-.95,1.31))
        arm=box('BlockArm',(a+b)/2,(.55,.55,(b-a).length),'gold',p,.08)
        arm.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return p

def build_roblox_vehicles():
    s=scene('PP_04_RobloxVehicles_Review')
    box('WaterDisplay',(0,0,-.76),(30,26,.3),'water',bevel=.2)
    boats=[kayak('Roblox_Tandem',(-4.4,0,.05),False,'teal'),kayak('Roblox_Solo',(4.4,0,.05),True,'coral')]
    for boat,ys in zip(boats,[[-1.8,1.8],[0]]):
        for y in ys:
            avatar(boat,y)
            q=paddle('EquippedPaddle',(0,y-.95,1.32));q.parent=boat;q.rotation_euler.y=.12 if y<0 else -.12
        # Bold deck number and broad contrasting livery are readable at gameplay distance.
        label('02' if len(ys)==2 else '01',(0,-4.35,.78),.75,'navy',boat,flat=True)
        for x in [-.32,.32]:box('SportStripe',(x,4,.79),(.2,1,.035),'cream',boat,.02)
        for child in boat.children:
            if child.name.startswith('CreamGunwale'):
                # Increase the physical rim thickness around its existing centerline.
                mod=child.modifiers.new('ChunkierRim','SOLIDIFY');mod.thickness=.06
        for k in range(3):
            x=boat.location.x
            tube('WakeLine',[(x-1.5-k*.32,5.6+k*.45,-.51),(x,6+k*.5,-.51),(x+1.5+k*.32,5.6+k*.45,-.51)],.035,'cream')
    camera(s,(16,-23,23),(0,0,1),25)
    roblox_lighting(s);return s

def revise_theme_lighting():
    s=bpy.data.scenes['PP_02_Themes_Review'];bpy.context.window.scene=s
    roblox_lighting(s)
    for o in s.objects:
        if o.type!='MESH':continue
        for i,m in enumerate(o.data.materials):
            if not m:continue
            key=m.name.removeprefix('PP_').split('.')[0]
            if key in palette:o.data.materials[i]=mat(key)
    s.camera.data.ortho_scale=46

def revise_marina():
    s=bpy.data.scenes['PP_03_Marina_Review'];bpy.context.window.scene=s
    roblox_lighting(s)
    for o in s.objects:
        if o.type!='MESH':continue
        for i,m in enumerate(o.data.materials):
            if not m:continue
            key=m.name.removeprefix('PP_').split('.')[0]
            if key in palette:o.data.materials[i]=mat(key)
    # Oversized entrance gateway and contrasting floor markers; center remains walkable.
    p=bpy.data.objects.get('MarinaKit')
    for x in [-2.6,2.6]:box('WelcomePillar',(x,-4.8,1.8),(.55,.55,3.4),'teal',p,.12)
    box('WelcomeHeader',(0,-4.8,3.4),(5.9,.6,1),'coral',p,.16)
    label('READY TO RACE',(0,-5.13,3.2),.37,'cream',p)
    for y in [-2,-.8,.4]:
        mesh('DirectionChevron',[(-.65,y,.23),(0,y+.45,.23),(.65,y,.23),(.65,y+.25,.23),(0,y+.7,.23),(-.65,y+.25,.23)],[(0,1,4,5),(1,2,3,4)],'teal',p)
    return s
