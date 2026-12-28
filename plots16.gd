extends RefCounted
const Finish=preload("res://building_finish.gd")
# Everything is built in metres. Local +Z faces the road. The compound and
# the camera/vehicle collision bodies share the same open gate dimensions.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const OLA=Color("ba884c")
const ROPE=Color("dbaf67")
const TEAK=Color("533321")
const LIME=Color("ebd8a7")
const CLAY=Color("95462b")
const INK=Color("30241e")
# The old village has a second row of homes. Their gates open onto shared
# lanes past the shops, the river landing and the paddy, not through them.
# The same bends reserve the ground before palms and flowering shrubs grow.
const LANES={
 # Straight lanes still need a reserved strip all the way to the road.
 # These are the same ends used by the painted trail and the families.
 Vector2(-11,23):[Vector2(-3.32,23)],
 Vector2(-26,32):[Vector2(-3.19,32)],
 Vector2(-23,16):[Vector2(-3.06,16)],
 Vector2(-59,-26.5):[Vector2(-59,-14.46)],
 Vector2(59,-39):[Vector2(59,-14.39)],
 Vector2(-11,-21.6):[Vector2(-11,-14.08)],
 Vector2(-21,-20.9):[Vector2(-21,-14.03)],
 Vector2(-38.5,-24.7):[Vector2(-38.5,-14.53)],
 Vector2(65,-29.5):[Vector2(65,-14.13)],
 Vector2(-28,1):[Vector2(-21.8,.65),Vector2(-19,-5),Vector2(-19,-8)],
 Vector2(12,-42):[Vector2(12,-34),Vector2(9,-32),Vector2(3,-32)],
 Vector2(44,-43):[Vector2(44,-35),Vector2(50,-35),Vector2(52,-32),Vector2(55,-31.4),Vector2(55,-14)],
 Vector2(13,39):[Vector2(13,31),Vector2(10,30),Vector2(3,30)],
 Vector2(50,1):[Vector2(43.35,1),Vector2(43.35,-8)],
 Vector2(49,14):[Vector2(43.35,14),Vector2(43.35,1),Vector2(43.35,-8)],
 Vector2(43,33):[Vector2(43,25),Vector2(43.35,23),Vector2(43.35,-8)],
 Vector2(61,23.5):[Vector2(55,23.5),Vector2(43.35,23),Vector2(43.35,-8)]
}
static func on_lane(x,z,margin):
 var point=Vector2(x,z)
 for origin in LANES:
  var start=origin
  for end in LANES[origin]:
   var near=Geometry2D.get_closest_point_to_segment(point,start,end)
   if point.distance_squared_to(near)<margin*margin:return true
   start=end
 return false
var rng=RandomNumberGenerator.new()
var c=Craft.new()
var world
var root
var roofs=[]
var local_solids=[]
var site_index=0
var compact_fences=OS.get_cmdline_user_args().has("--iphone-start")

# Keep layout and collision permanent. A record is just the original parameters,
# local RNG state and a mesh handle while in range. No serialized data changes.
var pending_lots=[]
var drawing_lot=false
var last_eye=Vector2(INF,INF)
var last_range=-1.
var preload_origin=Vector2(INF,INF)

func setup(g):
 world=g
 if compact_fences:world.phone_plots=self
 root=Node3D.new()
 root.name="Courtyards and palm thatch"
 world.add_child(root)
 rng.seed=861622
 for i in 3:hut_model(i)
 for obj in world.walls.get_children():
  if obj.shape is BoxShape3D and absf(obj.position.x)<92. and absf(obj.position.z)<70.:local_solids.append(obj)

# Overlapping courses of dried coconut fronds. Each row overhangs its
# neighbour with a jagged fringe. The ridge overlaps both roof faces.
func thatch(a,b,end1,end2,hue):
 var normal=(b-a).cross(end1-a).normalized()
 if normal.y<0.:normal=-normal
 c.face(a,b,end2,end1,hue*.58)
 var rows=8
 for j in rows:
  var t=float(j)/rows
  var top=t+1./rows
  var lift=normal*(.042+j*.009)
  var left=a.lerp(end1,t)
  var right=b.lerp(end2,t)
  var count=maxi(3,ceili(left.distance_to(right)/.125))
  for k in count:
   var f=float(k)/count
   var h=float(k+1)/count
   var base_t=t-rng.randf_range(.032,.089)
   var lower1=a.lerp(end1,base_t).lerp(b.lerp(end2,base_t),f)+lift
   var lower2=a.lerp(end1,base_t).lerp(b.lerp(end2,base_t),h)+lift
   var upper1=a.lerp(end1,top).lerp(b.lerp(end2,top),f)+lift*.32
   var upper2=a.lerp(end1,top).lerp(b.lerp(end2,top),h)+lift*.32
   var dye=hue*rng.randf_range(.72,1.12)
   c.face(lower1,lower2,upper2,upper1,dye)
   # A raised fibre catches light where neighbouring leaves meet.
   c.face(lower1,lower1.lerp(lower2,.14)+normal*.014,upper1.lerp(upper2,.1),upper1,dye*1.18)
   if j==0:
    var edge=lower1-U*rng.randf_range(.088,.18)
    c.face(edge,lower2-U*rng.randf_range(.09,.16),lower2,lower1,dye*.66)
    c.face(edge,edge.lerp(lower2,.13),lower1,lower1,dye*.86)

func hut_model(i):
 var timber=[TEAK,Color("265c56"),Color("77342a")][i]
 var earth=[Color("bf864b"),LIME,Color("b67952")][i]
 var straw=[OLA,Color("a5774c"),Color("b7905e")][i]
 c.box(U*(-.39),Vector3(6.3,1.38,4.96),CLAY*.89)
 c.box(U*.31,Vector3(6.37,.096,5.04),earth*.83)
 c.box(U*.39,Vector3(6.4,.097,5.09),CLAY)
 c.box(Vector3(0,1.429,-.485),Vector3(5.99,2.01,3.76),earth)
 c.box(Vector3(0,.618,-.485),Vector3(6.,.406,3.78),CLAY*.73)
 # Wattle side panels between slender areca poles.
 for side in [-1.,1.]:
  for j in 15:
   var y=.85+j*.105
   var left=Vector3(side*3.012,y,-2.32)
   var right=Vector3(side*3.012,y,1.37)
   c.face(left,right,right+U*.099,left+U*.099,straw*rng.randf_range(.68,1.1))
  for d in range(7):
   var base=Vector3(side*3.037,.42,1.35-.608*d)
   c.rod(base,base+U*1.96,.039,TEAK,-1,5)
  # Timber framed shutters, bamboo bars and ledges.
  var window=Vector3(side*1.83,1.53,1.417)
  c.box(window,Vector3(1.045,.99,.089),timber)
  c.box(window+Z*.062,Vector3(.926,.864,.052),INK*.61)
  for k in range(-2,3):
   var end=window+Z*.101+X*(k*.17)
   c.rod(end-U*.45,end+U*.45,.024,TEAK*1.44,-1,6)
  c.box(window+Z*.11-U*.49,Vector3(1.21,.09,.23),timber)
  for top in [0.,1.]:
   var p=Vector3(side*(1.02+1.81*top),.4,2.286)
   c.rod(p,p+U*2.023,.064,TEAK,.049,7)
   c.rod(p+U*1.64,p+U*1.98-X*side*.36,.03,TEAK,-1,5)
   for offset in range(4):
    c.rod(p+U*(1.756+.022*offset),p+U*(1.773+.022*offset),.069,ROPE,-1,8)
 c.box(Vector3(0,1.335,1.454),Vector3(1.291,1.803,.15),INK)
 for plank in range(7):
  c.box(Vector3((plank-3)*.162,1.302,1.533),Vector3(.155,1.711,.083),timber*rng.randf_range(.92,1.18))
 for h in [.583,1.27,2.02]:
  c.box(Vector3(0,h,1.587),Vector3(1.13,.066,.062),TEAK)
 c.ring(Vector3(.37,1.298,1.653),X,U,.064,.011,ROPE,13)
 # Two steps down, a clay pot and a low coir stool.
 c.box(Vector3(0,-.37,2.709),Vector3(1.69,1.30,.362),earth*.81)
 c.box(Vector3(0,-.516,3.054),Vector3(1.79,1.311,.334),CLAY)
 var jar=Vector3(-2.27,.642,1.961)
 c.egg(jar,Vector3(.18,.22,.18),CLAY,14,7)
 c.rod(jar+U*.15,jar+U*.238,.086,CLAY,.091,14)
 c.ring(jar+U*.244,X,Z,.097,.018,earth,14)
 c.box(Vector3(1.81,.783,1.901),Vector3(.63,.067,.44),OLA)
 for k in [-1.,1.]:
  for side in [-1.,1.]:
   var p=Vector3(1.81+k*.243,.428,1.901+side*.143)
   c.rod(p,p+U*.33,.035,TEAK,-1,6)
 # Underside, rafter ends, hipped thatch and ridge bindings.
 c.box(U*2.376,Vector3(6.91,.104,5.38),TEAK*.76)
 for j in range(-9,10):c.box(Vector3(j*.346,2.268,0),Vector3(.072,.089,5.727),TEAK)
 var a=Vector3(-3.45,2.4,2.858)
 var b=Vector3(3.45,2.4,2.858)
 var left=Vector3(-1.186,4.19,0)
 var right=Vector3(1.186,4.19,0)
 thatch(a,b,left,right,straw)
 thatch(-b+U*4.8,-a+U*4.8,left,right,straw*.95)
 for side in [-1.,1.]:
  var corner=Vector3(3.45*side,2.4,2.858)
  var opposite=corner-Z*5.716
  var end=Vector3(1.186*side,4.19,0)
  thatch(corner,opposite,end,end,straw*.92)
  for p in [corner,opposite]:
   c.rod(p,end,.09,straw*.88,.113,8)
   for j in range(1,9):
    var q=p.lerp(end,j*.108)
    c.rod(q,q+(end-p)*.008,.116,TEAK*1.3,-1,7)
 c.rod(left-X*.184,right+X*.184,.155,straw,-1,10)
 for j in range(-4,5):
  var at=U*4.19+X*(j*.301)
  c.rod(at-X*.023,at+X*.023,.168,INK,-1,10)
 var template=c.flush(root)
 template.mesh.surface_set_material(0,world.plaster)
 roofs.append(template.mesh)
 template.free()

func blocker(pos:Vector3,size:Vector3,kind:String):
 if drawing_lot:return
 world.solid(pos.x,pos.z,size.x,size.z,size.y,pos.y)
 var obj=world.walls.get_child(-1)
 obj.set_meta("property",kind)
 world.plot_blockers.append(obj)

func hut(at,angle,variant):
 var house=MeshInstance3D.new()
 house.mesh=roofs[variant]
 house.position=at
 house.rotation.y=angle
 house.visibility_range_end=187.
 house.visibility_range_end_margin=14.
 house.name="Olapura"
 house.set_meta("scenery_kind","hut")
 root.add_child(house)
 var face=Basis(U,angle)
 var dims=face.x.abs()*6.38+face.z.abs()*5.06+U*4.73
 # Sized to the plinth. Sealed doors match the outlying houses.
 blocker(at-U*1.173,dims,"Olapura")
 blocker(at+face.z*2.833-U*1.113,face.x.abs()*1.76+face.z.abs()*.69+U*1.395,"Hut steps")
 world.hut_sites.append({"center":at,"forward":face.z,"half":face.x.abs()*3.71+face.z.abs()*3.22})

func ground(v):
 return Vector3(v.x,world.survey.at(v.x,v.z),v.z)

# The curb follows the sampled ground so a hillside cannot leave the bottom
# of a fence in mid-air. The collision strip subdivides at changes of grade.
func rail(a,b,rad,height,colour):
 var n=U.cross((b-a).normalized()).normalized()*rad
 var h=U*height
 c.face(a-n,b-n,b-n+h,a-n+h,colour)
 c.face(a+n,a+n+h,b+n+h,b+n,colour)
 c.face(a+h-n,b+h-n,b+h+n,a+h+n,colour*1.09)
 c.face(a-n,a-n+h,a+n+h,a+n,colour)
 c.face(b-n,b+n,b+n+h,b-n+h,colour)

func wall(a,b,style):
 var x=b-a
 var count=ceili(x.length()/1.67)
 var along=x.normalized()
 var normal=U.cross(along).normalized()
 var previous=ground(a)
 var start=previous
 var low=start.y
 var high=low
 var shade=[CLAY,Color("895437"),Color("95582c"),Color("d5c3a0")][style]
 var width=.22 if style in [0,3] else .11
 var height=[.91,1.,.93,.73][style]
 for j in count:
  var next=ground(a+x*((j+1.)/count))
  var length=along.dot(next-previous)
  if compact_fences and not drawing_lot:
   # Advance the local RNG just as drawing would. Later lots must get
   # identical materials regardless of the order in which they appear.
   for sample in [1,24,32,1][style]:rng.randf()
  else:
   if style in [0,3]:
    var start_face=c.vertices.size()
    rail(previous-U*.24,next-U*.24,.109,height+.24,shade*rng.randf_range(.91,1.04))
    # Interpolate the splash line over the actual slope of the compound.
    Finish.mark(c,start_face,Finish.LATERITE if style==0 else Finish.LIME,previous.y)
    for i in range(start_face,c.vertices.size()):
     var u=along.dot(c.vertices[i]-previous)/length
     c.axis[i].y=lerpf(previous.y,next.y,u)
     # Three hand-cut blocks per span. Keep continuous joints without
     # floating strips on top of the wall or z fighting at a distance.
     if style==0:c.bend[i]=Vector2(3.*(j+u),0.)
    rail(previous+U*height,next+U*height,.133,.065,TEAK if style==0 else CLAY)
    rail(previous+U*.02,next+U*.02,.118,.145,CLAY*.77)
   elif style==1:
    # Bamboo uprights with split rails lashed at the top and bottom.
    for i in 8:
     var p=previous.lerp(next,i*.125)
     var q=p+U*rng.randf_range(.88,1.11)+along*rng.randf_range(-.04,.04)
     var stick=OLA*rng.randf_range(.55,.95)
     # Keep all eight random samples per span for deterministic layout.
     if compact_fences and i%2:continue
     c.face(p-U*.14-along*.039,p-U*.14+along*.039,q+along*.032,q-along*.032,stick)
     c.face(p-normal*.027,p+normal*.027,q+normal*.024,q-normal*.024,stick*.89)
    for y in [.235,.758]:rail(previous+U*y,next+U*y,.032,.059,TEAK*1.32)
   else:
    # Dried palm mats threaded over two horizontal braces.
    rail(previous-U*.127,next-U*.127,.033,.993,shade*.71)
    for k in range(8):
     var o=(next-previous)/8.
     var p=previous+k*o
     for l in range(4):
      var t=p+U*(l*.212)
      var u=t+o*.976
      var z=U*.202
      var offset=normal*(.035 if (k+l)%2 else -.035)
      var dye=OLA*rng.randf_range(.73,.99)
      # Carry the weave on the solid panel. Wider woven strips keep
      # both sides covered without 64 separate patches on each span.
      if compact_fences:
       if l!=0:continue
       z=U*.833
      c.face(t+offset,u+offset,u+z+offset,t+z+offset,dye)
      c.face(t-offset,u-offset,u+z-offset,t+z-offset,dye*.79)
    rail(previous+U*.855,next+U*.855,.042,.064,TEAK)
   if j>0:
    if style in [0,3]:
     var pier=c.vertices.size()
     c.box(previous+U*.432,Vector3(.25,1.07,.25),shade*.9)
     Finish.mark(c,pier,Finish.PLINTH,previous.y)
    else:
     c.box(previous+U*.447,Vector3(.106,1.271,.112),TEAK)
     for y in [.263,.807]:
      c.box(previous+U*y,Vector3(.13,.037,.13),ROPE)
  low=minf(low,next.y)
  high=maxf(high,next.y)
  if high-low>.32 or j+1==count:
   var along_size=(next-start).abs()
   var cross_size=normal.abs()*(.25 if width>.18 else .155)
   var pos=(next+start)*.5
   pos.y=low-.194
   blocker(pos,Vector3(along_size.x+.014,high-low+height+.27,along_size.z+.014)+cross_size,"Compound")
   start=next
   low=next.y
   high=next.y
  previous=next

func compound(a,angle,style,w,d,back,central=false):
 # Plan in cardinal axes, with an open entrance centred on the veranda.
 var frame=Basis(U,angle)
 var right=frame.x.round()
 var front=frame.z.round()
 var far=a-front*back
 var gate=a+front*d
 var opening=1.6 if central else 1.52
 var low=style in [1,2]
 var layout_only=compact_fences and not drawing_lot
 if layout_only:
  pending_lots.append({"center":Vector2(a.x,a.z),"radius":Vector2(w,maxf(d,back)).length()+1.,
   "args":[a,angle,style,w,d,back,central],"state":rng.state,"mesh":null})
 wall(far-right*w,far+right*w,style)
 for signum in [-1.,1.]:
  var across=right*signum
  wall(far+across*w,gate+across*w,style)
  wall(gate+across*w,gate+across*opening,style)
  var p=ground(gate+across*opening)
  if not layout_only:
   if not low:
    var pier=c.vertices.size()
    c.box(p+U*.535,Vector3(.345,1.509,.345),LIME)
    c.box(p+U*.167,Vector3(.388,.405,.388),CLAY)
    c.box(p+U*1.222,Vector3(.384,.064,.384),TEAK)
    c.box(p+U*1.296,Vector3(.427,.093,.427),CLAY)
    c.box(p+U*1.361,Vector3(.337,.066,.337),CLAY*1.16)
    Finish.mark(c,pier,Finish.PLINTH,p.y)
    c.box(p+U*.998+front*.179,Vector3(.154,.091,.154)*right.abs()+U*.091+front.abs()*.024,TEAK)
   else:
    c.rod(p-U*.226,p+U*1.347,.097,TEAK,.078,7)
    for i in range(3):
     c.box(p+U*(1.03+i*.034),Vector3(.181,.022,.181),ROPE)
  blocker(p-U*.19,Vector3(.35,1.51,.35) if not low else Vector3(.2,1.53,.2),"Gatepost")
  if layout_only:continue
  for end in [far,gate]:
   var corner=ground(end+across*w)
   var wide=.172 if low else .302
   var corner_start=c.vertices.size()
   c.box(corner+U*.446,Vector3(wide,1.26,wide),TEAK if low else CLAY)
   c.box(corner+U*1.083,Vector3(wide+.056,.054,wide+.056),OLA if low else LIME)
   if not low:Finish.mark(c,corner_start,Finish.PLINTH,corner.y)
 if not layout_only:
  var model=c.flush(root)
  model.name="Compound"
  # Slender rails already have individual timber and lime vertex colours.
  # Avoid projecting a wall texture across their tiny faces on WebGL.
  if not low:model.material_override=world.architecture
  elif world.plaster is StandardMaterial3D:
   c.material.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
  else:model.material_override=world.plaster
  model.visibility_range_end=121. if not central else 152.
  model.visibility_range_end_margin=12.
  if drawing_lot:return model
 world.courts.append({"front":front,"right":right,"gate":ground(gate),"d":d,"half":opening,"style":style,"central":central,"center":a})
 return ground(gate+front*.61)

func add_frontage(a,angle,kind,entry):
 world.frontages.append({"center":a,"entry":entry,"forward":Basis(U,angle).z.round(),"kind":kind})

func local_buildings():
 # Public rooms open onto the street. Both homes on the narrow west lane
 # use compact yards, leaving room for passers-by in front of the gates.
 var shells={1:[0,5.61,5.12,4.86],4:[3,5.48,5.24,4.91],8:[0,5.58,4.78,5.26],9:[1,6.03,5.3,4.88],10:[2,6.12,5.68,5.05],11:[0,5.64,5.36,4.89],12:[3,5.96,5.58,4.89],13:[1,5.35,5.15,4.83],14:[3,5.04,5.08,4.89],15:[0,5.36,5.15,4.69],16:[1,5.06,5.91,4.59],17:[0,6.07,5.8,5.04],5:[0,4.78,4.96,4.48],6:[3,4.78,4.96,4.48]}
 for i in shells:
  var v=shells[i]
  var a=world.house_sites[i]
  var angle=world.VILLAGE_PLAN[i][2]*PI*.5
  var entry=compound(a,angle,v[0],v[1],v[2],v[3],true)
  add_frontage(a,angle,"house",entry)
 # Coconut thatch by the school and along the western and eastern lanes.
 for row in [[-38.5,-24.7,0],[65.,-29.5,0],[-40.,31.9,1],[61.,23.5,-1],[-12.4,39.3,1]]:
  var a=Vector3(row[0],0,row[1])
  var angle=row[2]*PI*.5
  var frame=Basis(U,angle)
  var ok=world.bank_clearance(a.x,a.z,4.98,4.98)>2.
  for obj in local_solids:
   var size=obj.shape.size
   if absf(a.x-obj.position.x)<4.85+.5*size.x and absf(a.z-obj.position.z)<4.85+.5*size.z:
    ok=false
    break
  if not ok:continue
  var level=ground(a).y
  var floor0=level
  var peak=level
  for x in range(-4,5):
   for z in range(-3,4):
    var p=ground(a+frame*Vector3(x*.8,0,z*.85))
    peak=maxf(peak,p.y)
    floor0=minf(floor0,p.y)
  if peak-floor0>1.25:continue
  a.y=maxf(level,peak-.208)
  hut(a,angle,world.hut_sites.size()%3)
  var entry=compound(a,angle,1+world.hut_sites.size()%2,4.46,4.36,4.21,true)
  add_frontage(a,angle,"hut",entry)

func draw_lot(lot):
 var state=rng.state
 rng.state=lot.state
 drawing_lot=true
 lot.mesh=compound.callv(lot.args)
 drawing_lot=false
 rng.state=state

# The spawn buffer already covers turns in every direction. Don't start
# filling a second ring of yards as soon as the player sees the tea shop.
# Queue at most one extra visual for each metre of actual camera travel.
func stream(eye:Vector3,reach:float,initial=false):
 var here=Vector2(eye.x,eye.z)
 if not initial and last_range==reach and last_eye.distance_squared_to(here)<1.:return
 var travelling=not initial and preload_origin.distance_squared_to(here)>=1.
 if travelling or initial:preload_origin=here
 last_eye=here
 last_range=reach
 var next=null
 var best=INF
 for lot in pending_lots:
  var gap=here.distance_to(lot.center)-lot.radius-reach
  if lot.mesh!=null:
   if gap>28.:
    lot.mesh.queue_free()
    lot.mesh=null
  elif gap<=(5. if initial else 1.5):
   draw_lot(lot)
  elif travelling and gap<14.:
   if gap<best:
    best=gap
    next=lot
 if not initial and next!=null:draw_lot(next)
