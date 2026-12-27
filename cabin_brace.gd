extends RefCounted
# Live road passengers only. Use chassis coordinates for fixed contacts,
# the moving head/shoulders for self-protection. Drivers keep their grips.
const Hand=preload("res://hand_form.gd")

static func request(m,art,s,bend):
 var panic=0.
 if s.hurt and s.hurt.riders.has(m.root.get_instance_id()):
  var h=s.hurt
  panic=smoothstep(.055,.387,h.age)*(1.-smoothstep(.48*h.duration,.89*h.duration,h.age))
 var brake=smoothstep(0.,1.,s.brake)
 if maxf(brake,panic)<.001:return bend
 # Continue supporting the body while the arms return from the seat.
 var load0=brake*(1.-panic)
 bend.x=minf(.36,bend.x+.185*load0)
 m.cabin_brace=[art,maxf(brake,panic),panic]
 return bend

static func protect(g,m):
 var hold=m.cabin_brace
 m.erase("cabin_brace")
 var art=hold[0]
 var key=art.get_meta(&"fleet_key","")
 var size0=m.root.global_basis.get_scale().x
 var axis=m.root.global_basis.orthonormalized()
 var seat=art.to_local(m.root.global_position)
 var forward=-axis.z
 for i in 2:
  var s=2.*i-1.
  var w=hold[1] if i==0 else smoothstep(.085,1.,hold[1])
  if w<.0001:continue
  var arm=m.arms[i]
  var fore=m.fore[i]
  var hand=m.hands[i]
  var lap_pole=Vector3(-1.7,-.4,-1.15) if m.woman and i==0 else Vector3(s*(1.04 if i==0 else .886),-1.,.35)
  var pole=(m.body.global_basis.orthonormalized()*lap_pole).lerp(axis*Vector3(s*.49,-1.,.18),w)
  var wrist:Vector3
  var out:Vector3
  var digits:Vector3
  var curl=0.
  var yaw=0.
  # Open palms protect the face when there is no reachable forward seat.
  # During recovery the right hand comes back to guard the brow.
  var shield=m.head.get_node("Portrait").to_global(Vector3(s*.155,.052,-.205))
  var guard=(-axis.x*s*.74+axis.y).normalized()
  var dorsal=(forward+axis.y*.09).normalized()
  if key in ["bus","privatebus","taxi"]:
   # coachwork.py cushion(): back is rotated -0.129 about its X axis.
   # Measure palm depth behind the vinyl, in the plane of the backrest.
   var taxi=key=="taxi"
   var height=.432 if taxi else .579
   var y=.264 if taxi else .368
   var x=-s*(.146 if taxi else .173)
   var z=(.764 if taxi else .815)-.245-.0605/cos(.129)-tan(.129)*(y-height*.415)
   out=(axis.z*cos(.129)-axis.y*sin(.129)).normalized()
   digits=axis.y*cos(.129)+axis.z*sin(.129)
   # Roll the open hand slightly toward the little finger. This
   # makes room for the thumb pad without floating the knuckles.
   yaw=-s*.175
   wrist=art.to_global(seat+Vector3(x,y,z))+out*(.029*size0)
   wrist-=forward*.086*sin(w*PI)
  elif key=="jeep" and i==0:
   # Passenger's U-shaped dash grab, 24 mm diameter, left of the dials.
   wrist=art.to_global(Vector3(.435,.476+.043*size0,.384-.039*size0))
   digits=forward
   out=axis.y
   curl=.81*smoothstep(.65,1.,w)
  else:
   wrist=arm.global_position+axis*Vector3(-s*.035,-.016,-.34)*size0
   digits=(axis.y-axis.x*s*.21).normalized()
   out=-forward
  var across=(out*s).cross(-digits).normalized()
  var palm=Basis((-digits).cross(across),-digits,across)*Basis(Vector3.UP,yaw)
  if i==1 and hold[2]>.0:
   var protect0=smoothstep(0.,1.,hold[2])
   wrist=wrist.lerp(shield,protect0)
   wrist+=axis.y*size0*.085*sin(PI*protect0)
   across=(dorsal*s).cross(-guard).normalized()
   palm=palm.slerp(Basis((-guard).cross(across),-guard,across),protect0)
  # Lift clear of the knee before reaching forward. Keep the link lengths
  # fixed even if the passenger has not yet leaned far enough for contact.
  wrist=hand.global_position.lerp(wrist,w)+axis.y*(size0*.104*sin(w*PI))
  var base=arm.global_position
  wrist=base+(wrist-base).limit_length(.5138*size0)
  var elbow=g.limb_joint(base,wrist,pole,.284*size0,.23*size0)
  var lap=hand.global_basis.orthonormalized()
  g.aim_down(arm,elbow-base,size0)
  g.aim_down(fore,wrist-elbow,size0)
  hand.basis=fore.global_basis.orthonormalized().inverse()*lap.slerp(palm,w)
  Hand.flex(hand,lerpf(.18,.90,w)*(1.-curl),curl)
