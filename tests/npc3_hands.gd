extends SceneTree
# Exercise both hands and verify that contact changes the visible shape,
# not the wrist position, skin resource or the neighbour's pose.
const Identity=preload("res://identity.gd")
const Social=preload("res://greetings.gd")
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.
var failures=0
var count=0
var min_span=1.
var min_bend=1.
var max_vertices=0
func check(ok,what):
 count+=1
 if ok:return
 failures+=1
 if failures<=10:printerr("FAIL ",what)
func extent(verts):
 var box=AABB(verts[0],Vector3.ZERO)
 for v in verts:box=box.expand(v)
 return box
func inspect(hand):
 var mesh=hand.mesh
 check(mesh.get_surface_count()==1 and mesh.get_blend_shape_count()==2,"one surface and two targets")
 var base=mesh.surface_get_arrays(0)
 var blends=mesh.surface_get_blend_shape_arrays(0)
 check(blends.size()==2,"spread and curl data present")
 if blends.size()!=2:return
 var bounds=[]
 var n=base[Mesh.ARRAY_VERTEX].size()
 max_vertices=maxi(max_vertices,n)
 for data in [base,blends[0],blends[1]]:
  var pts=data[Mesh.ARRAY_VERTEX]
  var normals=data[Mesh.ARRAY_NORMAL]
  var box=extent(pts)
  var valid=pts.size()==n and normals.size()==n
  for j in pts.size():
   if not pts[j].is_finite() or absf(normals[j].length()-1.)>.006 or not normals[j].is_finite():
    valid=false
    break
  check(valid and hand.custom_aabb.encloses(box),"finite visible geometry within bounds")
  bounds.append(box)
 min_span=minf(min_span,bounds[1].size.z-bounds[0].size.z)
 min_bend=minf(min_bend,bounds[1].size.y-bounds[2].size.y)
 check(bounds[1].size.z>bounds[0].size.z+.018,"open fingers separate in a wave")
 check(bounds[1].size.y>bounds[2].size.y+.03,"fingertips close into the palm")
 # The four long fingers must separate into distinct islands across the
 # open hand. Intersect each triangle with the same plane above the web.
 var mask=PackedByteArray()
 mask.resize(256)
 var ix=base[Mesh.ARRAY_INDEX]
 var v=blends[0][Mesh.ARRAY_VERTEX]
 var level=.637*bounds[1].position.y
 for j in range(0,ix.size(),3):
  var lo=INF
  var hi=-INF
  for k in 3:
   var a=v[ix[j+k]]
   var b=v[ix[j+(k+1)%3]]
   if (a.y<level)==(b.y<level):continue
   var z=lerpf(a.z,b.z,(level-a.y)/(b.y-a.y))
   lo=minf(lo,z)
   hi=maxf(hi,z)
  if hi<lo:continue
  for x in range(clampi(roundi(lo*1000.)+128,0,255),clampi(roundi(hi*1000.)+129,0,256)):mask[x]=1
 var bands=0
 for k in range(1,mask.size()):
  if mask[k] and not mask[k-1]:bands+=1
 check(bands==4,"four separate fingers at the middle phalanges, got "+str(bands))

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 for id in Identity.CAST.size():
  var p=Identity.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  var other=preload("res://village_rig.gd").clone(g,m)
  for i in 2:
   var hand=m.hands[i]
   var initial=hand.mesh
   inspect(hand)
   g.pose(m,.016,0.)
   Social.hand_wave(m,.48,i)
   check(hand.get_blend_shape_value(0)>.99 and hand.get_blend_shape_value(1)<.001,"wave opens")
   check(other.hands[i].mesh==initial and other.hands[i].get_blend_shape_value(0)<.001,"independent clone")
   g.pose(m,.016,0.)
   g.grasp(m,i,m.root.to_global(Vector3(.28*(i*2.-1.),1.,-.296)),1.)
   check(hand.get_blend_shape_value(1)>.76 and hand.get_blend_shape_value(0)<.001,"grasp closes")
   check(hand.position.distance_to(Vector3.DOWN*.23)<.0001,"wrist kept")
   g.pose(m,.016,0.)
   check(hand.mesh==initial and hand.get_blend_shape_value(1)<.001 and hand.get_blend_shape_value(0)<.001,"released")
   g.pose(m,.016,4.3)
   check(hand.get_blend_shape_value(1)>.5,"runner curls fingers")
  m.root.free()
  other.root.free()
 print("H3 hands ",Identity.CAST.size()," presets, ",count," checks, minimum spread increase ",min_span,", minimum closure ",min_bend,", peak hand vertices ",max_vertices,", failures ",failures)
 g.free()
 quit(int(failures>0))
