extends RefCounted
# Contact model in vehicle coordinates. The route bus has a reversed scene
# parent and a displaced origin. Steering, yaw and forces follow the artwork.
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const Platforms=preload("res://route12.gd")
const Separation=preload("res://separation.gd")
const ENVELOPE=Separation.ENVELOPE
var spring=preload("res://sprung_mass.gd").new()
var grade = 0.
var stance = 0.
var grip = 1.
var blocked = ""
var impact={}
var g
var body
var art
var hubs = []
var fork
var fork_rest
var yaw = 0.
var axle_z = 0.
var wheelbase = 0.
var half_size = Vector2.ZERO
var lower_body = Vector2.ZERO
var offset = 0.
var radius = 0.
var ride = 0.
var stroke = 0.
var chassis_length = 0.
var first_step = true
var tilt = Vector3.ZERO
var velocity = Vector3.ZERO
var surfaces = {}
var bank = 0.
var unsprung = 0.
var origin_shift = Vector3.ZERO
var districts = {}
var clearance = Vector2.ZERO
static var shade_mesh:PlaneMesh
var shade:MeshInstance3D

func setup(world,key,parent,model):
 clear()
 g = world
 body = parent
 art = model
 var e = ENVELOPE[key]
 half_size = Vector2(e.x,(e.y+e.z)*.5)
 # The mirrors clear low foundations. In the lower 50 cm the wheels,
 # bumpers and running boards set the narrower measured width.
 lower_body=Vector2({"taxi":.84,"saloon":.74,"matador":1.01,"bus":1.29,"privatebus":1.29,"lorry":1.23,"classic":1.23,"goods":1.23}.get(key,e.x),half_size.y)
 offset = (e.z-e.y)*.5
 radius = half_size.length()
 chassis_length = maxf(e.y,e.z)
 first_step = true
 # Usable suspension travel at the rear and front overhangs.
 clearance = {"bus":Vector2(.26,.212),"privatebus":Vector2(.25,.175),"matador":Vector2(.175,.209)}.get(key,Vector2(.27,.305))
 ride = 0. if key in ["bus","privatebus"] else .49
 stroke = .165 if e.z>3. else (.078 if e.x<.7 else .105)
 origin_shift = art.basis.inverse()*art.position
 yaw = atan2(art.global_basis.z.x,art.global_basis.z.z)
 var rear = INF
 var lead = -INF
 for child in art.get_children():
  if not child.name.begins_with("Wheel"):continue
  var rest=child.transform
  var drop=child.get_meta(&"tyre_drop",0.)
  rest.origin.y+=drop
  var local = rest.origin + origin_shift
  rear = minf(rear,local.z)
  lead = maxf(lead,local.z)
  hubs.append({"node":child,"rest":rest,"pivot":local,"radius":local.y+ride-drop,"drop":drop,"angle":atan2(child.basis.y.z,child.basis.y.y)})
 wheelbase = lead-rear
 axle_z = rear
 fork = art.get_node_or_null("Fork")
 if fork:fork_rest = fork.transform
 _map()
 _ground(body.position,yaw)
 tilt = Vector3(unsprung,-stance,bank)
 velocity = Vector3.ZERO
 blocked = ""

func clear():
 if is_instance_valid(shade):shade.free()
 shade=null
 for w in hubs:
  if is_instance_valid(w.node):
   w.node.transform=w.rest
   w.node.position.y-=w.node.get_meta(&"tyre_drop",0.)
 if is_instance_valid(fork):fork.transform=fork_rest
 fork=null
 hubs.clear()
 surfaces.clear()
 districts = {}
 body=null
 art=null
 g=null

# Index collision walls by 8 m cell. The margin ensures just one cell
# query is sufficient even for the long rear overhang of the Comet.
func _add(x,z,w,d,label,wall=null):
 var m = Vector2(w,d)*.5
 var box = [Vector2(x,z),m,label,wall]
 var r = 4.75
 for a in range(floori((x-r-m.x)*.125),floori((x+r+m.x)*.125)+1):
  for b in range(floori((z-r-m.y)*.125),floori((z+r+m.y)*.125)+1):
   var id = Vector2i(a,b)
   if not surfaces.has(id):surfaces[id]=[]
   surfaces[id].append(box)

func _map():
 # Index the fixed district just once, separate from per-drive test props.
 if g.walls.has_meta("district_grid"):
  districts=g.walls.get_meta("district_grid")
  return
 for obj in g.walls.get_children():
  if not (obj.shape is BoxShape3D):continue
  var size=obj.shape.size
  var p=obj.position
  if size.y<.11:continue
  var deck=g.deck_at(p.x,p.z)
  if deck!=null and p.y+size.y*.5<=deck+.005:continue
  var label="Obstacle"
  if size.y>15.:label="District edge"
  elif deck!=null or (p.x>20.5 and p.x<36.99 and absf(p.z+11.)<4.3):label="Bridge rail"
  elif size.x<.62 and size.z<.62:label="Tree or post"
  elif size.x>4. or size.z>4.:label="Building"
  if obj.has_meta("police_station"):label="Police station"
  _add(p.x,p.z,size.x,size.z,label,obj)
 # Narrow props that have no character collision volume.
 var line=g.traffic_brain.service12 if "traffic_brain" in g and g.traffic_brain!=null else null
 if line!=null and not line.posts.is_empty():
  for id in line.posts.size():
   var stop=line.posts[id]
   var along=line.forward(id).abs()
   _add(stop.x,stop.z,2.36*along.x+.18,2.36*along.z+.18,"Bus stop")
 else:
  for id in Platforms.BENCHES.size():
   var stop=Platforms.pole(g,id)
   _add(stop.x,stop.z,.18,.18,"Bus stop")
 _add(20.,10.7,.15,.15,"Jetty sign")
 for z in [6.45,17.55]:_add(12.68,z,14.9,8.55,"Flooded field")

 districts=surfaces
 surfaces={}
 g.walls.set_meta("district_grid",districts)

static func flat(p:Vector3)->Vector2:
 return Vector2(p.x,p.z)

static func normal(p:Vector2)->Vector2:
 return Vector2(-p.y,p.x)

func _overlap(p:Vector2,u:Vector2,old:Vector2,last:Vector2,q:Vector2,v:Vector2,b:Vector2)->bool:
 var d=p-q
 if absf(d.x)>radius+b.x+b.y or absf(d.y)>radius+b.x+b.y:return false
 return Separation.blocks(p,u,half_size,q,v,b,old,last)

func _river(p:Vector2)->float:
 # Moving vehicles bog down by the intake well before reaching the deep
 # channel. Also reject a garage placement out in open water.
 if g.crossing_at(p.x,p.y):return 0.
 return maxf(0.,g.river_depth(p.x,p.y)-1.03)

func _collision(p:Vector2,u:Vector2,old:Vector2,last:Vector2,details=null)->String:
 var id = Vector2i(floori(p.x*.125),floori(p.y*.125))
 if not g.in_region(p.x,p.y):
  return "District edge"
 for b in districts.get(id,[]):
  if b[3] and b[3].disabled:continue
  if not _overlap(p,u,old,last,b[0],Vector2.RIGHT,b[1]):continue
  if b[3] and b[3].position.y+b[3].shape.size.y*.5-g.tyre_height(p.x,p.y)<.49:
   if not Separation.blocks(p,u,lower_body,b[0],Vector2.RIGHT,b[1],old,last):continue
  if details!=null:details.box=b
  return b[2]
 for b in surfaces.get(id,[]):
  if _overlap(p,u,old,last,b[0],Vector2.RIGHT,b[1]):
   if details!=null:details.box=b
   return b[2]
 var gap=_river(p)
 if gap>0. and (old==p or gap>=_river(old)):return "River bank"
 var hit=Separation.obstacle(g,body,p,u,half_size,old,last,.035,details)
 if hit!="":return hit
 for i in range(1,g.cast.size()):
  var node=g.cast[i].root
  if not node.visible:continue
  if body==g.bus and g.passengers and g.passengers.porter and node==g.passengers.porter.m.root and g.passengers.porter.state=="ride":continue
  if _overlap(p,u,old,last,flat(node.position),u,Vector2(.31,.31)):
   if details!=null:details.other=node
   return "Pedestrian"
 if _overlap(p,u,old,last,flat(g.yard_dog.position),flat(g.yard_dog.basis.x).normalized(),Vector2(.23,.53)):return "Dog"
 if "fauna" in g and g.fauna.blocks(p,u,half_size,old,last):return "Animal"
 for hen in g.fowl:
  if not hen.body.visible:continue
  if _overlap(p,u,old,last,flat(hen.body.position),u,Vector2(.22,.25)):return "Chicken"
 return ""

func obstruction(position:Vector3,course:float)->String:
 var u=Vector2(cos(course),-sin(course))
 var p=flat(position)+normal(u)*offset
 return _collision(p,u,p,u)


# Match both the dense village mesh and sparser countryside triangles.
func height(x:float,z:float)->float:
 return g.tyre_height(x,z)

# Fit a plane through wheel contacts. Average the two axles separately
# so twin tyres do not bias the pitch and a single auto fork works too.
func _ground(p:Vector3,course:float)->bool:
 var axes=Basis(UP,course)
 var front=0.
 var rear=0.
 var nfront=0
 var cross_height=0.
 var moment=0.
 var friction=0.
 var front_drop=0.
 var rear_drop=0.
 var cross_drop=0.
 for w in hubs:
  var q=p+axes*w.pivot
  var h=height(q.x,q.z)
  w.ground=h
  if w.pivot.z>axle_z+.1:
   front+=h
   front_drop+=w.drop
   nfront+=1
  else:
   rear+=h
   rear_drop+=w.drop
  cross_drop+=w.drop*w.pivot.x
  cross_height+=h*w.pivot.x
  moment+=w.pivot.x*w.pivot.x
  var margin=g.road_distance(q.x,q.z)
  var depth=g.river_depth(q.x,q.z) if h<-.225 else 0.
  var road=1.-.35*smoothstep(2.59,3.8,margin)-.13*smoothstep(.02,.43,depth)
  friction+=road*(1.-.69*smoothstep(0.,.15,w.drop/(w.radius+w.drop)))
 front/=nfront
 rear/=hubs.size()-nfront
 var slope=(front-rear)/wheelbase
 var camber=cross_height/moment
 grade=atan(slope)
 # Keep the true road gradient for propulsion and clearance checks. Only
 # the suspension plane is tilted by the shortened rolling radius.
 front_drop/=nfront
 rear_drop/=hubs.size()-nfront
 var support=slope+(rear_drop-front_drop)/wheelbase
 stance=atan(support)
 bank=atan(camber-cross_drop/moment)
 grip=friction/hubs.size()
 unsprung=rear-rear_drop-support*axle_z+ride*sqrt(1.+slope*slope+camber*camber)
 if absf(slope)>.53 or absf(camber)>.43:return false
 for w in hubs:
  var residual=w.ground-rear-(w.pivot.z-axle_z)*slope-w.pivot.x*camber
  if absf(residual)>stroke*.95:return false
 # Stop before grounding the centre or a bumper on a steep transition.
 for z in [offset-half_size.y,0.,offset+half_size.y]:
  var v=p+axes.z*z
  if height(v.x,v.z)-rear-(z-axle_z)*slope>maxf(.21,wheelbase*.091):return false
 return true

# Even on the web preset without a sun shadow map, the underbody blocks
# ambient light. Use one soft footprint on the plane through the tyre
# patches. Only a driven vehicle creates it, never a clearance probe.
func _contact_shade():
 if not is_instance_valid(shade):
  if not shade_mesh:
   var image=Image.create(48,80,false,Image.FORMAT_RGBA8)
   for y in 80:
    for x in 48:
     var dx=(x-23.5)/23.5
     var dz=(y-39.5)/39.5
     var r=pow(pow(absf(dx),4.)+pow(absf(dz),4.),.25)
     image.set_pixel(x,y,Color(.022,.018,.014,.69*(1.-smoothstep(.46,1.,r))))
   image.generate_mipmaps()
   var tone=StandardMaterial3D.new()
   tone.albedo_texture=ImageTexture.create_from_image(image)
   tone.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   tone.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   shade_mesh=PlaneMesh.new()
   shade_mesh.material=tone
  shade=MeshInstance3D.new()
  shade.mesh=shade_mesh
  shade.name="UnderbodyShade"
  shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  shade.visibility_range_end=34.
  art.add_child(shade)
 var road=Basis(UP,yaw)*Basis(X,-grade)*Basis(Z,bank)
 var at=body.position+road.z*offset
 at.y=height(at.x,at.z)+.019
 var scale0=Vector3(lower_body.x*1.28,1.,half_size.y*1.09)
 shade.transform=art.transform.affine_inverse()*body.transform.affine_inverse()*Transform3D(road.scaled_local(scale0),at)
 shade.visible=not spring.flying and absf(grade)<.26 and absf(bank)<.21

func _suspension(dt:float,dyn):
 # Damped heave and road attitude follow the contact plane. Dynamic
 # pitch and roll come from the spring response to load transfer.
 var target=Vector3(unsprung,-stance,bank)
 var y=spring.step(dt,unsprung,stroke,dyn.CHASSIS[dyn.key][8])
 var steps=maxi(1,ceili(dt*120.))
 var h=dt/steps
 for i in steps:
  velocity+=((target-tilt)*292.-velocity*21.)*h
  tilt+=velocity*h
 tilt.x=y
 velocity.x=0.
 var angle_limit=stroke*.42/wheelbase
 dyn.airborne=spring.flying
 tilt.y=clampf(tilt.y,target.y-angle_limit,target.y+angle_limit)
 tilt.z=clampf(tilt.z,target.z-.036,target.z+.036)
 # Give each axle finite jounce and rebound. A long front overhang
 # must clear the foot of a ramp even before the front tyre reaches it.
 var attitude=Vector2(tilt.y+dyn.pitch,tilt.z+dyn.roll)
 var frame=Basis.IDENTITY
 for pass_id in 4:
  frame=Basis(UP,yaw)*Basis(X,attitude.x)*Basis(Z,attitude.y)
  var lower=-INF
  var upper=INF
  var centre=Vector3(body.position.x,0.,body.position.z)
  for w in hubs:
   var hub=centre+frame*w.pivot
   var base=height(hub.x,hub.z)+w.radius/maxf(.8,cos(grade))-hub.y
   lower=maxf(lower,base-stroke*frame.y.y*.91)
   upper=minf(upper,base+stroke*frame.y.y*.91)
  if lower>upper and pass_id<3:
   attitude=attitude.lerp(Vector2(-stance,bank),.56)
   continue
  var rest=clampf(tilt.x,lower,upper) if lower<=upper else (upper+lower)*.5
  for i in 2:
   var z=offset+(2*i-1)*half_size.y
   var q=centre+frame*Vector3(0.,-ride,z)
   lower=maxf(lower,height(q.x,q.z)-q.y-clearance[i])
  body.position.y=maxf(tilt.x if spring.flying else rest,minf(upper,lower))
  break
 body.basis=frame*art.basis.inverse()
 _contact_shade()
 var curvature=tan(dyn.steer)/wheelbase
 for w in hubs:
  var local=w.pivot
  var swivel=atan2(tan(dyn.steer),1.-local.x*curvature) if local.z>axle_z+.1 else 0.
  var q=body.position+frame*local
  var lift=(height(q.x,q.z)+w.radius/maxf(.8,cos(grade))-q.y)/frame.y.y
  # Compression shifts the patch horizontally on a slope. Resample it
  # to avoid a visible gap between a climbing tyre and the road.
  if absf(lift)>.002:
   var patch=q+frame.y*lift
   lift+=(height(patch.x,patch.z)+w.radius/maxf(.8,cos(grade))-patch.y)/frame.y.y
  w.node.position=w.rest.origin+UP*clampf(lift,-stroke,stroke)
  w.node.basis=Basis(UP,swivel)*Basis(X,w.angle)
  if fork and local.z>axle_z+.1:
   fork.position=fork_rest.origin+UP*clampf(lift,-stroke,stroke)
   fork.basis=Basis(UP,swivel)

func _roll(dt:float,dyn):
 for w in hubs:
  # Local velocity at each hub = chassis velocity plus omega cross r.
  var local=w.rest.origin
  var along=dyn.speed-dyn.yaw_rate*local.x
  var across=dyn.lateral+dyn.yaw_rate*local.z
  var swivel=atan2(tan(dyn.steer),1.-local.x*tan(dyn.steer)/wheelbase) if local.z>0. else 0.
  w.angle=fposmod(w.angle+dt*(along*cos(swivel)+across*sin(swivel))/w.radius,TAU)

func advance(dt:float,dyn):
 impact.clear()
 blocked=""
 # Refit the wheels even when the stopped vehicle loses air or is repaired.
 var changed=false
 for w in hubs:
  var drop=w.node.get_meta(&"tyre_drop",0.)
  if drop!=w.drop:
   w.drop=drop
   w.radius=w.pivot.y+ride-drop
   changed=true
 if changed and not first_step:_ground(body.position,yaw)
 if first_step:
  yaw=atan2(art.global_basis.z.x,art.global_basis.z.z)
  _ground(body.position,yaw)
  tilt=Vector3(unsprung,-stance,bank)
  spring.reset(unsprung)
  first_step=false
 var span=minf(dt,.25)
 # Bound the distance of the outermost corner at each swept pose,
 # including rear swing. A frame hitch cannot jump a pole or kerb.
 var travel=(absf(dyn.speed)+absf(dyn.lateral)+(radius+absf(offset)+absf(origin_shift.z))*absf(dyn.yaw_rate))*span
 var steps=maxi(1,ceili(travel/.107))
 var h=span/steps
 var p=body.position
 var u=Vector2(cos(yaw),-sin(yaw))
 var centre=flat(p)+normal(u)*offset
 if travel>.0000001:
  for i in steps:
   var turn=h*dyn.yaw_rate
   var course=wrapf(yaw+turn,-PI,PI)
   var mid=Basis(UP,yaw+turn*.5)
   var side=dyn.lateral-origin_shift.z*dyn.yaw_rate
   var q=p+mid.z*(dyn.speed*cos(grade)*h)+mid.x*(side*cos(bank)*h)
   var axis=Vector2(cos(course),-sin(course))
   var destination=flat(q)+normal(axis)*offset
   blocked=_collision(destination,axis,centre,u,impact)
   if blocked=="" and not _ground(q,course):
    _ground(p,yaw)
    blocked="Steep ground"
   if blocked!="":
    # A coarse step can stop over 10 cm short. Refine just the last
    # interval for posts, vehicles and walkers before applying the impulse.
    if impact.has("other") or (blocked=="Tree or post" and impact.has("box")):
     var lo=0.
     var hi=1.
     for refine in 6:
      var fraction=(lo+hi)*.5
      var angle=yaw+turn*fraction
      var xdir=Vector2(cos(angle),-sin(angle))
      var sample_pos=flat(p.lerp(q,fraction))+normal(xdir)*offset
      if _collision(sample_pos,xdir,centre,u)=="":lo=fraction
      else:hi=fraction
     var edge=p.lerp(q,lo)
     if _ground(edge,yaw+turn*lo):
      _roll(h*lo,dyn)
      p=edge
      yaw+=turn*lo
     else:_ground(p,yaw)
    impact.velocity=mid.z*dyn.speed+mid.x*side
    impact.spin=dyn.yaw_rate
    # Only the incident resolver knows whether this was a hard, closing
    # contact. Give it the suspension for this one swept step.
    impact.chassis=dyn
    # A person is not a fixed wall. The incident handler transfers momentum
    # once, then engages the normal wet/dry brake model. A blocked slide or
    # unrecognised actor still stops the sweep rather than passing through.
    if blocked!="Pedestrian" or not g.get("incidents"):dyn.impact()
    break
   _roll(h,dyn)
   p=q
   yaw=course
   u=axis
   centre=destination
 body.position=p
 _suspension(span,dyn)
 return blocked==""

