extends SceneTree
# Sample the rendered bodice from chest to back, across both shoulders.
# A seam may move sideways, but visible fabric must cross the crest.
const Identity=preload("res://identity.gd")
const STEPS=36
const LANES=16
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.

func dye_axis(c:Color)->Vector3:
 # Vertex shading scales the base colour, so compare chromaticity.
 return Vector3(c.r,c.g,c.b).normalized()

func shoulder(mesh:ArrayMesh,p,side:int)->int:
 var highest=PackedFloat32Array()
 highest.resize((STEPS+1)*LANES)
 var cloth=PackedByteArray()
 cloth.resize(highest.size())
 var dye=dye_axis(p.shirt)
 var skin=dye_axis(p.skin)
 for surface in mesh.get_surface_count():
  var data=mesh.surface_get_arrays(surface)
  var v=data[Mesh.ARRAY_VERTEX]
  var c=data[Mesh.ARRAY_COLOR]
  var ix=data[Mesh.ARRAY_INDEX]
  for j in range(0,ix.size(),3):
   var ia=ix[j]
   var ib=ix[j+1]
   var ic=ix[j+2]
   var a:Vector3=v[ia]
   var b:Vector3=v[ib]
   var d:Vector3=v[ic]
   if maxf(a.y,maxf(b.y,d.y))<1.27:continue
   var left=minf(side*a.x,minf(side*b.x,side*d.x))
   var right=maxf(side*a.x,maxf(side*b.x,side*d.x))
   var colour=dye_axis(c[ia]+c[ib]+c[ic])
   var fabric=int(colour.distance_squared_to(dye)<colour.distance_squared_to(skin))
   for lane in LANES:
    var x=.101+.004*lane
    if x<left or x>right:continue
    var pivot=Vector3(side*x,1.275,0.)
    for k in STEPS+1:
     var angle=PI*(float(k)/STEPS-.5)
     var axis=Vector3(0.,cos(angle),sin(angle))
     # Cast from the outside to account for skin occluding the shirt.
     var hit=Geometry3D.ray_intersects_triangle(pivot+axis*.3,-axis,a,b,d)
     if hit==null:continue
     var radius=(hit-pivot).dot(axis)
     var index=k*LANES+lane
     if radius>highest[index]:
      highest[index]=radius
      cloth[index]=fabric
 # Follow a connected strip at least 12 mm wide as the neckline curves.
 var path=(1<<LANES)-1
 for k in STEPS+1:
  var mask=0
  for lane in LANES:
   var index=k*LANES+lane
   if cloth[index] and highest[index]>.06:mask|=1<<lane
  var band=mask&(mask>>1)&(mask>>2)&(mask>>3)
  path=band&(path|(path<<1)|(path>>1))
  if path==0:return k
 return -1

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 var failures=0
 var shoulders=0
 for profile in [11,3]:
  for build in Identity.LIST.build.size():
   var p=Identity.preset(profile)
   p.build=build
   var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
   for side in [-1,1]:
    var gap=shoulder(m.bodice.mesh,p,side)
    shoulders+=1
    if gap>=0:
     failures+=1
     printerr("FAIL profile ",profile,", ",Identity.LIST.build[build],", side ",side,", first gap ",gap*180./STEPS-90.," degrees from crest")
 print("Banyan: ",shoulders," shoulders, ",STEPS+1," cross sections per shoulder, ",failures," discontinuities")
 g.free()
 quit(int(failures>0))
