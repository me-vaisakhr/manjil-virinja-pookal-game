extends RefCounted
# One invitation on arriving at a staffed counter. A short step backwards
# does not count as another visit. Work and actual handovers take priority.
const Pose=preload("res://social_pose.gd")
const D=Vector3.DOWN
const F=Vector3.FORWARD

static func visit(state,near,dt):
 if not near:
  if state.has("age"):
   state.away+=dt
   if state.away>=1.25:state.clear()
  return -1.
 if not state.has("age"):
  state.age=0.
  state.away=0.
 elif state.away>0.:
  # Return during the grace period. Skip the interrupted invitation.
  state.age=4.
  state.away=0.
 state.age=minf(4.,state.age+dt)
 return state.age

static func _window(t,a,b,c,d):
 return smoothstep(a,b,t)-smoothstep(c,d,t)

static func talking(t):
 return (.54<t and t<1.22) or (1.46<t and t<2.07)

static func sales(g,id,s,t):
 var m=s.keeper
 var carrying=t>=.64 and t<2.59 and m.has("nuance")
 if not carrying and s.has("sample") and s.sample.visible:s.sample.hide()
 if t<.25 or t>=3.15 or not m.has("nuance"):return
 var state=m.nuance
 var lift=_window(t,.66,1.26,1.94,2.58)
 var reach=_window(t,.26,.63,2.60,3.15)
 var offer=_window(t,.66,1.33,1.72,2.52)
 var turn=_window(t,1.38,1.70,1.84,2.16)
 # Look at the item while lifting it, then meet the customer's eyes.
 var glance=_window(t,.25,.53,.76,1.14)+_window(t,2.16,2.46,2.67,3.08)
 Pose._tip(state,m.head,Vector3(-.25*glance-.13*turn,.28*glance,-.055*lift))
 if id=="produce":
  # The sample shares its stock mesh with the sorting action. Pick up
  # below the crate rim, show the fruit, then put it back out of sight.
  var wrist=Vector3(-.30-.056*lift,.897+.467*lift+.04*turn,-.238-.076*lift-.064*turn)
  Pose._hand(g,m,state,0,wrist,Vector3(.31,.01,-1.),D,reach,.44)
  if carrying:
   if not s.has("sample"):
    s.sample=MeshInstance3D.new()
    s.sample.name="Mango sample"
    s.sample.mesh=s.stock_piece
    m.hands[0].add_child(s.sample)
   var hand=m.hands[0]
   var centre=hand.to_global(Vector3(.093,-.077,0.))
   s.sample.global_transform=Transform3D(m.root.global_basis*Basis(Vector3.UP,.48*turn),centre)
   s.sample.show()
 else:
  # Across the counter, indicate the stock on the left, or invite the
  # visitor towards the chair and repair bay at the service shops.
  var service=id in ["barber","repair"]
  var point=Vector3(-.33-.187*lift,1.08+(.224 if service else .127)*lift,-.336)
  Pose._hand(g,m,state,0,point,Vector3(-.76,.16 if service else -.22,-1.),D,reach,.72)
 var handover=Vector3(.25+.128*offer,1.19+.066*turn,-.358-.048*offer)
 Pose._hand(g,m,state,1,handover,Vector3(.56,.21,-1.),D,offer,.74)

static func tea(g,m,t,side):
 if t<=0. or t>3. or not m.has("nuance"):return
 # Offer the nearest seat, then indicate the drinks or snacks.
 # Stop as soon as the customer sits so both hands can serve.
 var a=_window(t,.06,.62,1.02,1.74)
 var b=_window(t,.88,1.43,2.07,2.89)
 var nod=_window(t,.12,.43,.5,.86)
 var i=0 if side<0. else 1
 Pose._tip(m.nuance,m.head,Vector3(-.215*nod-.123*a,-side*.21*a-.32*b,-.078*b))
 Pose._hand(g,m,m.nuance,i,Vector3(side*(.25+.181*a),1.08,-.341),Vector3(side*.63,-.13,-1.),D,a,.83)
 Pose._hand(g,m,m.nuance,1-i,Vector3(-side*.318,1.258,-.295),Vector3(-side*.71,.47,-1.),D,b,.63)
