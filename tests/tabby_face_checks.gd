extends SceneTree
# Exercise the same full-detail faces that Director and normal play use.
const Tabby=preload("res://tabby_face.gd")
class Field extends "res://living.gd":
 var day=1
 func surface_height(_x,_z):return 0.

var checks=0
var errors=0

func check(ok,note):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",note)

func _initialize():run.call_deferred()

func run():
 var g=Field.new()
 root.add_child(g)
 g.canine=g.critter(.56,.192,Vector3.ZERO)
 var herd=preload("res://fauna.gd").new()
 herd.setup(g)
 herd.family(g)
 for r in herd.herd:
  if not r.cat:continue
  var face=r.head.mesh.surface_get_arrays(0)
  var verts=face[Mesh.ARRAY_VERTEX]
  var colors=face[Mesh.ARRAY_COLOR]
  var normals=face[Mesh.ARRAY_NORMAL]
  var max_rise=0.
  var low=1.
  var high=0.
  var normal_ok=true
  for i in verts.size():
   var point=verts[i]
   if point.y<.096:continue
   normal_ok=normal_ok and normals[i].is_normalized()
   # Upper face must be entirely on the head itself, without separate
   # stripe rods. Measure error in withers units on the real exported mesh.
   var row=-1
   for j in Tabby.PROFILE.size():
    if absf(Tabby.PROFILE[j][0]-point.y)<.0001:
     row=j
     break
   if row<0:
    max_rise=1.
    break
   var part=Tabby.PROFILE[row]
   var radius=Vector2(point.x/part[1],(point.z-(part[2]+part[3])*.5)*2./(part[3]-part[2]))
   if radius.length()>.001:
    max_rise=maxf(max_rise,absf(1.-radius.length())*part[1])
   if point.y>.13 and point.y<.217 and point.z<-.12:
    low=minf(low,colors[i].r)
    high=maxf(high,colors[i].r)
  check(normal_ok,r.title+" face normals")
  check(max_rise<.0001,r.title+" markings never protrude above the skull")
  check(high-low>r.coat.r*.19,r.title+" integrated tabby pigmentation")
  check(r.head.mesh.get_surface_count()==1 and r.head.get_child_count()==5,r.title+" same head batch and animated nodes")
  for eye in r.eyes:
   var box=eye.get_aabb()
   check(box.size.x>box.size.y*1.3 and box.size.z<.035,r.title+" shallow almond eye")
   check(eye.position.z+box.end.z>-.223 and eye.position.z+box.position.z<-.231,r.title+" inset eyelid")
  var previous=r.head.scale.x
  r.clock=2.
  herd.pose(g,r,0.)
  check(r.eyes[0].scale.y<.05 and r.eyes[1].scale.y<.05,r.title+" closed eyes")
  r.clock=3.
  herd.pose(g,r,0.)
  check(r.eyes[0].scale.y>.99 and r.eyes[1].scale.y>.99,r.title+" open eyes")
  if r.has("young"):
   g.day=15
   herd.grow(g,1)
   check(previous>r.head.scale.x and r.head.scale.x==1.,"Malli's head still grows with the rig")
 check(checks==21,"both cats covered")
 print("Tabby face ",checks-errors," passed, ",errors," failed")
 quit(int(errors>0))
