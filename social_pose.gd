extends RefCounted
# Poses on top of the current gait. Store local transforms in the same
# per-rig restore list as Nuance so interruptions cannot accumulate offsets.
const Hand=preload("res://hand_form.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const F=Vector3.FORWARD
static func _layer(s,node,t):
 s.rest.append([node,node.transform,t])
 node.transform=t

static func _tip(s,node,angles):
 var t=node.transform
 t.basis=t.basis*Basis.from_euler(angles)
 _layer(s,node,t)

static func _beat(t,a,b,c,d):
 return smoothstep(a,b,t)-smoothstep(c,d,t)

static func available(m):
 if m.get("ride_active",false) or m.get("lap_mix",0.)>.01 or m.get("holding_cup",false):return false
 if m.get("field_inspection",false) or m.root.has_meta(&"road_injury"):return false
 if m.has("umbrella") and (m.umbrella.get("lift",0.)>.001 or m.umbrella.node.visible):return false
 if m.has("errand_prop") and m.errand_prop.visible:return false
 return true

# Keep the hip pivot and both leg chains in world space while looking
# towards a questioner. The feet and ground solver do not need to replant.
static func _lean(m,s,angles):
 var r=Basis.from_euler(angles)
 var pivot=m.hips.position
 var shift=Transform3D(r,pivot-r*pivot)
 _layer(s,m.body,m.body.transform*shift)
 for leg in m.legs:_layer(s,leg,shift.inverse()*leg.transform)

# Solve a wrist, then orient the palm separately. The shoulder and elbow
# use the same measured links as the prop and vehicle grips.
static func _hand(g,m,s,i,wrist,along,normal,weight,spread):
 if weight<.0001:return
 var arm=m.arms[i]
 var fore=m.fore[i]
 var hand=m.hands[i]
 var sign0=2.*i-1.
 var pole=Vector3(sign0*.91,-.95,.39)
 var elbow=g.limb_joint(arm.position,wrist,pole,.284,.23)
 var upper=Basis(Quaternion(Vector3.DOWN,(elbow-arm.position).normalized()))
 var lower=Basis(Quaternion(Vector3.DOWN,(wrist-elbow).normalized()))
 var digits=along.normalized()
 var across=digits.cross(normal).normalized()
 var up=across.cross(digits).normalized()
 var palm=Basis(up*sign0,-digits,across*sign0)
 for row in [[arm,upper],[fore,upper.inverse()*lower],[hand,lower.inverse()*palm]]:
  var joint=row[0]
  var t=joint.transform
  var dims=t.basis.get_scale()
  t.basis=t.basis.orthonormalized().slerp(row[1],weight).scaled(dims)
  _layer(s,joint,t)
 Hand.flex(hand,weight*spread,0.)

static func passing(g,m,s):
 var cue=m.passing_ack
 var t=cue.phase
 var bow=_beat(t,.07,.36,.41,.78)
 var known=cue.familiar
 var side=cue.side
 _tip(s,m.head,Vector3(-(.205 if known else .132)*bow,0.,side*.054*bow))
 if not known or not available(m):return
 # A small palm to the heart acknowledges someone without stopping them
 # or turning a low-key greeting into another overhead wave.
 var w=_beat(t,.015,.36,.61,.995)
 _hand(g,m,s,0,Vector3(-.125,1.176,-.216),Vector3(.92,.43,.03),Vector3.BACK,w,.13)

static func conversation(g,m,s):
 var cue=m.street_exchange
 var t=cue.time
 var ask=cue.first
 var start=.47 if ask else 3.47
 var end=3.12 if ask else 6.27
 var own=t-start
 var other=t-(3.47 if ask else .47)
 var speak=_beat(t,start-.14,start+.37,end-.42,end+.08)
 var listen=_beat(other,-.12,.59,2.13,2.77)
 var nod=_beat(other,1.05,1.39,1.47,1.96)
 var accent=_beat(own,.42,.79,.95,1.54)
 var follow=_beat(own,1.28,1.84,1.98,2.48)
 var side=1. if ask else -1.
 var familiarity=cue.warmth
 var gain=clampf(.82+.14*familiarity+.13*float(m.profile.manner==1),.62,1.)
 # Never pull the hands or torso off a counter, tool or an umbrella.
 if not cue.free or not available(m):
  _tip(s,m.head,Vector3(-.105*nod,0.,0.))
  return
 var lean=-.079*listen-.038*speak-.062*accent
 _lean(m,s,Vector3(lean,side*(.105*accent-.073*follow),-.043*side*listen))
 _tip(s,m.head,Vector3(-.82*lean-.183*nod+.062*accent,-.085*side*accent,.096*side*listen))
 var i=1 if ask else 0
 var wrist=Vector3(side*(.255+.088*follow),1.038+.173*accent+.096*follow,-.334-.096*follow)
 var fingers=Vector3(side*(.08+.45*follow),.21+.40*accent,-1.)
 var palm=Vector3(-side*.42,1.,-.15)
 if not ask:
  # The reply starts close to the speaker, then opens out to the side.
  wrist=Vector3(side*(.124+.237*accent+.081*follow),1.142+.15*accent,-.248-.111*accent-.12*follow)
  fingers=Vector3(side*(-.66+1.36*accent),.39+.25*follow,-.83)
  palm=Vector3(-side*.58,.71,.18)
 _hand(g,m,s,i,wrist,fingers,palm,speak*gain,.69)
 var balance=_beat(own,.36,1.08,1.48,2.32)
 var secondary=Vector3(-side*(.25+.095*balance),1.043+.074*accent,-.348)
 _hand(g,m,s,1-i,secondary,Vector3(-.32*side,.13,-1.),U,balance*gain*(.95 if ask else .59),.52)
