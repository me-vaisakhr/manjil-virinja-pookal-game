extends "res://workshop_parts.gd"

# Dashboard coordinates are measured from the actual gauge centres in
# coachwork.py. Local +Z points down the road and +X is driver's left.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
# centre, needle length, full-scale km/h, gearbox pivot
const CAR=[Vector3(-.337,.534,.618),.046,140.,Vector3(0,-.019,.556)]
const TRUCK=[Vector3(-.493,1.112,1.617),.052,120.,Vector3(-.209,.598,1.544)]
const COACH=[Vector3(-.642,1.687,2.797),.052,100.,Vector3(-.358,1.173,2.724)]
const AUTO=[Vector3(0,.41465,.59465),.035,80.,null]
const GAUGES={
 "taxi":CAR,"saloon":[Vector3(-.337,.516,.607),.14,140.,CAR[3]],
 "matador":[Vector3(-.439,.698,1.722),.052,120.,Vector3(-.155,.184,1.649)],
 "jeep":[Vector3(0,.501,.417),.058,120.,Vector3(0,-.004,.312)],
 "lorry":TRUCK,"classic":TRUCK,"goods":TRUCK,"bus":COACH,"privatebus":COACH,
 "auto":AUTO,"pinkauto":AUTO,
 "scooter":[Vector3(0,1.09,.393),.028,100.,null],
 "bullet":[Vector3(0,1.05,.424),.028,160.,null]}
var needle
var arm
var lever
var key
var art
var speed_kmh=0.
var gear=1
var gate=Vector2.ZERO
var start_gate=Vector2.ZERO
var elapsed=2.
var duration=.52
var grip=0.
var twist=0.
var change_sign=1.
var bike=false
var last_dark=false
var pedals=[]
var pads=[]
var effort=Vector3.ZERO
var panel=Vector3.ZERO
var foot_floor=0.
# left hand clutch and twist throttle on the auto. Foot pads are indexed
# clutch, brake, accelerator everywhere a three-pedal floor is fitted.
func _pedals(marks):
 pedals=[]
 pads=[]
 effort=Vector3.ZERO
 if bike:return
 var auto=not lever
 panel=Vector3(0,.414,.65) if auto else Vector3(art.get_node("Steering").position.x,GAUGES[key][3].y+.544,GAUGES[key][3].z+.110)
 foot_floor={"jeep":.057,"taxi":-.0235,"saloon":-.0655,"auto":-.082,"pinkauto":-.082,"matador":.024,"bus":1.038,"privatebus":1.038}.get(key,.464)
 if not auto:
  if lookup.is_empty():lookup=JSON.parse_string(FileAccess.get_file_as_string("res://fleet/tooling.kv"))
  # Dashboard exporter emits three identical pads, then the column
  # and gear stick. Use their spans relative to the named shifter so
  # door and body revisions before the dashboard do not affect the rig.
  for record in [["matte","knob",564,4824],["alloy","stick",108,720]]:
   var spans=lookup[key]["Body/"+record[0]][1]
   for row in spans.duplicate():
    if row[0]!=record[1]:continue
    var start=int(row[1])-record[3]
    if spans.any(func(v):return v[0]=="pedal_0"):break
    for i in 3:
     spans.append(["pedal_"+str(i),start+i*record[2],start+(i+1)*record[2]])
    spans.sort_custom(func(a,b0):return a[1]<b0[1])
    break
 var b=Craft.new()
 b.anatomical=true
 for i in 3:
  if auto and i!=1:
   pedals.append(null)
   pads.append(null)
   continue
  marks["pedal_"+str(i)]=null
  var pt=panel+X*(.119-i*.119)-Z*.025
  pt.y=foot_floor+(.09 if i==2 else .118)
  if auto:
   pt.x=-.101
   pt.z=.638
  if key=="matador" and i==2:pt.x+=.028
  # Suspended brake and clutch. The long throttle is floor-hinged.
  var up=Vector3(0.,.82,.57)
  var base=pt+(-up*.065 if i==2 else Vector3(0.,.218,.096))
  var joint=pivot(art,base,["Clutch","Brake","Throttle"][i])
  var end=pt-base
  var orient=Basis(X,.605)
  var h=.137 if i==2 else .076
  var w=.045 if i==2 else .073
  b.rod(Vector3.ZERO,end,.009,Color("636663"))
  b.rod(-X*.017,X*.017,.011,Color("454947"))
  b.box(end,Vector3(w,h,.014),Color("545753"),orient)
  b.box(end-orient.z*.008,Vector3(w-.005,h-.005,.009),Color("282726"),orient)
  for j in range(-3,4):
   var rib=end+orient.y*h*j*.129-orient.z*.013
   b.rod(rib-X*(w*.415),rib+X*(w*.415),.00165,Color("79746a"),-1,6)
  b.flush(joint)
  var pad=Node3D.new()
  joint.add_child(pad)
  pad.transform=Transform3D(orient,end-orient.z*.015)
  pedals.append(joint)
  pads.append(pad)

func articulate(dt,clutch,brake,gas):
 var pedal=maxf(1.-clutch if gear!=0 else 0.,grip)
 var next=Vector3(pedal,brake,gas*(1.-maxf(grip,brake)))
 effort=effort.move_toward(next,dt*8.4)
 for i in pedals.size():
  if pedals[i]:pedals[i].rotation.x=effort[i]*[-.206,-.138,.36][i]


func attach(model,target,initial=1):
 key=model
 art=target
 gear=initial
 bike=key in ["bullet","scooter"]
 var data=GAUGES[key]
 var parent=art.get_node("Fork") if bike else art
 var centre=data[0]-parent.position if bike else data[0]
 needle=pivot(parent,centre,"LiveSpeedometer")
 var b=Craft.new()
 var col=Color("fb6929")
 if key=="saloon":
  b.rod(Vector3.ZERO,Vector3(0,.044,0),.0028,col,.0018,8)
  b.egg(Vector3.ZERO,Vector3(.005,.005,.003),col)
 else:
  var up=Z if bike else U
  b.rod(-up*data[1]*.16,up*data[1],.0025,col,.0013,7)
 arm=b.flush(needle)
 arm.material_override=arm.mesh.surface_get_material(0)
 arm.material_override.emission_enabled=true
 arm.material_override.emission=Color("df4013")
 arm.material_override.emission_energy_multiplier=.36
 lever=null
 if data[3]!=null:lever=pivot(art,data[3],"GearLever")
 var marks={"knob":lever,"stick":lever,"needle":null}
 _pedals(marks)
 detach(art,model,marks)
 gate=slot(gear)
 elapsed=2.
 speed_kmh=0.
 tick(0.,0.,initial,0.,false)

func slot(n):
 if n==0:return Vector2.ZERO
 if n<0:return Vector2(-1.,-1.)
 return Vector2(1.-floorf((n-1.)*.5),1. if n%2 else -1.)

func tick(dt,speed,next,cut,dark):
 var target=clampf(absf(speed)*3.6,0.,GAUGES[key][2])
 speed_kmh=lerpf(speed_kmh,target,1.-exp(-dt*10.5))
 if target<.01 and speed_kmh<.1:speed_kmh=0.
 var travel=speed_kmh/GAUGES[key][2]
 # The eye looks along +Z, so driver-right is decreasing local X.
 if key=="saloon":needle.position.x=lerpf(-.196,-.478,travel)
 elif bike:needle.rotation.y=lerpf(2.11,-2.11,travel)
 else:needle.rotation.z=lerpf(-2.205,2.205,travel)
 if dark!=last_dark:
  last_dark=dark
  arm.material_override.emission_energy_multiplier=.95 if dark else .36
 if next!=gear:
  change_sign=signf(next-gear)
  start_gate=gate
  gear=next
  duration=clampf(cut+.296,.541,.752) if lever else .29
  elapsed=0.
 elapsed+=dt
 var f=clampf(elapsed/duration,0.,1.)
 grip=smoothstep(0.,.305,f)*(1.-smoothstep(.69,1.,f))
 twist=sin(f*PI)*change_sign if f<1. else 0.
 if not lever:return
 var end=slot(gear)
 # Withdraw through neutral, move across the gate, then engage.
 gate=Vector2(lerpf(start_gate.x,end.x,smoothstep(.415,.575,f)),start_gate.y*(1.-smoothstep(.31,.46,f))+end.y*smoothstep(.54,.68,f))
 lever.basis=Basis(Z,-gate.x*.118)*Basis(X,gate.y*.145)

func knob():
 return lever.to_global(Vector3(0,.415,-.145))

func hand_target(rim:Transform3D):
 if not lever:
  return rim*Transform3D(Basis(X,-twist*.424),Vector3.ZERO)
 if grip<=0.:return rim
 # Fingers curl across the knob. The palm leads on approach and lifts
 # slightly clear before tracking back to the left edge of the wheel.
 var dst=Transform3D(art.global_basis.orthonormalized()*Basis(U,.34),knob())
 var result=rim.interpolate_with(dst,grip)
 result.origin+=art.global_basis*(Vector3(.017,.044,-.049)*sin(PI*grip))
 return result
