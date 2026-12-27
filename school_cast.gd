extends RefCounted

# School residents use the same tailoring, faces, foot solver and animation
# clips as the villagers. Their indices must never enter the save roster.
const Craft=preload("res://craft.gd")
const Identity=preload("res://identity.gd")
const Nuance=preload("res://nuance.gd")
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const PUPILS=40
const N=PUPILS+5
const Rig=preload("res://village_rig.gd")
var bags={}
const NAMES=["Anil","Indu","Navas","Maya","Sabu","Bina","Raju","Asha","Saleem","Lissy","Biju","Jaya","Farhan","Rani","Kiran","Bindu",
 "Anoop","Sheela","Mahesh","Daisy","Rahim","Usha","Jomon","Sreedevi",
 "Vinu","Marykutty","Vinod","Fathima","George","Sini","Jithu","Mini",
 "Ramesh","Beena","Nandu","Rema","Anwar","Anju","Ajith","Reena",
 "Janaki","Ravi","Omana","Thomas","Naseema"]
var people=[]
var village
# FamilyCast builds its child profiles here. Resolve its hand solver after
# both scripts have loaded, keeping one wrist-contact implementation.
var family=load("res://family_cast.gd")
var bat_mesh:Mesh
var pencil_mesh:Mesh
var chalk_mesh:Mesh
var props=preload("res://classroom_props.gd").new()
var shirts=[]
var uniforms={}
var limbs={}

static func _profile(i):
 var p=Identity.preset(13+i%2 if i<PUPILS else [2,0,8,0,2][i-PUPILS])
 p.seed+=7817+971*i
 p.skin=Color(Identity.SKIN[[3,6,5,2,4,5,2,4,6,5,3,6,5,4,3][i%15]])
 p.face=(p.face+i*5)%6
 p.eyes=(i*3+1)%5
 p.nose=(i+3)%5
 p.manner=(2*i+1)%5
 p.expression=1 if i%3 else 2
 if i<PUPILS:
  p.age=[8,9,10,7,6][i/8]+(i%2)
  p.height=[129,135,140,124,119][i/8]+(i*3%7)-3
  p.hair=([6,7,6,5,6,7] if p.female else [3,0,2,1,3,0])[(i>>1)%6]
  p.hair_color=Color(Identity.HAIR[i%3])
  p.glasses=1 if i==8 else 0
 else:
  p.shirt=[Color("743a4d"),Color("649076"),Color("295c60"),Color("d5d6b5"),Color("6b4057")][i-PUPILS]
  p.cloth=[Color("e6ab52"),Color("f5ebca"),Color("bb6354"),Color("e7ece6"),Color("99b5a2")][i-PUPILS]
  p.hair=[5,0,6,3,5][i-PUPILS]
  p.towel=false
  if i==PUPILS+1:p.bottom=1
 return Identity.derive(p)

func warm(g)->bool:
 var i=people.size()
 if i>=N:return true
 village=g
 var p=_profile(i)
 var m
 var copy=i>=12 and i<PUPILS
 if copy:
  m=Rig.clone(g,people[i%12])
  m.profile.height=p.height
  m.profile.age=p.age
  m.profile.seed=p.seed
  m.root.scale=Vector3.ONE*p.height/178.
  m.phase=p.seed%321*.013
 else:
  var state=g.rng.state
  var batch=g.b
  g.b=Craft.new()
  g.rng.seed=p.seed
  m=g.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,p)
  g.cast.pop_back()
  g.b=batch
  g.rng.state=state
 m.root.name="School · "+NAMES[i]
 m.root.hide()
 m.pedestrian=true
 m.grounded=[null,null]
 m.last_time=-1.
 m.school_pose=""
 m.joints=[m.body,m.head]+m.legs+m.knees+m.feet+m.arms+m.fore+m.hands
 m.previous=[]
 m.mix=1.
 if i<PUPILS and not copy:
  _equipment(m)
  _sanji(m,i)
  # Share identical geometry only. Skin, joints and the cloth shader
  # must still match each child and move independently.
  if not uniforms.has(p.bottom):uniforms[p.bottom]=m
  else:
   var base=uniforms[p.bottom]
   for j in 2:
    m.feet[j].mesh=base.feet[j].mesh
   m.hips.mesh=base.hips.mesh
  var key=[p.bottom,p.skin]
  if limbs.has(key):
   for j in 2:
    for part in ["arms","fore","hands","legs","knees"]:
     m[part][j].mesh=limbs[key][part][j].mesh
  else:limbs[key]=m
 elif i>=PUPILS:
  if chalk_mesh==null:
   var chalk=Craft.new()
   chalk.rod(-F*.016,F*.072,.0105,Color("fff4dc"),.009,7)
   m.chalk=chalk.flush(m.root)
   chalk_mesh=m.chalk.mesh
  else:
   m.chalk=MeshInstance3D.new()
   m.chalk.mesh=chalk_mesh
   m.root.add_child(m.chalk)
  m.chalk.hide()
  props.setup(m)
 people.append(m)
 return people.size()==N

func build(g):
 while people.size()<N:warm(g)

func _sanji(m,i):
 var index=i%5
 if not bags.has(index):
  var c=Craft.new()
  var shade=Color(["a86435","384f6a","a48251","833d35","385d51"][index])
  var seam=Color("efd09c")
  var bag=Vector3(-.242,.798,.071)
  c.box(bag,Vector3(.128,.35,.39),shade)
  c.box(bag-X*.067+U*.077,Vector3(.023,.168,.397),shade.lightened(.12))
  for z in [-.15,-.13,.115]:
   c.box(bag-X*.08+Vector3(0,.077,z),Vector3(.006,.166,.009),seam)
  c.box(bag-X*.082,Vector3(.018,.108,.039),Color("623a27"))
  c.box(bag-X*.093-U*.023,Vector3(.012,.028,.033),seam)
  # A wide cotton sling across the chest and over the shoulder.
  for side in [-1.,1.]:
   var pts=[Vector3(.142,1.37,.02),Vector3(.108,1.29,side*.149),Vector3(-.119,1.085,side*.166),bag+Vector3(0,.121,.17*side)]
   for j in 3:
    c.rod(pts[j],pts[j+1],.023,shade,.023,5)
  var sample=c.flush(m.body)
  bags[index]=sample.mesh
  sample.free()
 m.bag=MeshInstance3D.new()
 m.bag.mesh=bags[index]
 m.body.add_child(m.bag)
 m.bag.name="Sanji"

func _equipment(m):
 if bat_mesh==null:
  var c=Craft.new()
  c.rod(-U*.128,U*.197,.021,Color("36271f"),.018)
  c.box(U*.475,Vector3(.132,.596,.061),Color("e3b87a"))
  c.box(U*.316+F*.032,Vector3(.105,.117,.009),Color("253957"))
  c.box(U*.248+F*.032,Vector3(.105,.019,.01),Color("b2442d"))
  m.bat=c.flush(m.root)
  bat_mesh=m.bat.mesh
  c.rod(-U*.061,U*.143,.011,Color("efaa2b"),.011,5)
  c.rod(-U*.061,-U*.084,.011,Color("342820"),.001,5)
  m.pencil=c.flush(m.root)
  pencil_mesh=m.pencil.mesh
  # Keep collar, buttons, handloom folds and the original uniform. Tint
  # just the light cotton on the torso during a game.
  var shader=Shader.new()
  shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform vec3 colour : source_color;
void fragment(){
 float cotton=smoothstep(.46,.76,COLOR.g)*smoothstep(.31,.62,COLOR.b);
 ALBEDO=COLOR.rgb*mix(vec3(1.),colour,cotton);
 ROUGHNESS=.86;
}"""
  for shade in [Color("cd372c"),Color("357aea")]:
   var dye=ShaderMaterial.new()
   dye.shader=shader
   dye.set_shader_parameter("colour",shade)
   shirts.append(dye)
 else:
  m.bat=MeshInstance3D.new()
  m.bat.mesh=bat_mesh
  m.root.add_child(m.bat)
  m.pencil=MeshInstance3D.new()
  m.pencil.mesh=pencil_mesh
  m.root.add_child(m.pencil)
 m.pencil.hide()
 m.bat.hide()
 m.team=-1

func hide_person(i:int):
 if i<people.size():people[i].root.hide()

# Read the viewing camera, not the player's position. Never throttle a
# route, a ball contact, a team change or a blend between different poses.
# Spreading the samples over the register avoids 45 simultaneous solves.
func _defer(i,m,at,pose,t,team):
 if village.test or not m.root.visible or m.mix<1. or t<=m.last_time:return false
 if pose!=m.school_pose or (i<PUPILS and team!=m.team) or m.root.position!=at:return false
 if pose not in ["idle","sit","write","eat","hand","teach","assembly","chalk"]:return false
 var cam=village.get("cam")
 if not is_instance_valid(cam) or not cam.is_inside_tree():return false
 var chest=at+U*m.root.scale.y
 var distance=cam.global_position.distance_squared_to(chest)
 if distance<9.:return false
 var rate=0.
 if not cam.is_position_in_frustum(chest):rate=4.
 else:
  var budget=village.get("distance_lod")
  var mobile=budget and (budget.get("phone") or budget.get("safe"))
  var near=5. if mobile else 8.
  if distance<near*near:return false
  var medium=11. if mobile else 16.
  rate=(15. if mobile else 20.) if distance<medium*medium else (7. if mobile else 10.)
 var offset=fposmod(float(i)*.618034,1.)
 return floori(t*rate+offset)==floori(m.last_time*rate+offset)

func show_person(i:int,at:Vector3,yaw:float,pose:String,t:float,intensity:float,team:int,target=Vector3.ZERO):
 var m=people[i]
 var root=m.root
 if _defer(i,m,at,pose,t,team):return
 var snap=not root.visible or t-m.last_time>.38 or root.position.distance_squared_to(at)>2.25
 var dt=clampf(t-m.last_time,0.,.10) if not snap else .016
 m.last_time=t
 Nuance.clear_pose(m)
 if snap:
  m.grounded=[null,null]
  m.mix=1.
 elif pose!=m.school_pose:
  # Interpolate from the last displayed pose when putting a hand up,
  # starting to write or getting up from the bench.
  m.previous.clear()
  for bone in m.joints:m.previous.append(bone.transform)
  m.was_seated=m.lap_mix
  m.mix=0.
  m.duration=.14
  if pose in ["kick","bowl"]:m.duration=.046
  elif pose in ["sit","write","eat","hand"]:m.duration=.36
  elif m.was_seated>.5:m.duration=.24
 m.school_pose=pose
 root.position=at
 root.rotation.y=yaw if snap else lerp_angle(root.rotation.y,yaw,1.-exp(-dt*13.))
 root.show()
 var seated=pose in ["sit","write","eat","hand","glance"]
 var speed=intensity if pose in ["walk","run","carry"] else 0.
 village.pose(m,dt,speed,2 if seated else 0)
 if i<PUPILS:
  m.bag.visible=team<0 and pose not in ["cheer","hop"] and at.z> -54.
  if m.bag.visible and pose in ["idle","assembly","walk","run"]:
   # Rest the bag-side hand on the diagonal sling. An ordinary hanging
   # arm would pass through the satchel and disappear below the elbow.
   var grip=.014*(i%5-2)
   var wrist=Vector3(-.152+grip,1.102+grip*.91,-.197)
   family._present(village,m,0,wrist,Basis(Vector3.BACK,-.81)*Basis(X,PI+.12),1.,.11)
  m.pencil.visible=pose=="write" and m.mix>.78
  m.bat.visible=pose=="bat" or pose=="carry"
  if team!=m.team:
   m.team=team
   m.bodice.material_override=null if team<0 else shirts[team]
 var time=t+m.profile.seed*.007
 if speed<.01:m.head.rotation=Vector3(.016*sin(time*3.),.073*sin(time*1.68),0.)
 if i>=PUPILS:m.chalk.visible=pose=="chalk"
 if seated:
  _desk(m,pose,time)
  if pose=="glance":_glance(m,target,intensity)
  elif pose=="hand" and target!=Vector3.ZERO:_answer(m,target,intensity)
  elif pose=="sit" and target!=Vector3.ZERO:_glance(m,target,.71*intensity)
 elif pose=="assembly":
  # Each pupil joins the quiet moment at a slightly different time.
  # The head settles after the hands and comes back up before release.
  var lift=smoothstep(0.,.74,intensity)-smoothstep(5.15,5.93,intensity)
  var bow=smoothstep(.47,1.22,intensity)-smoothstep(4.48,5.23,intensity)
  if lift>0.:family._namaskaram(village,m,lift,intensity)
  m.head.rotation.x-=(.39+.065*sin(time*1.34))*bow
  m.head.rotation.y*=1.-bow
 elif pose in ["address","dismiss"]:
  _gesture(m,target,pose=="dismiss",intensity)
 elif pose=="carry":
  var beat=sin(m.phase*TAU)
  _hand(m,1,Vector3(.349,.913+.065*beat,-.047+.108*beat))
 elif pose in ["roll","wipe","correct"]:
  props.pose(self,m,pose,intensity)
 elif pose=="chalk":
  # Move along a line of small connected strokes on the slate. Reach
  # from the shoulder, leaving room for the length of chalk in the grip.
  var script=fposmod(time*.635,1.)
  var pen_x=-.34+.302*smoothstep(.0,.78,script)-.265*smoothstep(.8,1.,script)
  var pen_y=1.443+.042*sin(39.*script)+.019*cos(84.*script)
  m.head.rotation=Vector3(.07,-pen_x*.72,.015)
  _hand(m,0,Vector3(pen_x,pen_y,-.424/root.scale.y))
 elif pose=="teach":
  m.head.rotation.y=.318*sin(time*1.49)
  _hand(m,0,Vector3(-.204+.165*cos(time*3.),1.372+.163*sin(time*3.),-.468))
  _hand(m,1,Vector3(.124,1.02,-.299))
  if target!=Vector3.ZERO:
   var to=m.root.to_local(target)
   m.head.rotation.y=lerp_angle(m.head.rotation.y,atan2(-to.x,-to.z),intensity)
   m.head.rotation.x=-.23*intensity
   # The teacher gives the floor to the child, then waits.
   _hand(m,0,Vector3(-.204+.165*cos(time*3.),1.372+.163*sin(time*3.),-.468).lerp(Vector3(-.30,1.18,-.47),intensity))
 elif pose in ["kick","bat","bowl","hop","cheer"]:
  _sports(m,pose,time,clampf(intensity,0.,1.))
 if m.mix<1.:
  m.mix=minf(1.,m.mix+dt/m.duration)
  var blend=smoothstep(0.,1.,m.mix)
  for j in m.joints.size():
   var bone=m.joints[j]
   bone.transform=m.previous[j].interpolate_with(bone.transform,blend)
  m.lap_mix=lerpf(m.was_seated,m.lap_mix,blend)
  if m.mix>=1.:m.previous.clear()
 if i<PUPILS:
  if seated:
   # Set the sanji beside the seat, suspended from the bench.
   m.bag.transform=m.body.transform.affine_inverse()*Transform3D(Basis.IDENTITY,Vector3(-.28,-.566,.064))
  else:
   m.bag.transform=Transform3D(Basis(X,.043*sin(t*7.+i)*minf(speed,1.)),Vector3.ZERO)
 # Attach to the displayed hand after blending the bones. This keeps
 # the grip intact even on the first frame of a run or a new stroke.
 if pose=="carry" and i<PUPILS:
  m.bat.position=_palm(m,1)
  m.bat.basis=Basis(U,.262)*Basis(X,2.24+.168*sin(m.phase*TAU))
 elif pose=="chalk" and i>=PUPILS:
  var hand=_palm(m,0)
  m.chalk.position=hand
  # The board face is 0.486 m ahead of the writing mark. Allow a
  # short gap while lifting the hand instead of stretching the chalk.
  m.chalk.scale.z=clampf((.486/root.scale.y+hand.z)/.072,.42,1.14)
 if i>=PUPILS:props.attach(self,m,pose)
 var reply=pose=="hand" and target!=Vector3.ZERO and intensity>2.42 and intensity<4.
 var speaking=pose in ["teach","address","dismiss","correct","roll"]
 if pose=="teach" and target!=Vector3.ZERO and intensity>.86:speaking=false
 if pose=="assembly":
  # Hold the gaze down without drawing a second expression over a blink.
  var eyes=smoothstep(.66,1.,intensity)-smoothstep(4.65,4.99,intensity)
  Nuance.Portrait.animate(m,eyes,Vector2(0.,-.74*eyes),.046,0.,0.)
  Nuance.Tailor.animate(m,time,0.)
  Nuance.Hair.animate(m,time,0.)
 else:
  Nuance.tick(village,m,dt,reply or pose in ["glance","notice","address","dismiss"],reply or speaking,pose=="idle")
 village.finish_clothes(m)

func _hand(m,k,point):
 village.reach_hand(m,k,m.root.to_global(point))

static func _palm(m,k):
 return m.root.to_local(m.hands[k].to_global(Vector3(0.,-.052,0.)))

func _desk(m,pose,time):
 var scale=m.root.scale.y
 # g.pose's seated clip expects its origin on the seat top. Preserve the
 # floor waypoint so getting up never displaces the route through the aisle.
 var rise=.36/scale
 var lean=-.212 if pose=="write" else (-.17 if pose=="eat" else -.073)
 m.body.rotation.x=lean
 m.body.position=U*(rise+.101)-m.body.basis*(U*.79)
 for j in 2:
  m.legs[j].rotation.x=1.565-lean
  m.feet[j].rotation.x=-.145
 m.head.rotation.x=-.224 if pose in ["write","eat"] else .106
 var desk=Vector3(.133,.719,-.344)/scale
 _hand(m,1,desk)
 desk.x=-desk.x
 if pose=="hand":
  desk=Vector3(-.29,rise+1.121,-.116+.052*sin(time*4.5))
 elif pose=="eat":
  var lift=smoothstep(-.35,.73,sin(time*3.))
  desk+=Vector3(.126,.103,-.074)
  desk=desk.lerp(m.root.to_local(m.head.get_node("Portrait").to_global(Vector3(-.039,.074,-.192))),lift)
 elif pose=="write":
  desk+=Vector3(.114+.065*sin(time*11.3),.04,-.074-.014*sin(time*4.2))
  if m.has("pencil"):
   m.pencil.rotation=Vector3(.51,0.,.351+.075*sin(time*6.2))
   m.pencil.position=desk
 _hand(m,0,desk)

# Present an open palm to the front of the class. Keep the writing
# hand above the desktop as it comes down to give the answer.
func _answer(m,target,beat):
 var attention=smoothstep(.82,1.3,beat)-smoothstep(3.86,4.26,beat)
 var raise=smoothstep(.82,1.32,beat)-smoothstep(2.37,3.18,beat)
 var reply=smoothstep(2.36,3.05,beat)-smoothstep(3.67,4.25,beat)
 var to=m.root.to_local(target)
 m.head.rotation.y=clampf(atan2(-to.x,-to.z),-.82,.82)*attention
 m.head.rotation.x=.135*attention-.12*reply*sin(beat*6.)
 var desk=Vector3(-.133,.719,-.344)/m.root.scale.y
 var wrist=Vector3(-.363,.36/m.root.scale.y+1.056+.014*sin(beat*7.),-.103)
 var hand=desk.lerp(Vector3(-.256,.36/m.root.scale.y+.544,-.39),reply)
 _hand(m,0,hand.lerp(wrist,raise)+F*.16*sin(PI*raise))
 var lower=m.root.global_basis.inverse()*m.fore[0].global_basis
 var front=Basis(F,-U,-X)
 var pose=lower.orthonormalized().transposed()*front
 m.hands[0].basis=Basis.IDENTITY.slerp(pose,raise)
 preload("res://hand_form.gd").flex(m.hands[0],.09+.79*raise+.36*reply,0.)

# Turn at the waist and neck while leaving both legs planted on the bench.
func _glance(m,target,weight):
 var local=m.root.to_local(target)-m.root.to_local(m.head.global_position)
 var yaw=clampf(atan2(-local.x,-local.z),-1.93,1.93)*weight
 var old=m.body.basis
 m.body.basis=Basis(U,yaw*.39)*old
 m.body.position+=old*(U*.79)-m.body.basis*(U*.79)
 var correction=m.body.basis.transposed()*old
 for leg in m.legs:leg.basis=correction*leg.basis
 m.head.rotation.y=yaw*.61
 m.head.rotation.x=lerpf(m.head.rotation.x,clampf(atan2(local.y,Vector2(local.x,local.z).length()),-.15,.43),weight)

func _gesture(m,door,leave,weight):
 var aim=m.root.to_local(door)
 var side=1 if aim.x>0. else 0
 var palm=Vector3((2*side-1)*.25,.796,-.12)
 var hand=Vector3(palm.x,1.22,-.417)
 if leave:
  var direction=(aim-Vector3(0.,1.25,0.)).normalized()
  direction.z=minf(-.07,direction.z)
  hand=Vector3(palm.x,1.31,0.)+direction*.461
 _hand(m,side,palm.lerp(hand,weight))

func _sports(m,pose,time,a):
 if pose=="hop":
  # The court supplies the airborne phase. Zero is the centre of a
  # square, one is the crest between the two chalk outlines.
  m.body.position.y+=.201*a
  m.legs[0].rotation.x+=.27*a
  m.knees[0].rotation.x-=.53*a
  m.legs[1].rotation.x=.36+.21*a
  m.knees[1].rotation.x=-1.17+.12*a
  for j in 2:
   var side=j*2-1
   _hand(m,j,Vector3(side*(.607+.046*a),1.191+.24*a+side*.058,-.125+.052*side))
 elif pose=="cheer":
  for j in 2:
   _hand(m,j,Vector3((2*j-1)*(.456+.081*sin(time*9.)),1.676+.049*cos(time*7.),-.16))
 elif pose=="bat" and m.has("bat"):
  # Start at contact, sweep across the body, then settle back to guard.
  var sweep=sin(PI*pow(a,2.))
  # A right-handed guard puts the blade to the batter’s right of
  # centre, in the delivery lane. Turn the hips for the follow-through.
  m.hips.rotation.y=.26*sweep
  m.throw_twist=true
  m.bat.position=Vector3(.077-.158*sweep,.983+.211*sweep,-.313-.069*sweep)
  m.bat.basis=Basis(U,-.427+.72*sweep)*Basis(X,PI+.479+1.36*sweep)
  for k in 2:
   _hand(m,k,m.bat.position+m.bat.basis.y*((2*k-1)*.063))
 elif pose=="bowl":
  # The release impulse decays from 1 to 0. Bring the arm through
  # over the shoulder, then ease both wrists back into the base gait.
  var weight=smoothstep(.0,.32,a)
  village.grasp(m,0,m.root.to_global(Vector3(-.245,1.284-.56*cos(a*PI),-.541*sin(a*PI))),weight)
  village.grasp(m,1,m.root.to_global(Vector3(.292,1.03+.181*cos(a*PI),-.376+.49*a)),weight)
 elif pose=="kick":
  var swing=smoothstep(0.,1.,a)
  m.legs[0].rotation.x+=1.163*swing
  m.knees[0].rotation.x-=.238*sin(PI*a)
  m.feet[0].rotation.x-=.912*swing
  for j in 2:
   var side=2*j-1
   var point=Vector3(side*(.245+.248*a),.736+.245*a,side*.214*a)
   village.grasp(m,j,m.root.to_global(point),smoothstep(.0,.45,a))
