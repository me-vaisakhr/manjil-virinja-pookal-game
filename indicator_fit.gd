extends RefCounted

# Metres in mounted fleet coordinates, before the steering transform.
# Front, rear, radius, then a corrected brake centre when needed.
# The bus clusters have the same left-to-right colour order on both sides:
# the -X amber is at -.900, the +X amber at +.564. Both central reds are ±.732.
# Lorry bumper inserts face forward, clear of the upright wing marker poles.
const FIT={
 "jeep":[Vector3(0.452,0.172,1.604),Vector3(0.617,0.372,-1.620),0.032],
 "bus":[Vector3(0.943,0.656,3.468),Vector3(0.564,0.914,-5.164),0.030,Vector3(0.732,0.914,-5.165)],
 "privatebus":[Vector3(0.937,1.029,3.461),Vector3(0.564,0.914,-5.164),0.031,Vector3(0.732,0.914,-5.165)],
 "taxi":[Vector3(0.567,-0.031,2.050),Vector3(0.643,0.376,-2.087),0.023],
 "saloon":[Vector3(0.592,0.220,1.877),Vector3(0.606,0.477,-1.899),0.026],
 "matador":[Vector3(0.899,0.597,2.084),Vector3(0.775,0.442,-2.253),0.029],
 "auto":[Vector3(0.469,0.343,1.015),Vector3(0.542,0.155,-1.273),0.020,Vector3(0.542,0.104,-1.269)],
 "pinkauto":[Vector3(0.380,0.310,1.025),Vector3(0.498,0.174,-1.288),0.019,Vector3(0.498,0.125,-1.284)],
 "classic":[Vector3(0.968,0.310,3.142),Vector3(0.930,0.276,-2.641),0.039],
 "goods":[Vector3(0.745,0.139,3.450),Vector3(0.930,0.276,-2.641),0.029],
 "lorry":[Vector3(0.745,0.139,3.450),Vector3(0.930,0.276,-2.641),0.029],
 "bullet":[Vector3(0.174,0.827,0.495),Vector3(0.169,0.560,-1.053),0.030],
 "scooter":[Vector3(0.170,1.001,0.524),Vector3(0.225,0.512,-0.741),0.032],
}

# Rear white lenses in mounted vehicle coordinates. The two bus lamp
# boxes have identical, rather than mirrored, internal layouts.
# Fields are left centre, radius, horizontal scale and optional right X.
const TRUCK=[Vector3(.793,.155,-2.641),.041,1.]
const COACH=[Vector3(.900,.914,-5.165),.034,1.85,-.564]
const REVERSE={
 "jeep":[Vector3(.617,.292,-1.618),.029,1.],
 "taxi":[Vector3(.643,.310,-2.091),.018,2.44],
 "saloon":[Vector3(.606,.197,-1.899),.033,1.],
 "matador":[Vector3(.775,.272,-2.253),.035,1.],
 "auto":[Vector3(.542,.003,-1.264),.026,1.],
 "pinkauto":[Vector3(.498,.025,-1.267),.026,1.],
 "bus":COACH,"privatebus":COACH,
 "lorry":TRUCK,"classic":TRUCK,"goods":TRUCK,
}

# Give the unused section of each three-part cluster frosted glass.
# This only touches the cached base mesh, never a vehicle's on/off state.
static func clear_glass(key,points,colors):
 if key not in ["bus","privatebus","matador"]:return
 var spec=REVERSE[key]
 var left=spec[0]
 var right=spec[3] if spec.size()>3 else -left.x
 var width=.044 if key=="matador" else .075
 for i in points.size():
  var p=points[i]
  if absf(p.y-left.y)>.041 or absf(p.z-left.z)>.034:continue
  if minf(absf(p.x-left.x),absf(p.x-right))>width:continue
  colors[i]=Color("e3dece")*clampf(colors[i].r+.17,.45,1.)
  colors[i].a=1.

# Cars with no spare lens need a socket that remains visible when off.
# One shared mesh per model contains both fittings, including the brackets.
static var sockets={}
static func mount(art,key):
 if key not in ["jeep","auto","pinkauto","lorry","goods","classic"]:return
 var holder
 if sockets.has(key):
  holder=MeshInstance3D.new()
  holder.mesh=sockets[key]
  art.add_child(holder)
 else:
  var c=preload("res://craft.gd").new()
  c.material.roughness=.42
  var spec=REVERSE[key]
  var r=spec[1]
  for sign0 in [-1.,1.]:
   var p=spec[0]*Vector3(sign0,1.,1.)
   var z=Vector3.BACK
   if key in ["lorry","goods","classic"]:
    c.box(p+Vector3(0,.012,.039),Vector3(.102,.116,.049),Color("282823"))
   c.rod(p+z*.032,p+z*.008,r+.008,Color("252925"),-1,16)
   c.rod(p+z*.008,p+z*.004,r+.005,Color("a8a697"),-1,16)
   c.rod(p+z*.004,p+z*.001,r,Color("d6d5c6"),-1,16)
   for j in range(-2,3):
    var x=r*j*.32
    c.box(p+Vector3(x,0,.0007),Vector3(.0016,sqrt(r*r-x*x)*1.7,.001),Color("a5aaa6"))
  holder=c.flush(art)
  sockets[key]=holder.mesh
 holder.name="ReverseSockets"
 holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 holder.visibility_range_end=34.
