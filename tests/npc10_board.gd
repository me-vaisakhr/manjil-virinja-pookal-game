extends SceneTree
# Check both real doorway widths, both directions and both rigs. Positions
# are transformed back from a coach that is translated, tilted and yawed.
const ID=preload("res://identity.gd")
const Stairs=preload("res://bus_steps.gd")
const Door=preload("res://coach_door.gd")
class Trial extends "res://cast.gd":
 var hero
 var mins=610.
 func bus_entry(art):return Door.entry(art)
 func surface_height(_x,_z):return 0.
var failures={}
var g
var art
func _initialize():run.call_deferred()
func check(ok,reason):
 if not ok:failures[reason]=true
func exercise(m,key,out):
 art.set_meta(&"fleet_key",key)
 var door=Door.entry(art)
 var entry=Vector3(2.361,-.024,door-.145)
 var seat=Vector3(-.761,1.324,-1.939)
 var i=1 if out else 0
 var dt=1./60.
 var first=Vector3(1.132,1.384,-4.638 if door<0. else .601)
 var both=0
 var single=0
 var plants=0
 var last
 var prev
 var worst=0.
 var hip_max=0.
 var peak=0.
 var at=0.
 var where=0.
 for frame in 301:
  var t=(300-frame if out else frame)/500.
  Stairs.place(g,m,art,entry,seat,.889,t,out,dt)
  if frame%10==0:g.finish_clothes(m)
  var wrist=art.to_local(m.hands[i].global_position)
  var hip=art.to_local(m.hips.global_position)
  if prev!=null:hip_max=maxf(hip_max,hip.distance_to(prev))
  prev=hip
  if last!=null and t>.07 and t<.55:
   if wrist.distance_to(last)>worst:
    worst=wrist.distance_to(last)
    at=t
  last=wrist
  if t>=.16 and t<.41:
   var w=m.root.global_basis.get_scale().x
   var hand=m.hands[i]
   var grasp=art.to_local(hand.to_global(Vector3(-(2.*i-1.)*(.026/w+.021),-.061,0.)))
   var bar=Vector3(1.132,1.36+.335*smoothstep(.231,.324,t),-3.742 if door<0. else 1.498)
   var primary=art.to_local(m.fore[1-i].to_global(Vector3.DOWN*.282))
   if primary.distance_to(first)<.003:
    single+=1
    if grasp.distance_to(bar)<.002 and hand.get_blend_shape_value(1)>.7:both+=1
   if t>.248 and t<.302:
    if grasp.distance_to(bar)>peak:
     peak=grasp.distance_to(bar)
     where=t
  if (300-frame if out else frame) in [118,161,201]:
   for j in 3:
    if absf(t-[.236,.322,.402][j])<.0001:
     for foot in m.feet:
      var sole=art.to_local(foot.to_global(Vector3.DOWN*.061))
      if absf(sole.y-(.3995+.194*j))<.001 and absf(sole.x-(1.105-.224*j))<.11:plants+=1
  if absf(t-.28)<.00001:
   if out:check(m.head.rotation.x<-.45,"missed tread glance")
   if m.has_wrap:
    var mat=m.wrap.mesh.surface_get_material(0)
    check(mat.get_shader_parameter("bus_step")>.98,"raised knee drape")
 print(key," down " if out else " up ",m.profile.bottom, " secondary error ", peak," at ",where," double grip ",both," single ",single," step ",worst," at ",at," plants ",plants)
 check(both>=24 and peak<.002,"missing grip")
 check(hip_max<.044,"hip pop")
 check(plants==3,"lost tread")
 check(worst<.095,"wrist pop")
 # Do not switch the hand holding a parcel to the second post.
 var item=Node3D.new()
 m.hips.add_child(item)
 m.market_parcel=item
 Stairs.place(g,m,art,entry,seat,.889,.274,out,dt)
 check(m.hands[i].get_blend_shape_value(1)<.1,"occupied hand seized the rail")
 m.erase("market_parcel")
 item.free()
 g.pose(m,dt,0.)
 g.finish_clothes(m)
 if m.has_wrap:
  var mat=m.wrap.mesh.surface_get_material(0)
  check(is_zero_approx(mat.get_shader_parameter("bus_step")),"drape still active after release")

func run():
 g=Trial.new()
 root.add_child(g)
 art=Node3D.new()
 g.add_child(art)
 art.rotation=Vector3(.068,1.35,-.049)
 art.position=Vector3(35.,.012,-43.)
 for id in [0,7,2]:
  var p=ID.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  g.hero=m
  for key in ["bus","privatebus"]:
   for out in [false,true]:exercise(m,key,out)
 g.free()
 for reason in failures:printerr("FAIL ",reason)
 quit(int(not failures.is_empty()))
