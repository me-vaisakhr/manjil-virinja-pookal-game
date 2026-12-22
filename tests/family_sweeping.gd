extends SceneTree
# Actual household poses on the veranda from the report and a rotated
# district plot. Test contact with and without an approaching visitor.
const Houses=preload("res://households.gd")
const Cast=preload("res://family_cast.gd")
const Day=preload("res://family_day.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const DT=1./60.
var houses=Houses.new()
var problems=0
class Village extends "res://cast.gd":
 var pos=Vector3.ZERO
 var actor={"position":Vector3.ZERO}
 func surface_height(_x,_z):return 0.

func check(ok,reason):
 if not ok:
  if problems<10:printerr("FAIL ",reason)
  problems+=1

func _initialize():run.call_deferred()

func sample(g,h,a):
 houses.cast.build(g,a)
 var m=a.m
 a.task="Sweeping"
 a.speed=0.
 a.p=Houses._station(h,a,a.task)
 a.world=h.frame*a.p
 var local=h.frame.affine_inverse()
 var grounded=0
 var low=9.
 var high=-9.
 var previous
 var pause
 var largest=0.
 var flex=0.
 var idle_ankles=[]
 for i in 620:
  if i==214:
   a.greet=3.8
   a.mood="warm"
  g.pos=h.frame*Vector3(2.8*sin(i*.023),.34,3.6)
  g.actor.position=g.pos
  houses.clock+=DT
  houses._pose(g,h,a,DT)
  if i==0:
   for foot in m.feet:idle_ankles.append(foot.global_position)
  for j in 2:
   check(idle_ankles[j].distance_to(m.feet[j].global_position)<.011,"foot slide")
  check(a.tool.global_position.distance_to(m.hands[0].to_global(Cast.BROOM_GRIP))<.0005,"loose grip")
  flex=maxf(flex,absf(a.tool.global_basis.y.length()-1.))
  var tip=local*a.tool.to_global(-U*Cast.BROOM_LENGTH)
  for side in [-1.,1.]:
   var p=local*a.tool.to_global(X*.136*side-U*Cast.BROOM_LENGTH)
   check(p.y>=.339 and p.y<.401 and absf(p.y-tip.y)<.001,"floating or uneven tip "+str(p))
   check(p.z>2.43 and p.z<2.82,"tip crosses the rail or feet "+str(p))
  if a.greet==0.:
   if tip.y<.345:grounded+=1
   high=maxf(high,tip.x)
   low=minf(low,tip.x)
  elif a.greet<3.2 and a.greet>.6:
   if pause==null:pause=tip
   check(pause.distance_to(tip)<.002 and tip.y<.345,"broom still swinging during greeting")
  if previous!=null:largest=maxf(largest,tip.distance_to(previous))
  previous=tip
 check(largest<.063,"stroke discontinuity")
 check(flex<.022,"broom changes length")
 check(grounded>210 and grounded<335 and high-low>.65,"missing contact or return")
 print("Height ",m.profile.height,", travel ",snappedf(high-low,.001),", ground frames ",grounded,", peak step ",snappedf(largest,.001),", shaft scale error ",snappedf(flex,.0001))
 a.walking=true
 houses._pose(g,h,a,DT)
 check(not a.tool.visible,"broom remains on a departing resident")

func run():
 var g=Village.new()
 root.add_child(g)
 for j in 2:
  var p=Vector3(13.,0.,39.) if j==0 else Vector3(-712.,4.9,581.)
  var frame=Transform3D(Basis(U,-PI*.5 if j==0 else 1.03),p)
  var h={"preset":8 if j==0 else 3,"who":"Thankamma","frame":frame,"k":1.,"index":6}
  Day.assign(h,j)
  for i in 2:sample(g,h,h.family[i])
 print("Sweeping problems ",problems)
 quit(int(problems>0))
