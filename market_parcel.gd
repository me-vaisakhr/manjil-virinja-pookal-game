extends RefCounted

# A folded paper pothi with a cross tie. Keep the folds, string and knot
# in one draw call. The mesh is shared, the attachment belongs to the rig.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const PAPER=Color("cea163")
const TWINE=Color("765332")
static var paper_mesh:ArrayMesh

static func _parcel(m):
 if m.has("market_parcel"):return m.market_parcel
 var item
 if paper_mesh:
  item=MeshInstance3D.new()
  item.mesh=paper_mesh
  m.hips.add_child(item)
 else:
  var b=Craft.new()
  # Full in the middle, pinched at the two folded ends.
  var rim=[U*.077+Z*.069,U*.054+Z*.096,-U*.055+Z*.096,-U*.077+Z*.068,
   -U*.077-Z*.068,-U*.055-Z*.096,U*.054-Z*.096,U*.077-Z*.069]
  for s in [-1.,1.]:
   var end=X*.144*s
   for j in rim.size():
    var p=end+rim[j-1]*.82
    var q=end+rim[j]*.82
    var fold=end+X*.004*s
    if s<0.:
     b.face(rim[j-1],p,q,rim[j],PAPER)
     b.face(p,fold,fold,q,PAPER.darkened(.06*(j%3)))
    else:
     b.face(rim[j-1],rim[j],q,p,PAPER)
     b.face(p,q,fold,fold,PAPER.darkened(.06*(j%3)))
   b.rod(U*.080*s,X*.144+U*.065*s,.0038,TWINE,-1.,5)
   b.rod(U*.080*s,-X*.144+U*.065*s,.0038,TWINE,-1.,5)
   b.rod(end-U*.065,end+U*.065,.0038,TWINE,-1.,5)
  for j in rim.size():b.rod(rim[j-1]*1.015,rim[j]*1.015,.004,TWINE,-1.,5)
  b.egg(U*.083,Vector3(.014,.01,.011),TWINE,6,3)
  for s in [-1.,1.]:b.rod(U*.084,U*.083+(Z*.034+X*.046)*s,.003,TWINE,-1.,5)
  item=b.flush(m.hips)
  paper_mesh=item.mesh
 item.name="Rice parcel"
 m.market_parcel=item
 return item

static func clear(a):
 if a.m and a.m.has("market_parcel"):a.m.market_parcel.hide()

static func show(g,a,stage:String,elapsed:float,bought:bool,stair_t:float=-1.):
 var m=a.m
 if not m:return
 var counter=Vector3(0.,.286,-.455)
 if not bought:
  clear(a)
  if stage=="buy":
   # Pay with one hand, then reach out with both palms for the packet.
   var pay=smoothstep(.25,1.04,elapsed)-smoothstep(1.27,1.9,elapsed)
   g.grasp(m,0,m.hips.to_global(Vector3(-.113,.35,-.49)),pay)
   for i in 2:
    var palm=counter+Vector3((2*i-1)*.139,-.044,0.)
    g.grasp(m,i,m.hips.to_global(palm),smoothstep(1.94+i*.14,2.97,elapsed))
  return
 var item=_parcel(m)
 item.show()
 var lift=smoothstep(3.,4.28,elapsed) if stage=="buy" else 1.
 var lap=m.lap_mix if stage in ["enter","exit","ride"] else 0.
 var at=counter.lerp(Vector3(0.,.253,-.316),lift)
 at.y+=.059*sin(PI*lift)
 at=at.lerp(Vector3(0.,.193,-.24),lap)
 # Tuck it close while climbing. Keep each rail contact authored by
 # bus_steps intact, including the brief handover between the two poles.
 var stairs=stage in ["enter","exit"]
 var tuck=0.
 if stairs:
  tuck=smoothstep(0.,.118,stair_t)-smoothstep(.54,.82,stair_t) if stair_t>=0. else 1.-lap
  at=at.lerp(Vector3(.04,.265,-.23),tuck)
 item.transform=Transform3D(Basis(U,-.18*tuck),at)
 for i in 2:
  var grip=1.
  if stairs:
   if stair_t<0.:continue
   var outer=i==(0 if stage=="exit" else 1)
   var start=.118 if outer else .315
   var end=.412 if outer else .537
   grip=1.-smoothstep(start-.105,start,stair_t)+smoothstep(end,end+.12,stair_t)
  var palm=Vector3((2*i-1)*.139,lerpf(-.044,.016,lap),0.)
  g.grasp(m,i,item.to_global(palm),grip)

# The driver's delivery uses the same folded paper as a market purchase.
# Ownership lives in the quest flags. Only the displayed parcel is stowed
# while the hands belong to another interaction.
static func _available(g,m):
 if g.mode!="foot" or g.board or g.tea or g.hand_anim>0. or g.call_gesture>0.:return false
 if g.swimming.wet or g.swimming.air>0. or g.swimming.blend>.02 or g.oars_and_pedals.pushing:return false
 if g.groves.holding or g.groves.recovery>0. or g.catches.busy() or g.school.playing:return false
 if not g.weather_reaction._free(g) or g.monsoon.reactions.has(m.root.get_instance_id()):return false
 if g.incidents.people.reactions.has(m.root.get_instance_id()):return false
 if m.has("umbrella") and m.umbrella.lift>.001:return false
 return m.hands[0].visible and m.hands[1].visible

static func delivery(g):
 var m=g.hero
 if not g.flags.has("bundle") or g.flags.has("delivered") or not _available(g,m):
  if m.has("market_parcel"):m.market_parcel.hide()
  return
 var item=_parcel(m)
 item.show()
 var moving=smoothstep(.1,1.4,absf(g.speed))
 var brisk=smoothstep(1.5,4.25,absf(g.speed))
 var sway=moving*sin(m.phase*TAU)
 # Partly cancel the walking roll. The parcel has a single rigid frame
 # and each wrist targets its underside independently in that frame.
 var frame=m.hips.global_basis.orthonormalized()
 var upright=m.root.global_basis.orthonormalized()
 var level=frame.slerp(upright,.74)
 var shoulder=m.root.global_basis.x.length()
 var at=m.hips.to_global(Vector3(.011*sway,.302+.046*brisk+.005*moving*cos(m.phase*2.*TAU),-.335+.024*brisk))
 item.global_transform=Transform3D(level.scaled(Vector3.ONE*shoulder),at)
 for i in 2:
  var s=2.*i-1.
  var arm=m.arms[i]
  var fore=m.fore[i]
  var hand=m.hands[i]
  var wrist=item.to_global(Vector3(.151*s,-.098,.058))
  var elbow=g.limb_joint(arm.global_position,wrist,frame*Vector3(.72*s,-1.,.49),.284*shoulder,.23*shoulder)
  g.aim_down(arm,elbow-arm.global_position,shoulder)
  g.aim_down(fore,wrist-elbow,shoulder)
  # Fingers point diagonally inwards. Put the thumbs outside each fold.
  var forward=Vector3(.68*s,0.,.73321).normalized()
  var back=-U*s
  hand.global_basis=(level*Basis(back,forward,back.cross(forward))).scaled(Vector3.ONE*shoulder)
  preload("res://hand_form.gd").flex(hand,.94,0.)
