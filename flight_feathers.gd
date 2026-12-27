extends RefCounted

# The wrist sweeps back on the recovery stroke. Keep the elbow and
# secondary feathers driven by the shoulder and bend the outer fan only.
# One shared mesh per side, with a separate blend weight for every wing.
static func joint(mesh,span,side):
 var base=mesh.surface_get_arrays(0)
 var folded=[]
 folded.resize(Mesh.ARRAY_MAX)
 var points=base[Mesh.ARRAY_VERTEX].duplicate()
 var normals=base[Mesh.ARRAY_NORMAL].duplicate()
 var wrist=Vector3(side*.52*span,0.,-.135*span)
 for i in points.size():
  var flex=smoothstep(.41,.68,side*points[i].x/span)
  var twist=Basis(Vector3.UP,-side*.75*flex)*Basis(Vector3.BACK,-side*.58*flex)
  points[i]=wrist+twist*(points[i]-wrist)
  normals[i]=twist*normals[i]
 folded[Mesh.ARRAY_VERTEX]=points
 folded[Mesh.ARRAY_NORMAL]=normals
 var result=ArrayMesh.new()
 result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 result.add_blend_shape("Wrist recovery")
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[folded])
 result.surface_set_material(0,mesh.surface_get_material(0))
 return result

static func pose(wing,beat,open,glide):
 var recovery=smoothstep(-.15,.94,cos(beat-.31))
 wing.set_blend_shape_value(0,lerpf(1.,recovery*(1.-glide),open))
