extends RefCounted

# The phone's after-school roster keeps the same joints, cloth, activities
# and equipment. Avoid creating any hidden FamilyCast templates on approach.
const Craft=preload("res://craft.gd")
const Portrait=preload("res://portrait.gd")
const Crowd=preload("res://crowd_lod.gd")
const U=Vector3.UP
const D=Vector3.DOWN
const ENTER=5.
const EXIT=9.
const MAX_DETAIL=3
var compact={}
var pending={}
var frame=-1
var parts=0
var peak_us=0
var upgrades=0

func build(g,p):
 var c=Craft.new()
 c.anatomical=true
 var root=Node3D.new()
 root.hide()
 root.scale=Vector3.ONE*p.height/178.
 g.add_child(root)
 var body=Node3D.new()
 root.add_child(body)
 var m={"root":root,"body":body,"profile":p,"school_light":true,
  "arms":[],"fore":[],"hands":[],"legs":[],"knees":[],"feet":[],
  "woman":p.female,"lap_mix":0.,"phase":p.seed%321*.013,
  "cadence":2.3,"stitch_phase":p.seed*.013,"portrait_range":7.5}
 var shirt=p.shirt
 var skin=p.skin
 var shorts=p.bottom==8
 var leather=Color("38291f")
 c.egg(U*1.122,Vector3(.219,.258,.151),shirt,12,8)
 c.rod(U*.879,U*1.154,.162,shirt,.173,12)
 c.rod(U*1.292,U*1.503,.076,skin,.074,9)
 c.rod(U*1.319,U*1.39,.117,shirt.darkened(.1),.09,10)
 if p.sari:
  c.rod(Vector3(-.154,1.316,-.086),Vector3(.141,.95,-.102),.068,p.cloth,.076,9)
 else:
  for j in 4:c.egg(Vector3(0.,1.25-.084*j,-.154),Vector3.ONE*.008,p.trim,6,4)
 m.bodice=c.flush(body)
 m.head=Node3D.new()
 body.add_child(m.head)
 m.head.position=U*1.429
 Crowd._head(c,p,true)
 if p.hair in [6,7]:
  c.rod(Vector3(0.,.163,.104),Vector3(0.,-.267,.157),.079,p.hair_color,.037,8)
 var face=c.flush(m.head,Portrait.mount(p))
 face.name="Portrait"
 face.scale=Portrait.proportions(p)
 c.egg(U*.02,Vector3(.194,.102,.143),p.cloth,10,6)
 if shorts:c.rod(U*.095,U*.123,.18,leather,.18,10)
 m.hips=c.flush(body,U*.79)
 m.has_wrap=not shorts
 if m.has_wrap:
  # Reuse the deforming skirt/sari, including its independent material.
  m.wrap=g.make_wrap(m.hips,p.cloth,p.sari,p,[1.,.92,1.05,1.11,.97][p.build]*.96)
 else:
  m.wrap=MeshInstance3D.new()
  m.hips.add_child(m.wrap)
 for side in [-1.,1.]:
  c.egg(Vector3.ZERO,Vector3(.087,.08,.087),shirt,8,5)
  c.rod(Vector3.ZERO,D*.201,.087,shirt,.078,8)
  c.rod(D*.194,D*.284,.061,skin,.051,7)
  var arm=c.flush(body,Vector3(side*(.185 if p.female else .207),1.286,0.))
  m.arms.append(arm)
  c.egg(Vector3.ZERO,Vector3.ONE*.052,skin,7,4)
  c.rod(Vector3.ZERO,D*.23,.052,skin,.033,7)
  var wrist=c.flush(arm,D*.284)
  m.fore.append(wrist)
  c.egg(Vector3(0.,-.061,0.),Vector3(.031,.081,.047),skin,8,5)
  c.egg(Vector3(-.022*side,-.053,-.034),Vector3(.016,.038,.019),skin,6,4)
  m.hands.append(c.flush(wrist,D*.23))
  c.rod(Vector3.ZERO,D*.355,.085,skin,.063,8)
  if shorts:c.rod(Vector3.ZERO,D*.268,.097,p.cloth,.095,9)
  var thigh=c.flush(body,Vector3(.104*side,.79,0.))
  m.legs.append(thigh)
  c.egg(Vector3.ZERO,Vector3.ONE*.064,skin,8,5)
  c.rod(Vector3.ZERO,D*.355,.065,skin,.041,8)
  if p.footwear==3:c.rod(D*.178,D*.354,.063,Color("ede6d8"),.045,8)
  var shin=c.flush(thigh,D*.355)
  m.knees.append(shin)
  c.egg(Vector3(0.,-.01,-.051),Vector3(.072,.054,.134),skin if p.footwear==2 else leather,9,5)
  m.feet.append(c.flush(shin,D*.355))
 return m

# Keep the original root (journal, traffic, injuries) and transfer the
# private props. Force the next show_person to pose every replacement joint.
func _swap(cast,i,m):
 var old=cast.people[i]
 old.body.hide()
 m.body.show()
 m.root=old.root
 m.profile=old.profile
 # Both variants use the same skeleton proportions and foot contacts.
 for key in ["phase","rest","stride","pace","footwork","lap_mix","heels","face_cue","family_reaction"]:
  if old.has(key):m[key]=old[key]
  else:m.erase(key)
 m.pedestrian=true
 m.grounded=[null,null]
 m.last_time=-1.
 m.school_pose=""
 m.previous=[]
 m.mix=1.
 m.joints=[m.body,m.head]+m.legs+m.knees+m.feet+m.arms+m.fore+m.hands
 for key in ["bag","bat","pencil","chalk","duster","register","pen"]:
  if old.has(key):m[key]=old[key]
 if m.has("bag"):
  m.bag.reparent(m.body,false)
  m.team=-2
 cast.people[i]=m

func _cancel():
 if pending:
  pending.m.root.queue_free()
  pending={}

func _range(g,m):
 if not m.root.visible:return INF
 var pos=m.root.global_position
 var distance=g.pos.distance_squared_to(pos)
 if is_instance_valid(g.cam) and g.cam.is_inside_tree():
  distance=minf(distance,g.cam.global_position.distance_squared_to(pos+U*m.root.scale.y))
 return distance

func _pinned(g,m):
 # Recovery keeps a reference to the current body's joints between binds.
 return m.has("recovery_pace") or m.root.has_meta(&"road_injury") or g.incidents.people.reactions.has(m.root.get_instance_id())

func _retire(cast,i):
 var m=cast.people[i]
 _swap(cast,i,compact[i])
 m.body.queue_free()
 compact.erase(i)
 cast.lab_light+=1

func update(g,cast,leaving=false,enter=ENTER,exit_radius=EXIT,limit=MAX_DETAIL):
 if not leaving and frame==Engine.get_process_frames():return
 frame=Engine.get_process_frames()
 for i in compact.keys():
  var m=cast.people[i]
  if _pinned(g,m) or (not leaving and _range(g,m)<exit_radius*exit_radius):continue
  _retire(cast,i)
 if leaving:
  _cancel()
  return
 if pending:
  var current=cast.people[pending.id]
  if _range(g,current)>=exit_radius*exit_radius or _pinned(g,current):_cancel()
 if not pending:
  var chosen=-1
  # When the pool is full, reserve replacement work for close interactions.
  var full=compact.size()>=limit
  var closest=2.5*2.5 if full else enter*enter
  for i in cast.people.size():
   var m=cast.people[i]
   if not m or not m.has("school_light"):continue
   var distance=_range(g,m)
   if distance<closest and not _pinned(g,m):
    closest=distance
    chosen=i
  if chosen<0:return
  if full:
   var farthest=enter*enter
   var replace_id=-1
   for i in compact:
    var m=cast.people[i]
    var distance=_range(g,m)
    if distance>farthest and not _pinned(g,m):
     farthest=distance
     replace_id=i
   if replace_id<0:return
   _retire(cast,replace_id)
  var p=cast.people[chosen].profile.duplicate(true)
  var random=RandomNumberGenerator.new()
  random.seed=p.seed
  pending={"id":chosen,"part":0,"p":p,"state":random.state,"batch":Craft.new()}
 _advance(g,cast)

# A single private job, at most one step per draw. No changes to village
# randomness, the general cast, or the household style cache.
func _advance(g,cast):
 var started=Time.get_ticks_usec()
 var state=g.rng.state
 var batch=g.b
 g.b=pending.batch
 g.rng.state=pending.state
 var p=pending.p
 var i=pending.id
 match pending.part:
  0:
   pending.m=g.person_upper(Vector3.ZERO,0.,p,g.rr(0,6))
   pending.m.root.hide()
  1:Portrait.build_skin(g,pending.m,p)
  2:Portrait.build_eyes(g,pending.m,p)
  3:Portrait.build_lips(g,pending.m,p)
  4:g.person_lower(pending.m)
 pending.state=g.rng.state
 g.b=batch
 g.rng.state=state
 pending.part+=1
 parts+=1
 if pending.part==5:
  var m=pending.m
  compact[i]=cast.people[i]
  m.body.reparent(compact[i].root,false)
  m.root.queue_free()
  _swap(cast,i,m)
  pending={}
  upgrades+=1
  cast.lab_light-=1
 peak_us=maxi(peak_us,Time.get_ticks_usec()-started)
