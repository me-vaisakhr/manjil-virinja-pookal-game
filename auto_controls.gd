extends RefCounted

# The Bajaj steering tube sweeps towards the bench. Both rubber sleeves
# spin about their own tube, independent of lock. +X is the driver's left.
const Builder=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const RUBBER=Color("211f1d")
const STEEL=Color("adaeaa")
const IVORY=Color("ffe6ac")
const HINGE=Vector3(-.062,.001,.044)
const DETENT={-1:.38,0:.132,1:.255,2:.0,3:-.215,4:-.43}
var sleeves=[]
var clutch
var fingers=[]
var gear=1
var starting=.255
var selector=.255
var throttle=0.
var squeeze=0.

func _pivot(parent,name0,at):
 var n=Node3D.new()
 n.name=name0
 n.position=at
 parent.add_child(n)
 return n

func attach(wheel):
 sleeves.clear()
 var b=Builder.new()
 b.anatomical=true
 for i in 2:
  var side=1.-2.*i
  var head=_pivot(wheel,"GearHousing" if i==0 else "ThrottleHousing",Vector3(.17*side,0.,-.129*.352))
  head.rotation.y=side*atan(.352)
  b.rod(-side*X*.084,-side*X*.055,.026,Color("454644"),.026,20)
  b.rod(-side*X*.056,-side*X*.052,.027,STEEL,.027,20)
  b.box(Vector3(-.067*side,.026,0.),Vector3(.014,.005,.004),IVORY)
  b.flush(head)
  var grip=_pivot(head,"TwistShift" if i==0 else "Throttle",Vector3.ZERO)
  sleeves.append(grip)
  b.rod(-side*X*.052,side*X*.1,.019,RUBBER,.019,20)
  for n in 18:
   var v=Y.rotated(X,TAU*n/18.)*.019
   b.rod(v-X*side*.034,v+X*side*.096,.0012,Color("48443e"))
  b.rod(side*X*.097,side*X*.105,.020,STEEL,.019,16)
  b.rod(-side*X*.052,-side*X*.034,.027,Color("383330"),.027,20)
  # Ivory index line on the collar and on the exposed outer end.
  for offset in [-.043,.082]:
   b.box(Vector3(offset*side,.027 if offset<0. else .020,0.),Vector3(.016,.002,.004),IVORY)
  if i==0:
   b.rod(-X*.046,HINGE,.012,STEEL,.009,12)
   b.rod(HINGE-Y*.011,HINGE+Y*.011,.006,Color("665744"))
  b.flush(grip)
 # A pivoting clutch blade, not a second throttle. Service braking uses
 # the suspended pedal. The left hand and lever rotate together in gear.
 clutch=_pivot(sleeves[0],"ClutchBlade",HINGE)
 b.rod(Vector3.ZERO,X*.133,.0063,STEEL,.0056,12)
 b.rod(X*.133,X*.15-Z*.006,.0057,STEEL)
 b.egg(X*.15-Z*.006,Vector3.ONE*.0085,STEEL)
 b.flush(clutch)

func hand(palm,skin):
 # Each fingertip follows its own point on the blade. The thumb
 # stays wrapped around the grip throughout the change.
 fingers.clear()
 var b=Builder.new()
 b.anatomical=true
 for j in 4:
  var finger=[]
  for n in 3:
   b.rod(Vector3.ZERO,Z,.0091,skin,.0085,9)
   var link=b.flush(palm)
   finger.append(link)
  b.egg(Vector3.ZERO,Vector3(.0085,.009,.0085),skin,9,6)
  finger.append(b.flush(palm))
  fingers.append(finger)

func _link(mesh,a,b):
 var d=b-a
 mesh.transform=Transform3D(Basis(Quaternion(Z,d.normalized())).scaled_local(Vector3(1.,1.,d.length())),a)

func update(clocks):
 # Start the selector movement only after the clutch starts releasing.
 if clocks.gear!=gear:
  starting=selector
  gear=clocks.gear
 var crossing=smoothstep(.22,.78,clocks.elapsed/clocks.duration)
 selector=lerpf(starting,DETENT.get(gear,0.),crossing)
 throttle=-.59*clocks.effort.z
 squeeze=clocks.effort.x
 sleeves[0].rotation.x=selector
 sleeves[1].rotation.x=throttle
 clutch.rotation.y=lerpf(-.295,.134,squeeze)
 for j in fingers.size():
  var x=(j-1.5)*.018
  var knuckle=Vector3(x,.032,.003)
  var blade=clutch.transform*(X*((x-HINGE.x)/cos(clutch.rotation.y)))
  var pad=blade+Z*.014
  var span=pad-knuckle
  var axis=span.normalized()
  var joint=knuckle+span*.54+Vector3(0.,axis.z,-axis.y)*sqrt(maxf(.00003,.038*.038-span.length_squared()*.25))
  var tip=blade+Vector3(0.,-.016,.007)
  var chain=fingers[j]
  _link(chain[0],knuckle,joint)
  _link(chain[1],joint,pad)
  _link(chain[2],pad,tip)
  chain[3].position=tip
