extends RefCounted

# The four counter windows face -Z. Viewed from the bench, +X is left,
# so the lowest X takes the units digit. Dimensions include the different
# scales and Body offsets baked into the taxi and auto KV files.
const Craft=preload("res://craft.gd")
const CHARCOAL=Color("151719")
const CREAM=Color("ffe7aa")
# Hand-painted, rounded numeral outlines in an 8 by 12 grid.
const GLYPHS=[
 [[2,0,6,0,8,2,8,10,6,12,2,12,0,10,0,2,2,0]],
 [[1,3,4,0,4,12],[1,12,7,12]],
 [[0,2,2,0,6,0,8,2,8,4,0,12,8,12]],
 [[0,1,2,0,6,0,8,2,8,4,6,6,3,6],[6,6,8,8,8,10,6,12,2,12,0,11]],
 [[6,12,6,0,0,8,8,8]],
 [[8,0,1,0,0,6,6,6,8,8,8,10,6,12,2,12,0,10]],
 [[7,0,4,0,0,4,0,10,2,12,6,12,8,10,8,7,6,5,3,5,0,7]],
 [[0,0,8,0,3,12]],
 [[2,6,0,4,0,2,2,0,6,0,8,2,8,4,6,6,2,6,0,8,0,10,2,12,6,12,8,10,8,8,6,6]],
 [[1,12,4,12,8,8,8,2,6,0,2,0,0,2,0,5,2,7,5,7,8,5]]
]
var face
var taxi=false
var reading=-1

func attach(body,fare):
 for art in body.get_children():
  var key=art.get_meta(&"fleet_key","")
  if key not in ["taxi","auto","pinkauto"]:continue
  taxi=key=="taxi"
  face=MeshInstance3D.new()
  face.name="LiveFare"
  face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  art.add_child(face)
  # Inset a thin dark drum in each existing bezel. No changes to
  # the fleet meshes, paint masks, working handlebars or speedometer.
  face.position=Vector3(.098,.659,.6915) if taxi else Vector3(.256542,.4979,.59893)
  set_fare(fare)
  return

func clear():
 if is_instance_valid(face):face.free()
 face=null
 reading=-1

func set_fare(fare):
 if not is_instance_valid(face) or reading==fare:return
 reading=fare
 var b=Craft.new()
 b.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 b.material.vertex_color_is_srgb=true
 var stride=.027 if taxi else .028704
 var factor=Vector3(.00152,.00169,0.) if taxi else Vector3(.0015,.00212,0.)
 var dims=Vector3(.0225,.030,.006) if taxi else Vector3(.0187,.041,.008)
 var number=clampi(fare,0,9999)
 for i in 4:
  var center=Vector3(stride*i,0.,0.)
  b.box(center,dims,CHARCOAL)
  center.z-=dims.z*.5+.0003
  for points in GLYPHS[number%10]:
   var before
   for k in range(0,points.size(),2):
    var p=center+Vector3(4.-points[k],6.-points[k+1],0.)*factor
    if k>0:b.rod(before,p,.00155,CREAM,-1.,6)
    b.egg(p,Vector3.ONE*.00155,CREAM,6,4)
    before=p
  number=floori(number*.1)
 # A single draw, rebuilt only on a rupee change.
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=b.vertices
 data[Mesh.ARRAY_NORMAL]=b.normals
 data[Mesh.ARRAY_COLOR]=b.colors
 data[Mesh.ARRAY_INDEX]=b.indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,b.material)
 face.mesh=mesh
