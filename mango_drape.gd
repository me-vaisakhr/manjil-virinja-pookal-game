extends RefCounted

# The wrap is attached to the pelvis, but its pleats follow the leg joints.
# Update these after the mango pose overrides the walking pose.
static func stance(g,m):
 if m.has_wrap:g.finish_clothes(m)

static func bend(g,m,amount:float,pick_at:Vector3=Vector3.INF):
 var a=clampf(amount,0.,1.)
 # Settle the weight over the heels before reaching with the right hand.
 # Leg lengths, targets and hip offset are in unscaled avatar space.
 var point=m.root.to_local(pick_at) if pick_at.is_finite() else Vector3(.32,.035,-.53)
 var low=clampf(.035-point.y,0.,.11)
 var extra=clampf(-point.z-.54,0.,.35)
 var tilt=.029+a*(1.141+low*1.38+.21*extra)
 var pelvis=Vector3(.018*a,.762-.445*a-.08*low*a,(.088-.43*extra)*a)
 m.body.rotation=Vector3(-tilt,0.,0.)
 m.body.position=pelvis-m.body.basis*m.hips.position
 var frame:Basis=m.root.global_basis
 var size0=frame.get_scale().x
 # Keep both soles planted. A planted ankle stays under its hip as the
 # knees travel forward, even when the stone is on a slightly lower bank.
 for i in 2:
  var foot=m.root.to_global(Vector3((i*2.-1.)*.112,0.,0.))
  var slope=frame.z*.115
  var toe=g.surface_height(foot.x-slope.x,foot.z-slope.z)
  var heel=g.surface_height(foot.x+slope.x,foot.z+slope.z)
  var angle=clampf(atan2(toe-heel,.23*size0),-.30,.30)
  var ca=cos(angle)
  var sa=sin(angle)
  var sole=.035*ca-.051*sa+Vector2(.026*ca,.136*sa).length()
  foot.y+=size0*(clampf(((toe+heel)*.5-foot.y)/size0,-.12,.13)+sole)
  g.plant(m,i,foot,-frame.z)
  m.feet[i].global_basis=frame*Basis(Vector3.RIGHT,angle)
 m.head.rotation.x=.29*tilt
 var brace=Vector3(-.273,.91,-.306).lerp(Vector3(-.249,.419,-.302),a)
 g.reach_hand(m,0,m.root.to_global(brace))
 if m.has_wrap:g.finish_clothes(m,smoothstep(.28,.86,a))
