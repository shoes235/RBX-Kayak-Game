"""Export only approved production geometry; preserve review scenes and originals."""
import bpy, bmesh, json, os
from mathutils import Matrix, Vector

OUTPUT=r'C:\Users\shoes\Documents\ChatGPT\RBX-카약게임\Assets\Blender'
os.makedirs(OUTPUT,exist_ok=True)
manifest={}
preview_scene=bpy.context.scene

def excluded(obj,asset_root):
    if obj.name.startswith(('ThemePlinth','Label_')) and asset_root.name!='MarinaKit':return True
    p=obj
    while p and p!=asset_root:
        if p.get('preview_only') or p.name.startswith('EquippedPaddle'):return True
        p=p.parent
    return False

def export_group(group,source_scene,roots):
    src=bpy.data.scenes[source_scene];bpy.context.window.scene=src
    deps=bpy.context.evaluated_depsgraph_get()
    out=bpy.data.scenes.new('PP_Export_'+group)
    records=[]
    for source_name,asset_name in roots:
        source=src.objects.get(source_name)
        assert source is not None,source_name
        base=bpy.data.objects.new(asset_name,None);out.collection.objects.link(base)
        base.location=Vector(source.matrix_world.translation)*.28
        root_inv=source.matrix_world.inverted()
        objects=list(source.children_recursive)
        part_records=[]
        for original in objects:
            if original.type not in {'MESH','FONT','CURVE'} or excluded(original,source):continue
            evaluated=original.evaluated_get(deps)
            data=bpy.data.meshes.new_from_object(evaluated,depsgraph=deps)
            obj=bpy.data.objects.new(asset_name+'__'+original.name.replace('.','_'),data)
            out.collection.objects.link(obj);obj.parent=base
            relative=root_inv@original.matrix_world
            # Convert authoring studs to metres. glTF handles Blender Z-up -> Y-up.
            data.transform(Matrix.Scale(.28,4)@relative)
            obj.matrix_basis=Matrix.Identity(4)
            bm=bmesh.new();bm.from_mesh(data)
            bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
            is_open=any(e.is_boundary for e in bm.edges)
            bm.to_mesh(data);bm.free()
            if is_open:
                mod=obj.modifiers.new('ExportSurfaceThickness','SOLIDIFY');mod.thickness=.0084
            data.calc_loop_triangles()
            assert len(data.loop_triangles)<20000,obj.name
            part_records.append({'name':obj.name,'source':original.name,'trianglesBeforeThickness':len(data.loop_triangles),'materials':[{'name':m.name,'linearColor':list(m.diffuse_color)} for m in data.materials if m]})
        records.append({'name':asset_name,'sourceRoot':source_name,'sourceLocationStuds':list(source.location),'parts':part_records})
    bpy.context.window.scene=out
    bpy.ops.object.select_all(action='SELECT')
    path=os.path.join(OUTPUT,group+'.glb')
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_materials='EXPORT')
    manifest[group]={'file':path,'assets':records,'bytes':os.path.getsize(path)}
    # Keep export scenes for reproducibility and verification; no original object is changed.
    return path

export_group('PaddlePanic_Vehicles','PP_04_RobloxVehicles_Review',[('Roblox_Tandem','PP_Tandem'),('Roblox_Solo','PP_Solo')])
# Export the un-equipped standalone paddle in its own neutral transform.
export_group('PaddlePanic_Paddle','PP_01_Vehicles_Review',[('DoublePaddle','PP_Paddle')])
themes=['TropicalIsland','RapidCanyon','FrozenOcean','FloodedCity','PirateBay','StormySea','VolcanicIsland','WildRiver','Sewer','HauntedMansion','EgyptianOasis','LostOcean']
export_group('PaddlePanic_Themes','PP_02_Themes_Review',[(n,'PP_'+n) for n in themes])
export_group('PaddlePanic_Marina','PP_03_Marina_Review',[('MarinaKit','PP_Marina')])
bpy.context.window.scene=preview_scene
with open(os.path.join(OUTPUT,'manifest.json'),'w',encoding='utf-8') as f:json.dump(manifest,f,ensure_ascii=False,indent=2)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTPUT,'PaddlePanic-Approved.blend'),copy=True)
print(json.dumps({k:{'file':v['file'],'bytes':v['bytes'],'assets':len(v['assets']),'parts':sum(len(a['parts']) for a in v['assets'])} for k,v in manifest.items()}))
