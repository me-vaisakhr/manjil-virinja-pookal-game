extends SceneTree
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 func surface_height(_x,_z):return 0.
func _init():call_deferred("go")
func go():
 var g=Trial.new()
 root.add_child(g)
 var m=g.person(Vector3.ZERO,Color("276b71"),Color("f8e5b2"),1)
 m.avatar=true
 for speed in [0.,1.2,1.7,2.,3.48,4.55,6.35,0.]:
  var end=m.phase
  var limits=[999.,-999.]
  var hs=[999.,-999.]
  var acceleration=0.
  var rot=0.
  var old=m.hips.global_position
  var feet=[null,null]
  var slide=0.
  var shoulder=0.
  var heights=[]
  var zmin=1.
  var zmax=-1.
  for frame in 240:
   m.root.position.z-=speed/60.
   g.pose(m,1./60.,speed)
   if frame<45:
    old=m.hips.global_position
    continue
   acceleration=maxf(acceleration,absf(m.hips.global_position.y-old.y))
   old=m.hips.global_position
   hs[0]=minf(hs[0],old.y)
   hs[1]=maxf(hs[1],old.y)
   rot=maxf(rot,absf(m.body.rotation.z))
   shoulder=maxf(shoulder,m.hands[0].global_position.z-m.hands[1].global_position.z)
   heights.append(snapped(old.y,.001))
   for i in 2:
    var shoe=m.feet[i]
    zmin=minf(zmin,shoe.global_position.z-m.root.position.z)
    zmax=maxf(zmax,shoe.global_position.z-m.root.position.z)
    var angle=shoe.global_rotation.x
    var sole=shoe.global_position.y-.035*cos(angle)+.051*sin(angle)-Vector2(.026*cos(angle),.136*sin(angle)).length()
    limits[0]=minf(limits[0],sole)
    limits[1]=maxf(limits[1],sole)
    if sole<.0002:
     if feet[i]!=null:slide=maxf(slide,absf(shoe.global_position.z-feet[i].z))
     feet[i]=shoe.global_position
    else:feet[i]=null
  print("speed=",speed," hip=",hs," max_dy=",snapped(acceleration,.0001)," cycle=",snapped((m.phase-end)/4.,.001)," z=",snapped(zmin,.001)," to ",snapped(zmax,.001)," sole=",limits," slip=",slide," hand=",snapped(shoulder,.01)," roll=",snapped(rot,.01))
  if speed>3.:print(heights.slice(0,33))
 quit()
