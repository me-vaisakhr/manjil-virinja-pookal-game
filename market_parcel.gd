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
