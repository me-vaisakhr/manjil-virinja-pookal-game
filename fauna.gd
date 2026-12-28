extends RefCounted
# All skeleton coordinates are in units of withers height. Behaviours based on
# Cats Protection, Why do cats slow blink / Why do cats arch their back?
# Penn State Extension, From Feed to Milk; Designing and Building Dairy Cattle Freestalls.
# Dinesan et al., Mammals of Kerala, Indian palm squirrel account.
const Hull=preload("res://separation.gd")
const Contact=preload("res://presence.gd")
const Artist=preload("res://fauna_art.gd")
const UP=Vector3.UP
const Z=Vector3.BACK
var routines=preload("res://animal_routine.gd").new()
var herd=[]
var artist=Artist.new()
var rng=RandomNumberGenerator.new()
var focus={}
var handling={}
var feeding=false
var elapsed=0.
var approaching=false

func setup(g):
 rng.seed=19840617
 # Names, origin, height, coat and initial heading.
 for a in [
  ["Cat","Manju",-4.83,25.7,.328,"d88745",-.15],
  ["Cow","Lakshmi",-10.,13.45,.98,"a85129",-1.37],
  ["Ox","Kannan",9.15,27.95,1.144,"bcb9b2",1.58],
  ["Squirrel","Palm squirrel",13.,-5.,.174,"85685a",1.2]]:
  var p=Vector3(a[2],g.surface_height(a[2],a[3]),a[3])
  var r=artist.make(g,a[0],p,a[4],Color(a[5]))
  r.merge({"title":a[1],"home":p,"target":p,"clock":rng.randf_range(1.,18.),"timer":rng.randf_range(.8,4.),
   "stride":0.,"walk":0.,"speed":0.,"look":0.,"graze":0.,"nap":0.,"calm":0.,"chew":0.,"joy":0.,"alarm":0.,"update":0.,
   "turn":0.,"tail_up":0.,"visitor":1.,"feed_until":0.,"half":Vector2(.288,1.04)*a[4] if r.bovine else Vector2(.219,.79)*a[4]})
  r.root.rotation.y=a[6]
  r.meal=meal(g,r)
  r.meal.visible=false
  herd.append(r)
  pose(g,r,0.)

var born=-1
var last_day=-1

func family(g):
 # Use the same movement, contact, hand and feeding code as the adults.
 for pup in [false,true]:
  var p=Vector3(-4.54,0,6.22) if pup else Vector3(-4.53,0,23.77)
  p.y=g.surface_height(p.x,p.z)
  var r={}
  if pup:
   var dog=preload("res://dog_rig.gd").new()
   dog.make(g)
   dog.root.position=p
   r={"dog":dog,"root":dog.root,"head":dog.head,"body":dog.spine,"kind":"Dog","cat":false,"squirrel":false,"bovine":false,"ox":false}
  else:r=artist.make(g,"Cat",p,.31,Color("82746b"))
  r.merge({"young":true,"pup":pup,"title":"Kuttu" if pup else "Malli","home":p,"target":p,
   "clock":rng.randf_range(0.,9.),"timer":1.7,"stride":0.,"walk":0.,"speed":0.,"look":0.,"graze":0.,"nap":0.,
   "calm":0.,"chew":0.,"joy":0.,"alarm":0.,"update":0.,"turn":0.,"tail_up":0.,"visitor":1.,"feed_until":0.})
  r.meal=r.dog.meal if pup else meal(g,r)
  r.meal.hide()
  herd.append(r)
 grow(g,g.day)

func grow(g,start):
 born=start
 last_day=g.day
 for r in herd:
  if not r.has("young"):continue
  var age=maxi(0,g.day-born)
  var t=smoothstep(0.,14. if r.pup else 12.,float(age))
  r.height=lerpf(.44,1.,t)*(1. if r.pup else .31)
  r.root.scale=Vector3.ONE*r.height
  if r.pup:r.dog.age(t)
  else:r.head.scale=Vector3.ONE*lerpf(1.23,1.,t)
  r.half=(Vector2(.155,.51) if r.pup else Vector2(.219,.79))*r.height
  r.stage=("puppy" if r.pup else "kitten") if t<.42 else ("adolescent" if t<1. else "adult")
  pose(g,r,0.)

func meal(g,r):
 var b=artist.b
 if r.bovine:
  for i in 17:
   var s=(i-8)*.009
   b.rod(Vector3(0,.004,.056),Vector3(s*1.37,.076+sin(i*3.)*.035,-.182+i*.005),.006,Color("8baf42") if i%2 else Color("60863c"),.001,5)
 elif r.cat:
  artist.ball(Vector3.ZERO,Vector3(.022,.027,.085),Color("98adbd"))
  artist.ball(Vector3(0,.011,-.072),Vector3(.017,.009,.008),Color("203540"))
  b.face(Vector3(0,0,.066),Vector3(0,.026,.11),Vector3(0,-.026,.11),Vector3(0,0,.066),Color("6a7791"))
 else:artist.ball(Vector3.ZERO,Vector3(.029,.021,.042),Color("ffb725"))
 return b.flush(g)

# Reuse the vehicle solver's separating axes. Retreat from contact stays legal.
func blocks(p:Vector2,u:Vector2,h:Vector2,old:Vector2,last:Vector2)->bool:
 var d2=pow(h.length()+2.21,2)
 for r in herd:
  var center=Hull.flat(r.root.position)
  if center.distance_squared_to(p)>d2:continue
  center-=Hull.flat(r.root.basis.z)*(.39 if r.bovine else .15)
  if Hull.blocks(p,u,h,center,Hull.flat(r.root.basis.x).normalized(),r.half,old,last,.025):return true
 return false

func nearest(r,p):
 var z=clampf(r.root.to_local(p).z,-1.16 if r.bovine else -.69,.463)
 return r.root.to_global(Vector3(0,0,z))

func slide(p,v,own,dt):
 for r in herd:
  if p.distance_squared_to(r.root.position)>8.:continue
  v=Contact.slide(p,v,nearest(r,p),own+r.half.x,dt)
 return v

func available(g,r):
 if g.mode!="foot" or g.in_house or g.swimming.wet or not g.board.is_empty():return false
 if r.cat and r.has("young"):return g.pos.distance_squared_to(r.root.position)<1.45*1.45
 var reach=(1.15 if r.squirrel else .61*minf(1.,g.hero.root.scale.y))+r.half.x
 var gap=g.pos-nearest(r,g.pos)
 return absf(gap.y)<.36 and Hull.flat(gap).length_squared()<reach*reach

func prompt(g,kitten_only=false):
 focus={}
 if handling or g.tea:return false
 var best=INF
 for r in herd:
  if kitten_only and not (r.cat and r.has("young")):continue
  if g.pos.distance_squared_to(r.root.position)<9. and available(g,r):
   var gap=g.pos.distance_squared_to(nearest(r,g.pos))
   if gap>=best:continue
   best=gap
   g.active="Fauna"
   g.prompt=("Watch   ·   " if r.squirrel or r.nap>.38 else "Visit   ·   ")+r.title+("" if r.squirrel else " the "+r.kind.to_lower())
   if r.has("young"):
    g.prompt=("Sleeping   ·   " if r.nap>.38 else "Pet   ·   ")+r.title+"   ·   "+r.stage
   if r.nap<.38 and (not r.has("young") or g.fish>0) and g.day*1440.+g.mins>=food_limit(g,r):
    g.prompt+="   ·   Feed "+("grass" if r.bovine else ("mango" if r.squirrel else "fish"))
   focus=r
 return not focus.is_empty()

func interact(g):
 var r=focus
 if not r or not available(g,r):return
 var options=[]
 var intro=r.title
 if r.has("young"):intro+="   ·   "+r.stage+"   ·   Day "+str(g.day-born+1)
 var now=g.day*1440.+g.mins
 if r.nap>.38:
  intro+=" is asleep."
 else:
  if r.squirrel:
   intro+="   ·   The striped tail flicks. Stay still and watch."
   options.append(["Watch quietly",begin.bind(g,r,false)])
  elif r.has("young"):
   options.append(["Pet "+r.title,begin.bind(g,r,false)])
  elif r.cat:
   intro+="   ·   A ginger tabby from the house."
   options.append(["Stroke her fur",begin.bind(g,r,false)])
  else:
   intro+=("   ·   The field ox is resting between jobs." if r.ox else "   ·   Grazing near home.")
   options.append(["Stroke the coat",begin.bind(g,r,false)])
  if now<food_limit(g,r):intro+="\nAlready fed and content."
  elif (r.cat or r.get("pup",false)) and g.fish<1:intro+="\nBring a fish from the jetty."
  elif r.squirrel and g.fruit<1:intro+="\nBring a fallen mango."
  elif r.bovine and (r.root.to_local(g.pos).z>-.58 or Hull.flat(g.pos-r.head.global_position).length()>.97):
   intro+="\nCome round to the muzzle to offer grass."
  else:
   options.append(["Give a handful of grass" if r.bovine else ("Give a fish   ·   1" if not r.squirrel else "Leave a mango   ·   1"),begin.bind(g,r,true)])
 options.append(["Leave quietly",g.stay])
 g.menu(intro,options)

func food_limit(g,r):
 return float(g.flags.get("fed_"+(r.title if r.has("young") else r.kind),r.feed_until)) if "flags" in g else r.feed_until

func begin(g,r,feed):
 if handling or not available(g,r) or r.nap>.38:return
 if r.cat and r.has("young") and Hull.flat(g.pos-r.root.position).length()>.66:
  handling=r
  approaching=true
  elapsed=0.
  feeding=feed
  r.alarm=0.
  g.message("Calling "+r.title+" over…",2.)
  return
 finish_approach(g,r,feed)

func finish_approach(g,r,feed):
 if feed:
  if g.day*1440.+g.mins<food_limit(g,r):return
  if r.cat or r.get("pup",false):
   if g.fish<1:return
   g.fish-=1
  elif r.squirrel:
   if g.fruit<1:return
   g.fruit-=1
  r.feed_until=g.day*1440.+g.mins+90.
  if "flags" in g:g.flags["fed_"+(r.title if r.has("young") else r.kind)]=r.feed_until
  r.chew=6.
  routines.fed(g,r)
  if "trails" in g:g.trails.stamp(g,"Village life",1,"Fed "+r.title)
 r.calm=6.
 r.joy=4.5
 r.alarm=0.
 r.target=r.root.position
 r.timer=5.
 elapsed=0.
 handling=r
 feeding=feed
 var reaction="chews the grass slowly." if r.bovine else ("takes the fish." if not r.squirrel else "nibbles the mango.")
 if not feed:reaction="leans into your palm." if r.cat else ("sits up and watches." if r.squirrel else "relaxes under your hand.")
 g.message(r.title+" "+reaction,3.)

func tick(g,dt):
 if born>=0 and last_day!=g.day:grow(g,born)
 if handling:
  elapsed+=dt
  if not available(g,handling) or g.speed>.82 or elapsed> (3.6 if approaching else 2.85):
   if approaching:g.message("Step closer to "+handling.title+".",2.)
   approaching=false
   handling.meal.visible=false
   handling={}
  elif approaching and Hull.flat(g.pos-handling.root.position).length()<=.66:
   var pet=handling
   handling={}
   approaching=false
   if pet.nap<=.38:finish_approach(g,pet,feeding)
 for r in herd:
  var d2=g.pos.distance_squared_to(r.root.position)
  r.root.visible=d2<(5184. if r.bovine else 1764.)
  r.update+=dt
  if r.update<(.24 if d2>961. else (.069 if d2>196. else 0.)):continue
  var step=minf(.27,r.update)
  r.update=0.
  update(g,r,step)
  if r.root.visible:pose(g,r,step)

func choose_point(g,r,threat):
 # Choose the next leg from here. A soft homeward bias takes over at dusk.
 var here=r.root.position
 var distance=here.distance_to(r.home)
 var radius=22. if r.has("young") else (48. if r.bovine else 36.)
 var homeward=smoothstep(radius*.55,radius,distance)
 if g.mins>1020.:homeward=maxf(homeward,smoothstep(1020.,1100.,g.mins))
 var forward=-r.root.basis.z.normalized()
 var target=here
 var best=-INF
 for i in 10:
  var direction=forward.rotated(UP,rng.randf_range(-PI,PI))
  var length0=rng.randf_range(1.2,5. if r.has("young") else 8.)
  var pos=here+direction*length0
  if not g.in_region(pos.x,pos.z,2.) or g.river_depth(pos.x,pos.z)>.05:continue
  if "walls" in g and g.walls and g.road_distance(pos.x,pos.z)<3.55:continue
  if r.bovine and "walls" in g and g.walls and _blocked_by_wall(g.walls,r,here,pos):continue
  var score=rng.randf_range(-1.,1.)+direction.dot(forward)*.52
  score+=homeward*direction.dot(here.direction_to(r.home))*3.
  if r.alarm>0.:score+=direction.dot(threat.direction_to(here))*3.
  if r.has("previous"):score-=maxf(0.,1.-pos.distance_to(r.previous)/4.)*2.
  if score>best:
   best=score
   target=pos
 r.previous=here
 r.target=target

func _blocked_by_wall(walls,r,here,p):
 var grid=walls.get_meta("district_grid",{})
 var planar=Hull.flat(p)
 var start=Hull.flat(here)
 var clearance=r.half.x+.13
 # Animals can pivot, look around and graze without taking a step.
 # Reserve the full sweep of the neck joint, neck and head (including
 # the ox's horns) in withers-height units, even on distant updates.
 if r.bovine:clearance=r.height*(.473+.613+.425)+.035
 elif r.cat or r.get("pup",false):clearance=maxf(clearance,r.height*(1.43 if r.cat else .92)+.035)
 for wall in grid.get(Vector2i(floori(p.x/8.),floori(p.z/8.)),[]):
  if wall[3] and wall[3].disabled:continue
  var d=(planar-wall[0]).abs()-wall[1]
  if maxf(d.x,d.y)>=clearance:continue
  var old=(start-wall[0]).abs()-wall[1]
  # Round the corners of the larger cattle footprint and always let an
  # animal move out of a tight spot, e.g. when a gate closes beside it.
  var gap=d.length() if r.bovine and d.x>0. and d.y>0. else maxf(d.x,d.y)
  var prior=old.length() if r.bovine and old.x>0. and old.y>0. else maxf(old.x,old.y)
  if gap<minf(prior,clearance):return true
 return false

func update(g,r,dt):
 r.clock+=dt
 var here=r.root.position
 var offset=g.pos-here
 var dist=offset.length()
 var moving_vehicle=g.mode!="foot"
 var night=g.mins<298. or g.mins>(1100. if r.squirrel else (1340. if r.cat else 1260.))
 night=routines.plan(self,g,r,dt,night)
 for key in ["timer","joy","chew","alarm","calm"]:r[key]=maxf(0.,r[key]-dt)
 var shy=not r.bovine and g.speed>(.8 if r.squirrel else 2.41)
 var avoid=(moving_vehicle and dist<2.92) or (shy and dist<1.68)
 if avoid and r.alarm<=0. and r.calm<=0. and not night:
  r.alarm=1.9
  choose_point(g,r,g.pos)
 var observe=not moving_vehicle and r.alarm<=0. and (dist<1.63+r.half.x or (r.bovine and dist<3. and available(g,r)))
 if observe and routines.approaching(r,dist):observe=false
 var wait=night or r.calm>0. or observe
 if approaching and handling==r and not night:
  # Use normal movement and obstacle checks before consuming any food.
  r.target=g.pos
 elif wait:
  r.target=here
  r.timer=1.
 elif routines.steer(self,g,r,dt):pass
 elif r.timer<=0.:
  choose_point(g,r,here)
  r.timer=rng.randf_range(8.,16.) if r.target!=here else 1.
 if r.cat:Artist.Small.groom_clock(g,r,dt,not night and handling!=r and g.mins<1020.)
 var delta=Hull.flat(r.target-here)
 var active=delta.length()>.046
 var speed=(.53 if r.bovine else (.65 if r.cat else .84))*(1.63 if r.alarm>0. else 1.)
 var target_speed=0.
 var turned=0.
 if active:
  var angle=atan2(-delta.x,-delta.y)
  var yaw=rotate_toward(r.root.rotation.y,angle,dt*(1.05 if r.bovine else 4.12)*(1.82 if r.alarm>0. else 1.))
  turned=angle_difference(r.root.rotation.y,yaw)
  r.root.rotation.y=yaw
  target_speed=speed*(1.-smoothstep(.04,.28,absf(angle_difference(yaw,angle))))
 r.speed=move_toward(r.speed,target_speed,dt*speed*4.)
 var amount=minf(delta.length(),r.speed*dt)
 if amount>.00001:
  var p=here+Vector3(delta.x,0.,delta.y).normalized()*amount
  var clear=p.distance_squared_to(g.pos)>=here.distance_squared_to(g.pos) or p.distance_to(g.pos)>(1.55 if r.bovine else .59)
  # Do not walk through a passer-by. Each local route is short, so an
  # occupied destination can simply be retried after the next idle.
  if clear:
   for other in herd:
    if other==r:continue
    if p.distance_to(other.root.position)<minf(here.distance_to(other.root.position),r.half.x+other.half.x+.28):
     clear=false
     break
  if clear:
   p.y=g.surface_height(p.x,p.z)
   if g.river_depth(p.x,p.z)>.05 or absf(p.y-here.y)>.024+amount*.45:clear=false
  if clear and "walls" in g and g.walls:
   clear=not _blocked_by_wall(g.walls,r,here,p)
   if g.road_distance(p.x,p.z)<minf(3.55,g.road_distance(here.x,here.z)):clear=false
  if clear and "cast" in g:
   for person in g.cast:
    if person.root==g.hero.root or not person.root.visible:continue
    var there=person.root.global_position
    if there.distance_squared_to(p)>5.4:continue
    var safe=.34+r.half.x
    var closest=nearest(r,there)
    if (closest+p-here).distance_to(there)<minf(safe,closest.distance_to(there)):
     clear=false
     break
  if clear and "traffic" in g:
   var axis=Hull.flat(r.root.basis.x).normalized()
   var mid=Hull.flat(r.root.basis.z)*(.39 if r.bovine else .15)
   clear=Hull.obstacle(g,null,Hull.flat(p)-mid,axis,r.half,Hull.flat(here)-mid,axis,.085)==""
  if clear:
   r.root.position=p
   r.stride=fposmod(r.stride+amount/r.height/(1.62 if r.squirrel else .86),1.)
  else:r.speed=0.
  if not clear or delta.length()-amount<.046:
   r.target=r.root.position
   r.timer=rng.randf_range(2.7,7.3) if r.bovine else rng.randf_range(1.3,4.8)
 # Turning is also a walk. The inside and outside hooves compensate
 # for the angular distance travelled about the body's centre.
 var pivot=turned*.41
 var linear=r.speed*dt/r.height
 var distance=sqrt(pivot*pivot+linear*linear)
 r.stride=fposmod(r.stride+(distance-linear)/(1.62 if r.squirrel else .86),1.)
 r.turn=move_toward(r.turn,pivot/maxf(.00001,distance),dt*7.)
 r.walk=move_toward(r.walk,minf(1.,distance*r.height/maxf(.00001,speed*dt)),dt*6.)
 var direction=r.root.to_local(g.pos)
 var look=atan2(-direction.x,-direction.z)
 var want=clampf(look,-.72,.72) if observe and not night else .19*sin(r.clock*.92)
 if observe and direction.z>.2 and absf(direction.x)<.1:want=r.look
 r.look=move_toward(r.look,want,dt*2.6)
 if r.cat:
  r.tail_up=move_toward(r.tail_up,1. if observe or r.joy>0. else .41*r.walk,dt*1.48)
 var eat=r.bovine and not observe and r.walk<.18 and not night and r.chew<=0. and r.calm<=0.
 var head_low=1.-smoothstep(.34,.82,sin(r.clock*.7)) if eat else 0.
 if r.chew>2. and r.bovine:head_low=.34
 head_low=routines.muzzle(r,head_low,observe,night)
 if r.bovine and observe and not night:
  # Lower the muzzle to meet a smaller visitor.
  head_low=maxf(head_low,.47*(1.-smoothstep(.60,.84,g.hero.root.scale.y)))
 r.graze=move_toward(r.graze,head_low,dt*1.16)

# Four-beat walking gait. The hoof slips backwards in the local frame
# only while its matching distance is travelled by the body. The shorter
# swing interval is eased, with clearance over the grass at mid-swing.
func legs(g,r,stand,bound):
 var sit=r.get("wash_sit",0.)
 for i in 4:
  var leg=r.legs[i]
  var phase=fposmod(r.stride+([.0,.5,.22,.72][i] if not r.squirrel else [0.,.04,.45,.49][i]),1.)
  var planted=.42 if r.squirrel else .62
  var swing=clampf((phase-planted)/(1.-planted),0.,1.)
  var drift=phase/planted if phase<planted else 1.-smoothstep(0.,1.,swing)
  var span=(1.62 if r.squirrel else .86)*planted
  var lift=(.19 if r.squirrel else .126)*sin(swing*PI)*r.walk
  var foot=leg.origin
  var arc=(drift-.5)*span*r.walk
  # A pivot uses shorter steps. Keep each foot on its own side and
  # reserve the space behind the hock for the descending tail.
  var room=.082 if r.bovine else .061
  foot.x-=clampf(arc*r.turn*leg.origin.z/.41,-room,room)
  if r.bovine and leg.rear:arc*=.86
  foot.z+=arc*(sqrt(maxf(0.,1.-r.turn*r.turn))+r.turn*leg.origin.x/.41)+(.041 if leg.rear else -.036)
  if not leg.rear:
   foot.z-=stand*.091
   foot.x*=1.-.58*stand
  # A tucked hind foot stays in front of the hock. The forepaw folds
  # forward on small animals, and under the chest in cattle.
  var resting=.218 if leg.rear else (-.276 if r.bovine else -.529)
  foot.z=lerpf(foot.z,resting,r.nap)
  foot.x*=1.+.23*r.nap
  var cos_pitch=cos(r.body.rotation.x)
  var angle=sin(r.body.rotation.x)
  # The squirrel launches from the hind toes and catches its weight on
  # the front paws. Raise only the swinging pair during a bound.
  var y=.1+lift+bound*.52*sin(PI*swing)
  if not leg.rear:y+=stand*.61
  foot.y=(y-r.body.position.y+angle*foot.z)/cos_pitch
  if sit>0.:
   # Hold the supporting forepaw fixed as the chest rises. Gather the
   # hind paws one at a time, then sample the new terrain under each.
   if leg.rear:
    var tuck=smoothstep(.0,.7,sit) if i==2 else smoothstep(.3,1.,sit)
    foot.z=lerpf(foot.z,.05,tuck)
    foot.x*=1.+.36*tuck
    y+=.071*sin(PI*tuck)
   foot=r.body.transform.affine_inverse()*Vector3(foot.x,y,foot.z)
  # Keep a world-space support point through direction changes. The
  # limb eases out before lift-off, and cannot pin a teleported animal.
  var spot=r.body.to_global(foot)
  if phase<planted and r.walk>.12 and r.nap<.05 and stand<.05:
   if not leg.has("plant") or phase<leg.contact_phase or spot.distance_squared_to(leg.plant)>pow(.29*r.height,2.):
    leg.plant=spot
   leg.contact_phase=phase
   var support=smoothstep(.12,.62,r.walk)*(1.-smoothstep(.81,1.,phase/planted))
   spot.x=lerpf(spot.x,leg.plant.x,support)
   spot.z=lerpf(spot.z,leg.plant.z,support)
   foot=r.body.to_local(spot)
  else:leg.erase("plant")
  if not leg.has("sample") or leg.sample.distance_squared_to(spot)>.00054:
   leg.sample=spot
   leg.floor_y=g.surface_height(spot.x,spot.z)
  # Adjust along world up. Using the pitched body's local Y also
  # moves the hoof fore and aft whenever the shoulder dips.
  foot+=r.body.basis.inverse()*UP*((leg.floor_y-r.root.position.y)/r.height)
  var raise_paw=r.wash_lift if sit>0. and i==0 else 0.
  if raise_paw>0.:foot=foot.lerp(r.wash_target,raise_paw)
  var target=foot
  var reach=.596 if r.bovine else (.511 if r.cat else .353)
  var pole=Z
  if leg.rear:
   var heel=.197 if r.bovine else (.146 if r.cat else .119)
   var fold=.19+.35*sin(swing*PI)*r.walk+.24*stand
   fold=lerpf(fold,1.44,maxf(r.nap,sit))
   target+=r.body.basis.inverse()*Vector3(0,cos(fold),sin(fold))*heel
   extend(leg.hock,target,foot,.204)
   reach+=.049-heel
   pole=-Z
  # The resting elbow and stifle lie outside the rib cage. Keep the
  # bend plane stable as the spine rolls up to a squirrel's alert pose.
  var side=signf(leg.origin.x)
  pole=r.body.basis.inverse()*pole
  pole=pole.lerp(Vector3(side*.73,-.21,1. if not leg.rear else -1.),r.nap)
  if sit>0. and leg.rear:
   pole=pole.lerp(r.body.basis.inverse()*Vector3(side*.58,0.,-1.),sit)
  elif raise_paw>0.:
   pole=pole.lerp(r.body.basis.inverse()*Vector3(-.7,-1.,.12),raise_paw)
  var length0=maxf(reach,leg.origin.distance_to(target)+.002)
  var knee=g.limb_joint(leg.origin,target,pole,length0*.536,length0*.464)
  var world_knee=r.body.to_global(knee)
  var clearance=leg.floor_y+r.height*.076-world_knee.y
  if clearance>0.:
   knee+=r.body.basis.inverse()*UP*clearance/r.height
  extend(leg.upper,leg.origin,knee,.331)
  extend(leg.lower,knee,target,.321)
  leg.foot.position=foot
  leg.foot.rotation.x=-r.body.rotation.x-.26*sin(swing*TAU)*r.walk
  if raise_paw>0.:leg.foot.rotation.x+=raise_paw*r.wash_pitch
  if r.squirrel and not leg.rear:leg.foot.rotation.x+=stand*.82

func extend(part,a,b,length0):
 var v=b-a
 part.position=a
 part.basis=Basis(Quaternion(Vector3.DOWN,v.normalized())).scaled_local(Vector3(1.,maxf(.001,v.length())/length0,1.))

func pose(g,r,_dt):
 if r.get("pup",false):
  var state="sleep" if r.nap>.35 else ("feed" if r.chew>0. else ("pet" if r.calm>0. else ("walk" if r.speed>.04 else "sniff")))
  r.dog.pose(g,_dt,r.clock,r.speed/r.height,state,r.look,0.,r.alarm>0.)
  return
 var t=r.clock
 var lively=1.-r.nap
 var affection=smoothstep(0.,1.95,r.joy)*smoothstep(0.,.54,4.5-r.joy)
 var chew_start=smoothstep(.98,1.51,elapsed) if feeding and handling and handling.root==r.root else 1.
 var nibble=chew_start if r.chew>0. else (r.graze if r.bovine else 0.)
 var cycle=r.stride*TAU
 var bound=(.067+.067*sin(cycle))*r.walk if r.squirrel else 0.
 var breath=sin(t*(1.77 if r.bovine else 3.92))*.006
 var stand=(1.-r.walk)*lively*(affection+(1.-affection)*smoothstep(.08,.68,sin(t*2.2))) if r.squirrel else 0.
 var height=.766 if r.bovine else (.677 if r.cat else .492)
 var low=.46 if r.bovine else .28
 var bounce=(.017*sin(cycle*2.)-.025)*r.walk+bound
 r.body.position=UP*(lerpf(height,low,r.nap)+breath+bounce+.171*stand)
 r.body.rotation.x=.644*stand
 r.neck.rotation.y=r.look*.66
 var neck_motion=.265-.826*r.graze if r.bovine else .31-.47*nibble
 r.neck.rotation.x=lerpf(neck_motion,-.233 if r.bovine else -.44,r.nap)+.043*sin(t*2.6)*lively
 r.head.rotation.x=(-.368-.137*r.graze if r.bovine else -.204-.34*stand)+.05*sin(cycle*2.)*r.walk
 r.head.rotation.y=r.look*.6+r.nap*.67
 r.head.rotation.z=.065*sin(t*1.52)+(.33 if r.cat else .127)*sin(t*5.1)*affection
 if r.cat:r.head.position.x=.06*affection*sin(t*5.1)
 var chew=t*(6.5 if r.bovine else 14.86)
 r.jaw.rotation.x=-(.11+.097*sin(chew))*nibble
 r.jaw.position.x=.024*cos(chew)*nibble
 var blink_time=.516 if r.cat else .123
 var blink=1.-smoothstep(.01,blink_time,absf(fposmod(t,4.13)-2.))
 for i in 2:
  r.eyes[i].scale.y=maxf(.04,(1.-blink)*lively*(1.-affection*.47))
  var flick=smoothstep(.85,1.,sin(t*2.37+i*1.96))*lively
  r.ears[i].rotation.x=-.17*flick
  r.ears[i].rotation.y=-r.look*.4+flick*.54*sin(t*18.)
 if r.cat:Artist.Small.groom_pose(r)
 if r.bovine:Artist.Cattle.weight(r,t)
 preload("res://fauna_tail.gd").pose(g,r,t,stand)
 legs(g,r,stand,bound)
 if r.bovine:Artist.Cattle.contact(r)
 else:Artist.Small.sync(g,r,stand)

func touch(r,p):
 if r.get("pup",false):return r.head.to_global(Vector3(0,-.071,-.218) if feeding else Vector3(0,.13,-.04))
 if feeding:
  return r.head.to_global(Vector3(0,-.10,-.416) if r.bovine else Vector3(0,-.031,-.344))
 if r.squirrel:return r.head.global_position
 var side=1. if r.root.to_local(p).x>=0. else -1.
 var z=r.root.to_local(p).z
 if z<-.57:
  var toward=r.head.to_local(p)
  var cheek=Vector3(toward.x,0,toward.z+.066).normalized()
  return r.head.to_global(Vector3(0,.019+.027*sin(6.*elapsed),-.066)+cheek*(.142 if r.bovine else .212))
 var zone=clampf(z,-.39,.38)
 var shift=.096*sin(6.*elapsed)
 var height=clampf((r.visitor*1.08/r.height)-.766,-.075,.126) if r.bovine else .157
 var width=(.253-.045*absf(zone)*2.-.052*maxf(height,0.)/.126) if r.bovine else .151
 return r.body.to_global(Vector3(width*side,height,zone+shift))

func animate(g,dt):
 if not handling or approaching:return
 var r=handling
 var m=g.hero
 var w=smoothstep(0.,.81,elapsed)*(1.-smoothstep(2.04,2.85,elapsed))
 r.visitor=m.root.scale.y
 var aim=touch(r,m.root.global_position)
 var delta=aim-m.root.global_position
 var reach=Hull.flat(delta).length()
 var factor=m.root.scale.y
 var yaw=atan2(-delta.x,-delta.z)+asin(clampf(.163*factor/maxf(.2,reach),0.,.62))
 m.root.rotation.y=lerp_angle(m.root.rotation.y,yaw,w*(1.-exp(-20.*dt)))
 var height=delta.y/factor
 var crouch=clampf((1.06-height)*1.07,0.,1.)
 var lean=clampf(.26+crouch*.79+(reach/factor-.59)*.64,.05,1.14)
 if r.squirrel and not feeding:
  crouch=.55
  lean=.4
 m.body.rotation.x=lerpf(m.body.rotation.x,-lean,w)
 var hip=Vector3(0,.79-.411*crouch*w,.124*crouch*w)
 m.body.position=hip-m.body.basis*UP*.79
 # The last few centimetres of a stroke come from leaning forward at
 # the hips, with the feet still planted. Never stretch the forearm.
 var gap=aim-m.arms[1].global_position
 var extra=clampf(gap.length()/factor-.555,0.,.145)
 if extra>0. and not r.squirrel:
  var adjust=m.root.global_basis.orthonormalized().inverse()*gap.normalized()*extra*w
  adjust.y=clampf(adjust.y,-.08,0.)
  m.body.position+=adjust
 m.head.rotation.x=lean*w*.45
 m.lap_mix=.66*crouch*w
 for i in 2:
  var ankle=m.root.to_global(Vector3((2*i-1)*.113,.08,(i*2-1)*w*.093*crouch))
  g.plant(m,i,ankle,-m.root.global_basis.z)
 # The free hand rests on a bent knee while visiting a smaller animal.
 if crouch>.34:g.grasp(m,0,m.knees[0].global_position+UP*.096,w)
 if not r.squirrel or feeding:g.grasp(m,1,aim,w)
 g.finish_clothes(m)
 if not feeding:return
 var hand=m.hands[1].to_global(Vector3(0,-.057,0))
 r.meal.visible=elapsed>.24 and elapsed<2.24
 # The offering travels from the palm to the muzzle. A feeding pause
 # leaves time to see the morsel before the animal takes it.
 var flight=smoothstep(.97,1.37,elapsed)
 var toss=clampf(hand.distance_to(aim)-.064,0.,.58)
 r.meal.global_position=hand.lerp(aim,flight)+UP*(toss*.32*sin(PI*flight))
 r.meal.rotation.y=m.root.rotation.y
 r.meal.scale=Vector3.ONE*maxf(.001,1.-smoothstep(1.84,2.23,elapsed))
