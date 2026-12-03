import bpy, math, bmesh
from pathlib import Path
target=Path(__file__).resolve().parent
vertices=[]
faces=[]
# 9 asymmetric arch sections. Cross sections taper under the crest, with a broader weathered crown.
for i in range(9):
    t=math.pi*i/8
    for j in range(5):
        b=math.tau*j/5
        radial=3.7*(1+.26*math.cos(2*t)+.14*math.sin(3*t+b)) *math.cos(b)
        x=(14+radial)*math.cos(t)+1.1*math.sin(2*t)
        z=(14+radial)*math.sin(t)-.6
        y=(3.9+.7*math.cos(3*t))*math.sin(b)+1.4*math.sin(2*t)
        vertices.append((x,y,z))
for i in range(8):
    for j in range(5):
        a=5*i+j
        b=5*i+(j+1)%5
        faces.extend([(a,b,b+5),(a,b+5,a+5)])
faces.extend([tuple(reversed(range(5))),tuple(range(40,45))])
mesh=bpy.data.meshes.new("SeaArch")
mesh.from_pydata(vertices,[],faces)
bm=bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
assert all(edge.is_manifold for edge in bm.edges)
bm.to_mesh(mesh)
bm.free()
mesh.calc_loop_triangles()
assert all(p.area>0 for p in mesh.polygons)
lines=["o SeaArch"]
for v in mesh.vertices:
    lines.append("v %.5f %.5f %.5f" % (v.co.x,v.co.z,-v.co.y))
for p in mesh.polygons:
    lines.append("vn %.5f %.5f %.5f" % (p.normal.x,p.normal.z,-p.normal.y))
for tri in mesh.loop_triangles:
    lines.append("f "+" ".join(f"{v+1}//{tri.polygon_index+1}" for v in tri.vertices))
(target/"SeaArch.obj").write_text("\n".join(lines)+"\n",encoding="ascii")
print("SeaArch manifold", len(mesh.vertices), len(mesh.loop_triangles))
bpy.data.meshes.remove(mesh)
