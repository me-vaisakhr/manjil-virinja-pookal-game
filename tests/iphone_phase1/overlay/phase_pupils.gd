extends RefCounted

# The opt-in phone experiment uses the ordinary household schedule and
# pedestrian registry. Only the model for distant walkers changes.
const Craft=preload("res://craft.gd")
const School=preload("res://school_cast.gd")
var parts={}
var riders={}

func setup(commutes):
 # The bus controller can assume direct ownership of its riders' joints.
 for r in commutes.trips:
  if r.a.pupil>=0:riders[r.a.pupil]=true

func wanted(g,a,task,distance):
 if a.pupil<0 or riders.has(a.pupil) or task not in ["Walking home","Walking to school"]:return false
 if a.greet>0. or a.has("exchange") or g.incidents.recovery.records.has(a.id):return false
 if a.m and g.incidents.people.reactions.has(a.m.root.get_instance_id()):return false
 # The player and camera may be on opposite sides of the street.
 var threshold=10. if a.m and a.m.has("lab_pupil") else 12.
 return distance>threshold*threshold and g.cam.global_position.distance_squared_to(a.world)>threshold*threshold

func _shapes(p):
 var parent=Node3D.new()
 var c=Craft.new()
 c.anatomical=true
 var u=Vector3.UP
 var dark=Color("372922")
 c.egg(u*1.093,Vector3(.222,.317,.142),p.shirt,9,6)
 c.rod(u*.853,u*1.147,.191,p.shirt,.19,9)
 c.rod(u*1.30,u*1.512,.079,p.skin,.075,7)
 c.egg(u*1.568,Vector3(.145,.18,.147),p.skin,9,6)
 c.egg(Vector3(0.,1.68,.022),Vector3(.156,.105,.148),p.hair_color,9,5)
 for s in [-1.,1.]:
  c.egg(Vector3(.054*s,1.586,-.133),Vector3(.014,.012,.009),dark,5,3)
  c.egg(Vector3(.14*s,1.55,0.),Vector3(.023,.034,.023),p.skin,5,3)
 if p.female:
  c.rod(u*.516,u*.88,.253,p.cloth,.176,9)
  c.rod(Vector3(0.,1.59,.132),Vector3(.042,1.182,.155),.055,p.hair_color,.024,6)
 else:
  c.rod(u*.77,u*.88,.189,p.cloth,.174,9)
 var trunk=c.flush(parent).mesh
 c.rod(Vector3.ZERO,Vector3(0.,-.424,0.),.087,p.skin,.058,6)
 if not p.female:c.rod(u*.014,-u*.349,.102,p.cloth,.094,7)
 c.rod(-u*.421,-u*.731,.064,p.skin,.04,6)
 c.egg(Vector3(0.,-.762,-.047),Vector3(.073,.051,.121),dark,7,4)
 var leg=c.flush(parent).mesh
 c.rod(Vector3.ZERO,-u*.241,.088,p.shirt,.071,7)
 c.rod(-u*.223,-u*.34,.054,p.skin,.047,6)
 c.rod(-u*.34,Vector3(0.,-.569,-.076),.047,p.skin,.035,6)
 c.egg(Vector3(0.,-.611,-.084),Vector3(.043,.074,.052),p.skin,6,4)
 var arm=c.flush(parent).mesh
 parent.free()
 return [trunk,leg,arm]

func _part(parent,mesh,position):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 parent.add_child(node)
 node.position=position
 return node

func build(g,a):
 # Match FamilyCast's shared appearance and each pupil's individual
 # height, age and personality. Never allocate a full rig to make a proxy.
 var p=School._profile(a.variant)
 var actual=School._profile(a.pupil)
 p.height=actual.height
 p.age=actual.age
 p.seed=actual.seed
 if not parts.has(a.variant):parts[a.variant]=_shapes(p)
 var meshes=parts[a.variant]
 var root=Node3D.new()
 root.name="Family · "+a.who
 g.add_child(root)
 root.scale=Vector3.ONE*p.height/178.
 var trunk=_part(root,meshes[0],Vector3.ZERO)
 var bag={"body":trunk}
 g.school.people._sanji(bag,a.variant)
 var m={"lab_pupil":true,"root":root,"profile":p,"trunk":trunk,"bag":bag.bag,
  "lap_mix":0.,"legs":[],"arms":[],"grounded":[null,null]}
 for s in [-1.,1.]:
  m.legs.append(_part(root,meshes[1],Vector3(s*.102,.813,0.)))
  m.arms.append(_part(trunk,meshes[2],Vector3(s*.209,1.312,0.)))
 a.m=m
 a.last=-1.

func pose(a,clock,dt):
 var m=a.m
 m.root.position=a.world
 m.root.rotation.y=a.yaw if a.last<0. else lerp_angle(m.root.rotation.y,a.yaw,1.-exp(-dt*11.))
 var phase=clock*a.speed*TAU/(1.74*m.root.scale.y)+a.pupil
 var stride=sin(phase)
 m.trunk.position.y=.018*(1.-stride*stride)
 for i in 2:
  var side=i*2.-1.
  var swing=stride*side
  m.legs[i].rotation.x=.46*swing
  m.legs[i].position.y=.813-.047*swing*swing
  m.arms[i].rotation=Vector3(-.22*swing+.08,0.,.09*side)
 a.last=clock
