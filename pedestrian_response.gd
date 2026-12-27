extends RefCounted
# A reversible last layer on the village rigs. Only touched joints are kept
# between ticks. The collision centre remains at the feet during a fall.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const DRAG=7.7
const GRAVITY=9.81
const FALL=3.7
const AID_SECONDS=1.62
var reactions={}
var joints=[]
var faces=[]
var garments=[]
var visibility=[]
var actor=null
var avatar=null

func _id(node):
 if not is_instance_valid(node):return 0
 if node==actor and is_instance_valid(avatar):return avatar.get_instance_id()
 return node.get_instance_id()

func active(node):
 if reactions.is_empty():return false
 var r=reactions.get(_id(node))
 return r!=null and r.kind in ["hit","help","transfer"]

func helper()->bool:
 var r=reactions.get(_id(avatar))
 return r!=null and r.kind=="help"

func _model(g,node):
 actor=g.get("actor")
 if g.get("hero"):
  avatar=g.hero.root
  if node==actor or node==avatar:
   if g.mode!="foot" or g.get("board"):return null
   return g.hero
 for m in g.cast:
  if m.root==node:return m
 var traffic=g.get("presence")
 if traffic:
  for row in traffic.rows:
   if row.root==node and row.get("model"):return row.model
 var service=g.get("incidents")
 if service and service.get("station") and service.station.get("constable") and service.station.constable.root==node:
  return service.station.constable
 # A newly loaded household may precede its first traffic snapshot.
 if g.get("households"):
  for a in g.households.visible:
   if a.m and a.m.root==node:return a.m
 return null

func _begin(g,node,kind,axis,seconds):
 if not is_instance_valid(node):return null
 var m=_model(g,node)
 if not m or not m.has("head") or m.get("ride_active",false):return null
 if m.root!=avatar and not m.root.is_visible_in_tree():return null
 var id=m.root.get_instance_id()
 var old=reactions.get(id)
 if old and (kind!="hit" or old.kind=="hit"):return null
 axis.y=0.
 if axis.is_zero_approx():axis=m.root.global_basis.z
 var r={"m":m,"kind":kind,"age":0.,"end":seconds,"at":m.root.global_position,
  "direction":axis.normalized(),"assisted":false,"speed":0.}
 reactions[id]=r
 if kind!="witness":
  m.root.set_meta(&"road_injury",true)
  m.grounded=[null,null]
 return r

# Resolve the horizontal impulse along the *face* of the vehicle. Sliding
# contact contributes a small amount of tangential drag. Mass is relative
# to the same one-tonne vehicle used in RoadIncidents.
func hit(g,node,velocity:Vector3,speed:float,normal=Vector3.ZERO,mass=1.)->bool:
 if speed<.35 or not is_finite(speed) or not velocity.is_finite():return false
 if not normal.is_finite() or not is_finite(mass) or mass<=0.:return false
 var duration=lerpf(.92,1.54,speed/FALL) if speed<FALL else lerpf(4.4,14.,smoothstep(FALL,13.,speed))
 var motion=Vector3(velocity.x,0.,velocity.z)
 var out=Vector3(-normal.x,0.,-normal.z).normalized()
 if out.is_zero_approx():out=motion.normalized()
 var tangent=(motion-out*motion.dot(out)).limit_length(.18*speed)
 var r=_begin(g,node,"hit",out*speed+tangent,duration)
 if not r:return false
 r.speed=speed
 if speed<FALL:return true
 # A driver needs time to brake, dismount and reach the patient. This
 # window is in play seconds, independent of fast village clock rates.
 if r.m.root!=avatar:r.end=lerpf(11.,15.5,smoothstep(FALL,12.,speed))
 r.launch=r.at
 r.carry=minf(20.,speed*1.08*mass/(mass+.07))
 r.scale_y=maxf(.55,r.m.root.global_basis.y.length())
 # Solve the time for the pelvis to reach the road. On landing the
 # vertical component is lost and sliding is resisted by the ground.
 r.up=minf(1.35,.08*r.carry)
 r.flight=(r.up+sqrt(r.up*r.up+2.*GRAVITY*.605*r.scale_y))/GRAVITY
 r.skid=.72*r.carry
 r.stop=r.carry*r.flight+r.skid*r.skid/(2.*DRAG)
 r.ground=g.surface_height(r.at.x,r.at.z)
 r.room=true
 if g.is_inside_tree():_clearance(g,r)
 # A rear strike pitches the person onto their forearms. Avoid a sudden
 # half-turn to play the same backwards fall for every direction.
 r.prone=r.room and r.m.root.global_basis.z.normalized().dot(r.direction)<-.24
 return true

func _clearance(g,r):
 # Sweep the body width, keeping room ahead of the pelvis for the head.
 # A close wall leaves only enough space to slump in a seated position.
 var query=PhysicsShapeQueryParameters3D.new()
 query.collision_mask=1|2|4|16
 var sphere=SphereShape3D.new()
 sphere.radius=.24
 query.shape=sphere
 query.transform=Transform3D(Basis.IDENTITY,r.at+U*.44)
 var length=r.stop+1.35*r.scale_y
 query.motion=r.direction*length
 var result=g.get_world_3d().direct_space_state.cast_motion(query)
 if result.size()!=2 or result[0]>=1.:return
 var gap=result[0]*length
 r.room=gap>1.35*r.scale_y
 if not r.room:r.brace=clampf(gap/(.85*r.scale_y),0.,1.)
 r.stop=maxf(0.,gap-(1.35 if r.room else .67)*r.scale_y)

func _carry(g,r):
 var flight=minf(r.age,r.flight)
 var slide=clampf(r.age-r.flight,0.,r.skid/DRAG)
 # Evaluate displacement from elapsed time, including a partial landing
 # frame. A 15 Hz browser reaches the same resting point as 60 Hz.
 var distance=minf(r.stop,r.carry*flight+slide*(r.skid-.5*DRAG*slide))
 var next=r.launch+r.direction*distance
 if next.x==r.at.x and next.z==r.at.z:return
 var floor_y=g.surface_height(next.x,next.z)
 var dy=floor_y-r.ground
 if absf(dy)>.37:
  r.stop=maxf(0.,(r.at-r.launch).dot(r.direction))
  return
 next.y=r.at.y+dy
 r.ground=floor_y
 r.at=next
 if r.m.root==avatar:
  actor.global_position=next
  avatar.global_position=next
  if "pos" in g:g.pos=actor.position

func startle(g,node,source:Vector3)->bool:
 if not is_instance_valid(node) or not node.is_inside_tree():return false
 var r=_begin(g,node,"witness",node.global_position-source,1.85)
 if not r:return false
 r.near=1.-smoothstep(3.5,6.8,node.global_position.distance_to(source))
 preload("res://nuance.gd").feel(r.m,"fear",r.end,.93)
 return true

func can_help(node)->bool:
 var r=reactions.get(_id(node))
 if not r or r.kind!="hit" or r.assisted:return false
 return not r.has("flight") or r.age>=r.flight+r.skid/DRAG

func help(g,node)->bool:
 if not can_help(node):return false
 var r=reactions[_id(node)]
 r.assisted=true
 # Leave enough time for both the helper and the patient to rise.
 if r.speed>=FALL:r.end=minf(r.end,maxf(2.85,r.age+2.3))
 if g.get("hero") and g.mode=="foot" and r.m.root!=avatar and actor.global_position.distance_to(r.at)<2.8:
  var helper_pose=_begin(g,actor,"help",actor.global_position-r.m.hips.global_position,AID_SECONDS)
  if helper_pose:
   var patient=r.m
   # Reach for the nearer forearm. Keep this choice stable while they sit up.
   var gap=actor.global_position.distance_squared_to(patient.fore[0].global_position)
   helper_pose.contact=patient.fore[0 if gap<actor.global_position.distance_squared_to(patient.fore[1].global_position) else 1]
 return true

func clear_pose():
 for i in range(joints.size()-1,-1,-1):
  var joint=joints[i]
  if is_instance_valid(joint[0]) and joint[0].transform==joint[2]:
   joint[0].transform=joint[1]
 joints.clear()
 for entry in visibility:
  if is_instance_valid(entry[0]):entry[0].visible=entry[1]
 visibility.clear()
 for f in faces:
  if is_instance_valid(f[0]) and is_equal_approx(f[0].get_blend_shape_value(f[1]),f[3]):
   f[0].set_blend_shape_value(f[1],f[2])
 faces.clear()
 for entry in garments:
  var m=entry[0]
  if is_instance_valid(m.root) and not m.root.is_queued_for_deletion():
   m.lap_mix=entry[1]
   if is_instance_valid(entry[2]):entry[2].finish_clothes(m)
 garments.clear()

func _joint(node,target:Transform3D,weight:float):
 var old=node.transform
 node.transform=target if weight>=1. else old.interpolate_with(target,weight)
 joints.append([node,old,node.transform])

func _turn(node,angles:Vector3,w:float):
 _joint(node,Transform3D(Basis.from_euler(angles),node.position),w)

func _expression(m,blink,talk,w):
 if not m.has("face_anim"):return
 for pair in [[m.face_anim.lids,0,blink],[m.face_anim.mouth,0,0.],[m.face_anim.mouth,1,talk]]:
  var old=pair[0].get_blend_shape_value(pair[1])
  var amount=lerpf(old,pair[2],w)
  pair[0].set_blend_shape_value(pair[1],amount)
  faces.append([pair[0],pair[1],old,amount])

func _show(node,shown):
 if not is_instance_valid(node) or node.visible==shown:return
 visibility.append([node,node.visible])
 node.visible=shown

func _witness(r,look):
 var m=r.m
 var t=r.age
 var flinch=smoothstep(.0,.13,t)*(1.-smoothstep(.25,.92,t))
 var turn=smoothstep(.02,.34,t)*(1.-smoothstep(1.02,r.end,t))
 var side=signf(look) if absf(look)>.01 else 1.
 # Recoil away from the sound. Counter-rotate the legs about their hip
 # sockets to keep the scheduled foot contact intact.
 var occupied=(m.get("work_count",0)>0 or m.get("holding_cup",false)
  or (m.has("umbrella") and m.umbrella.node.visible)
  or (m.has("market_parcel") and m.market_parcel.visible)
  or (m.has("errand_prop") and is_instance_valid(m.errand_prop) and m.errand_prop.visible))
 if not occupied:
  var rest=m.body.transform
  var tilt=Basis(X,.13*cos(look)*flinch)*Basis(Z,-.17*sin(look)*flinch)
  var offset=rest*(U*.79)
  _joint(m.body,Transform3D(tilt*rest.basis,offset-tilt*rest.basis*U*.79),1.)
  for leg in m.legs:
   _joint(leg,m.body.transform.affine_inverse()*rest*leg.transform,1.)
 # Keep the working hand on its task.
 _turn(m.head,Vector3(.16*flinch-.07,clampf(look,-1.05,1.05),side*.06),turn)
 if not occupied:
  # The near-side palm rises first. The second arm guards the chin.
  # Let a distant sound retain just the original, small one-hand reflex.
  for i in 2:
   var s=i*2.-1.
   var leading=s==-side
   var age=t if leading else t-.061
   var guard=smoothstep(0.,.238,age)*(1.-smoothstep(.44,1.13,age))*r.near
   var small=flinch*(1.-r.near) if leading else 0.
   if small>0.:
    _turn(m.arms[i],Vector3(.41,0.,.58*s),small)
    _turn(m.fore[i],Vector3(1.52,0.,-.32*s),small)
   if guard<=0.:continue
   _turn(m.arms[i],Vector3(1.61 if leading else 1.22,0.,.19*s),guard)
   _turn(m.fore[i],Vector3(1.14 if leading else 1.8,0.,-.44*s),guard)
   var h=m.hands[i]
   # Rotate the back of the hand towards the face, fingers up.
   var palm=Basis(Z*s,-U,X*s)
   var target=m.fore[i].global_basis.orthonormalized().transposed()*m.body.global_basis.orthonormalized()*palm
   _joint(h,Transform3D(target,h.position),guard)
   if h is MeshInstance3D and h.mesh and h.mesh.get_blend_shape_count()==2:
    for j in 2:
     var old=h.get_blend_shape_value(j)
     var value=lerpf(old,.92 if j==0 else 0.,guard)
     h.set_blend_shape_value(j,value)
     faces.append([h,j,old,value])
 _expression(m,.84*flinch,.59*turn,turn)

func _pose(g,r,look):
 var m=r.m
 var t=r.age
 var left=r.end-t
 # Umbrellas and work tools have independent root nodes. They must not
 # hang in the air while both hands brace against the ground.
 if m.has("umbrella") and m.umbrella.node.visible:
  _show(m.umbrella.node,false)
  _show(m.hands[1],true)
 for prop in m.get("work_props",[]):_show(prop,false)
 if m.has("market_parcel"):_show(m.market_parcel,false)
 if m.has("errand_prop"):_show(m.errand_prop,false)
 var aid=r.kind=="help"
 var fall=not aid and r.speed>=FALL
 var weight=smoothstep(0.,.15 if aid else .1,t)*smoothstep(0.,.20,left)
 var turn=smoothstep(0.,.29,t)*smoothstep(.12,.53,left)
 var prone=r.get("prone",false)
 if prone:look=wrapf(look+PI,-PI,PI)
 var facing=Basis(U,look*turn)
 var shock=0. if aid else smoothstep(0.,.13,t)*(1.-smoothstep(.18,.64,t))
 var sit=0.
 var down=0.
 var lift_y=0.
 if fall:
  var arc=minf(t,r.flight)
  var drop=(.5*GRAVITY*arc-r.up)*arc/r.scale_y
  sit=clampf(drop/.605,0.,1.)*smoothstep(.20,1.26,left)
  lift_y=maxf(0.,-drop)
  down=smoothstep(.56*r.flight,r.flight+.24,t)*smoothstep(1.22,2.16,left)
 # A conscious patient rolls up to rest on one arm while waiting. Do
 # not make a face-down fall swivel through the ground, or move a
 # patient against a wall. Blend back into the existing push to stand.
 var seated=0.
 if fall and m.root!=avatar and not prone and r.room:
  seated=smoothstep(1.65,3.35,t)*smoothstep(.92,1.96,left)
  down*=1.-seated
 var low=smoothstep(.06,.58,t)*smoothstep(.10,.61,left) if aid else 0.
 # Roll onto an elbow, draw one foot underneath, then move the chest
 # over the planted knee before straightening. Recover the head last.
 var push=smoothstep(.26,1.08,left)*(1.-smoothstep(1.24,1.89,left)) if fall else 0.
 var rise=sin(PI*sit) if fall and left<1.3 else 0.
 var step=sin(PI*smoothstep(.06,.88,t)) if not fall and not aid else 0.
 var back=.09*shock+.11*step+.44*sit+.13*down+.13*low
 var height=.763+lift_y-(0. if fall else .129*shock)-.078*step-.605*sit-.34*low
 # Pelvis clears the ground as the shoulders absorb the last of the roll.
 height=maxf(.158,height)+.028*down
 # Make room for the supporting wrist as the chest leaves the ground.
 if prone and left<2.16:height+=.019*sin(PI*down)
 var lean=(-.13 if fall else .24)*shock-.34*step-.89*low-.72*rise+.25*sit-.52*push
 lean+=(1.13 if r.get("room",true) else .12)*down+.017*sin(t*3.5)*down
 lean-=(.42+.033*sin(t*2.45))*seated
 if r.has("brace"):
  back*=r.brace
  lean*=r.brace
 if prone:
  lean=-lean-1.5*rise-1.2*push
  back=-back
 var basis=facing*Basis(X,lean)
 var hip=facing*Vector3(0.,height,back)
 _joint(m.body,Transform3D(basis,hip-basis*U*.79),weight)
 _turn(m.head,Vector3(-.34*shock-.21*rise-.19*push+(.31 if prone else -.26)*down+.22*low-.24*seated,.12*sin(2.*t),.095*down-.14*seated),weight)
 _expression(m,minf(1.,shock+.45*down+.34*seated),.77*shock+.23*down+.18*seated,weight)
 for i in 2:
  var side=i*2.-1.
  # Solve a pair of equal length leg segments in the sagittal plane.
  # One foot steps back at a lighter contact. Heels stay down as the
  # upper body reclines or pitches forward to stand up again.
  var lift=.113*step if i==1 else 0.
  var heel=.245*step if i==1 else 0.
  heel+=.095*side*(down+low)
  heel+=side*(.13*push+.072*rise)
  var reach=Vector2(height-.08-lift,back-heel)
  var bend=acos(clampf(reach.length()/.71,0.,1.))
  var theta=atan2(reach.y,reach.x)
  if prone:
   # Legs trail the moving hips and extend behind the body. Limit knee
   # flexion by ground clearance as the torso comes onto the forearms.
   var tuck=smoothstep(.58 if i==0 else .87,1.54,t)*smoothstep(.37,1.,left)*(1.-down)
   bend=lerpf(.114*sit,bend,tuck)
   theta=lerpf(-acos(clampf((height-.095)/(.71*cos(.114*sit)),0.,1.)),theta,tuck)
   # An interpolated joint angle alone would drive the ankle underground.
   bend=maxf(bend,acos(clampf((height-.078)/(.71*maxf(.01,cos(theta))),0.,1.)))
  _turn(m.legs[i],Vector3(theta+bend-lean,0.,0.),weight)
  _turn(m.knees[i],Vector3(-2.*bend,0.,0.),weight)
  _turn(m.feet[i],Vector3(bend-theta+(-1.15 if prone else 1.15)*down,.15*side,0.),weight)
  var balance=shock+.65*step
  var arm=.07+.76*balance+.88*low-.52*sit+.71*down+.34*rise
  var elbow=.29+.63*balance+.14*low+.32*sit
  if i==1:
   arm+=.23*step+.12*low+.06*low*sin(t*8.)
   elbow+=.72*down+.41*rise
  var spread=.14+.56*balance+.36*sit+.08*low
  if prone:
   # Raise the hands before hitting the ground, then brace asymmetrically.
   arm=lerpf(arm,.91-.08*side-lean,down)
   elbow=lerpf(elbow,.84+.11*side,down)
  if fall:
   arm+=.48*rise+(.78 if i==1 else -.32)*push
   elbow+=.24*rise+.22*push
   if prone:elbow+=.47*push+.21*rise
   if seated>0.:
    arm=lerpf(arm,.51 if i==1 else -.14,seated)
    elbow=lerpf(elbow,1.82 if i==1 else .12,seated)
    spread=lerpf(spread,.09 if i==1 else .17,seated)
  _turn(m.arms[i],Vector3(arm,0.,side*spread),weight)
  _turn(m.fore[i],Vector3(elbow,0.,-side*(.12+.38*down)),weight)
  _turn(m.hands[i],Vector3(.27*sit-.43*low,0.,0.),weight)
 if aid and low>.01 and is_instance_valid(r.get("contact")):
  # Extend gradually. The normal joint solver keeps the arm at its actual
  # length when a helper is too far away to reach the elbow.
  var target=r.contact.global_position+U*.03
  var arm=m.arms[1]
  var fore=m.fore[1]
  var hand=m.hands[1]
  var rest=[arm.transform,fore.transform,hand.transform]
  g.grasp(m,1,target,low)
  for index in 3:
   var bone=[arm,fore,hand][index]
   joints.append([bone,rest[index],bone.transform])
 if m.has_wrap:
  garments.append([m,m.lap_mix,g])
  m.lap_mix=sit*(1.-down)
  g.finish_clothes(m)

func _release(id,r):
 if r.kind!="witness" and is_instance_valid(r.m.root):
  r.m.root.remove_meta(&"road_injury")
  r.m.root.remove_meta(&"road_patient_seated")
  r.m.grounded=[null,null]
 reactions.erase(id)

func tick(g,dt):
 if joints:clear_pose()
 if reactions.is_empty():return
 for id in reactions.keys():
  var r=reactions[id]
  var node=r.m.root
  if not is_instance_valid(node) or node.is_queued_for_deletion() or r.m.get("ride_active",false) or (node==avatar and g.mode!="foot") or (node!=avatar and not node.is_visible_in_tree()):
   _release(id,r)
   continue
  r.age+=maxf(0.,dt)
  if r.kind=="transfer":
   if r.m.has("umbrella") and r.m.umbrella.node.visible:
    _show(r.m.umbrella.node,false)
    _show(r.m.hands[1],true)
   continue
  if r.kind=="hit" and r.has("flight"):_carry(g,r)
  if r.kind in ["hit","rejoin"] and node!=avatar:
   # Time-based schedules keep advancing. Once ambulatory, walk back
   # towards the schedule point instead of jumping several metres.
   if r.age>=r.end:
    r.kind="rejoin"
    r.at=r.at.move_toward(node.global_position,dt*2.8)
    if r.at.distance_squared_to(node.global_position)>.0001:
     node.global_position=r.at
     continue
   else:node.global_position=r.at
  if r.age>=r.end:
   _release(id,r)
   continue
  var direction=node.global_basis.orthonormalized().transposed()*r.direction
  var look=atan2(direction.x,direction.z)
  if r.kind=="witness":_witness(r,look)
  else:_pose(g,r,look)
