extends SceneTree
const Looks=preload("res://identity.gd")
const Guest=preload("res://event_guests.gd")
const Home=preload("res://family_home.gd")
const Sole=preload("res://sole_contact.gd")
class Trial extends "res://cast.gd":
 var hero
 var mode="foot"
 var board={}
 func surface_height(_x,_z):return 0.
var faults={}
var stats={}
var samples=0
func check(ok,key):
 if not ok:faults[key]=true
func track(key,value):
 stats[key]=maxf(stats.get(key,-INF),value)
func _initialize():run.call_deferred()

func run():
 var g=Trial.new()
 root.add_child(g)
 var act=preload("res://event_actions.gd").new()
 var bench=preload("res://commons.gd").new()
 for id in [0,5,7,11,13,14,16]:
  var p=Looks.preset(id)
  var m=g.person(Vector3(1.5,0.,.8),p.shirt,p.cloth,p.hair,p.female,1.26,p)
  g.hero=m
  m.pedestrian=true
  var h=m.root.scale.y
  for what in ["floor","kneel","bench"]:
   var old=[]
   for n in range(121):
    var phase=n/120.
    var w=smoothstep(0.,.48,phase)-smoothstep(.52,1.,phase)
    g.pose(m,1./60.,0.,2 if what!="kneel" else 0)
    if what=="floor":Guest._sit(g,m,w)
    elif what=="kneel":act._kneel(g,m,{"kind":"flowers"},phase,w)
    else:
     bench.getting_up=n>60
     bench._lower(g,m,w,m.root.to_global(Vector3(0.,lerpf(.758,.101+.57/h,w),.36*w)))
    g.finish_clothes(m)
    if id==11:
     var mat=m.wrap.mesh.surface_get_material(0)
     var drape=mat.get_shader_parameter(&"floor_pose")
     check(drape!=null and absf(drape-(w if what=="floor" else 0.))<.0001,"floor drape did not follow pose")
    var pose=[]
    for node in [m.hips,m.head]+m.feet+m.knees+m.hands:
     var pt=m.root.to_local(node.global_position)
     check(pt.is_finite(),what+" finite transforms")
     if old:track(what+" joint travel",pt.distance_to(old[pose.size()]))
     pose.append(pt)
    old=pose
    samples+=1
    for i in 2:
     var local=m.root.global_transform.affine_inverse()*m.feet[i].global_transform
     var pitch=atan2(-local.basis.z.y,local.basis.y.y)
     track(what+" sole penetration",Sole.support(p,pitch)-local.origin.y)
     track(what+" knee penetration",.064-pose[4+i].y)
     check(absf(m.knees[i].position.length()-.355)<.0001 and absf(m.feet[i].position.length()-.355)<.0001,what+" leg length")
    if n==60:
     if what=="kneel":
      track("kneel contact error",absf(pose[5].y-.075))
      check(pose[4].y-pose[5].y>.23 and pose[3].z-pose[2].z>.41,"real half-kneel")
     if what=="floor":
      check(pose[2].x>0. and pose[3].x<0. and pose[4].x<-.245 and pose[5].x>.245,"cross-legged stance")
      if id==11:
       for i in 2:
        var height=pose[6+i].y-pose[4+i].y
        check(height>.145 and height<.183,"resting wrist height over folded knee")
      Home._fold(m,-.686)
      for i in 2:track("meal drift",m.root.to_local(m.feet[i].global_position).distance_to(pose[2+i]))
     if what=="bench":
      check(absf(pose[0].y-.101-.57/h)<.001,"bench height")
      check(pose[2].distance_to(pose[3])>.3,"asymmetric relaxed seat")
    if n==120:
     check(pose[0].y>.745 and m.lap_mix<.0001,"stood up")
  m.root.free()
 for what in ["floor","kneel","bench"]:
  check(stats[what+" joint travel"]<.116,what+" discontinuity")
  check(stats[what+" sole penetration"]<.001,what+" below ground")
  check(stats[what+" knee penetration"]<.004,what+" knee below ground")
 check(stats["kneel contact error"]<.004,"rear knee contact")
 check(stats["meal drift"]<.0001,"meal transition")
 print(stats)
 for k in faults:printerr("FAIL ",k)
 print("H6 seated and floor poses ",samples,", ",faults.size()," failures")
 g.free()
 quit(int(not faults.is_empty()))
