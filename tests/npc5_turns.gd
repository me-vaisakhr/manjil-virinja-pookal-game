extends SceneTree
const Looks=preload("res://identity.gd")
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.
func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 var p=Looks.preset(7)
 var failures=0
 var count=0
 for label in ["curve","pivot","stop","sprint","about"]:
  var peak=0.
  var point=0.
  var worst=0.
  var last=0.
  var index=0
  var worstplant=0.
  for j in 8:
   var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
   m.pedestrian=true
   m.phase=j*.124
   var old=[null,null]
   var feet=[null,null]
   var angle=0.
   for n in range(-60,150):
    var a=clampf(n/60.,0.,2.)
    var speed=1.55
    match label:
     "curve":angle=2.4*smoothstep(.13,1.49,a)
     "pivot":
      angle=2.4*smoothstep(.13,1.49,a)
      speed=0.
     "about":angle=minf(PI,maxf(0.,a-.24)*11.8)
     "stop":speed*=1.-smoothstep(.4,.51,a)
     "sprint":speed=4.7*(1.-smoothstep(.34,.58,a))
    m.root.position+=Vector3(-sin(angle),0.,-cos(angle))*speed/60.
    m.root.rotation.y=angle
    g.pose(m,1./60.,speed)
    for i in 2:
     var shoe=m.feet[i]
     var x=shoe.global_position
     if n>0:
      count+=1
      var delta=x.distance_to(old[i])
      if delta>peak:
       peak=delta
       point=a
       index=j
      var rot=shoe.global_basis.get_rotation_quaternion().angle_to(feet[i])
      worst=maxf(worst,rot)
      if n>121:last=maxf(last,delta)
      if speed==0. and n>45:
       var lo=minf(m.feet[0].global_position.y,m.feet[1].global_position.y)
       worstplant=maxf(worstplant,lo-.061*m.root.scale.y)
     old[i]=x
     feet[i]=shoe.global_basis.get_rotation_quaternion()
   m.root.free()
  if peak>(.16 if label=="sprint" else .10) or worst>.30:failures+=1
  if label in ["pivot","stop","sprint"] and (last>.0001 or worstplant>.0001):failures+=1
  print(label," jump ",peak," angle ",worst," at ",point," idx ",index," end ",last," total air ",worstplant)
 g.free()
 print("H5 turns ",count," ankle samples, ",failures," failures")
 quit(int(failures>0))
