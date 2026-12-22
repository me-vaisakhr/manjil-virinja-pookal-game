extends Node3D
const VECUP=Vector3.UP
var monsoon=preload("res://monsoon.gd").new()
var grass_shader:ShaderMaterial
var ground_shader:ShaderMaterial
var plaster:Material
var floor_forms:StaticBody3D
var floodbeds=[]
var door_pivot:Node3D
var door_block:CollisionShape3D
var lit_lamp:OmniLight3D
var hearth:OmniLight3D
var stream_time=0.0
var house_sites=[]
var house_radii=[]
var post_steps:Vector3=Vector3.INF
var verandas=preload("res://veranda.gd").new()
var fields_wet=.04

# The map, traffic paths, road paint and tyre grip sample these same roads.
const REGION_X=945.
const REGION_Z=990.
const CHANNEL_LIMIT=950.
const DECK=2.55
const CHANNEL_X=28.75
const SPAN_RADIUS=11.25
const DECK_HALF=SPAN_RADIUS+.575
const PIER_OFFSET=SPAN_RADIUS-.45
# Local bank positions in metres. Keep the ferry approaches straight and
# leave a dry margin around the paddy bunds, verandas and the post office.
const CHANNEL_ROWS=[
 Vector3(-90,15.,42.5),Vector3(-77,21.2,42.1),Vector3(-51,21.3,39.7),
 Vector3(-47,20.3,36.2),Vector3(-38,19.98,36.15),Vector3(-32,16.1,37.92),
 Vector3(-23,16.7,38.02),Vector3(-16,17.5,40.),Vector3(-6,17.5,40.),
 Vector3(1,21.1,41.55),Vector3(6,21.58,40.9),Vector3(12,21.5,40.65),
 Vector3(21,21.18,39.6),Vector3(29,19.35,35.22),Vector3(35,21.2,35.16),
 Vector3(38,21.4,35.61),Vector3(45,21.2,41.7),Vector3(64,21.5,43.),
 Vector3(80,14.6,42.9)]
const SPANS=[-765.,-365.,-11.,364.,748.]
const SPINES=[-720.,-355.,0.,340.,706.]
const PORTS=[[12.,true,"Kadavu"],[12.,false,"East bank"],[-31.,false,"Post road"],[35.,true,"Paddy bend"],[-101.,true,"North grove"],[112.,false,"Ferry camp"],[-344.,false,"North crossing"],[-742.,true,"Hill ferry"],[344.,true,"Paddy ferry"],[729.,false,"South crossing"]]
var districts=[]
var survey
func in_region(x,z,margin=0.):
 return absf(x)<=REGION_X-margin and absf(z)<=REGION_Z-margin

func road(z:float)->float:
 var d=absf(z)
 var village=.54*sin((z-3.)*.142)+.18*sin(z*.226)+smoothstep(20.,32.,d)*1.45*sin(.09*z)
 return village*(1.-smoothstep(30.,48.,d))+smoothstep(78.,313.,d)*(-43.+27.*sin(z*.0082)+13.*cos(z*.017))
func path_z(x:float)->float:
 var d=absf(x)
 var village=sin((x-3.)*.25)*.27*(1.-smoothstep(10.,19.,x))*(1.-smoothstep(24.,44.,-x))
 return -11.+village+smoothstep(99.,250.,d)*(29.*sin(x*.0127)+10.*cos(.024*x))
func road_x(i:int,z:float)->float:
 if i==2:return road(z)
 return SPINES[i]+39.*sin(z*.0092+2.46*i)+12.*sin(z*.0205+i*3.3)+6.*sin(z*.031+1.21*i)
func road_z(i:int,x:float)->float:
 if i==2:return path_z(x)
 var bends=41.*sin(x*.0097+1.52*i)+16.*cos(x*.017+4.9*i)+5.*sin(.032*x+i)
 return SPANS[i]+smoothstep(58.,214.,absf(x-28.75))*bends

func junction(i:int,j:int)->Vector2:
 var at=Vector2(SPINES[i],SPANS[j])
 for k in 24:at=Vector2(road_x(i,at.y),road_z(j,at.x))
 return at

func road_distance(x:float,z:float)->float:
 var d=minf(absf(x-road(z)),absf(z-path_z(x)))
 for i in [0,1,3,4]:
  if absf(x-SPINES[i])<d+60.:d=minf(d,absf(x-road_x(i,z)))
  if absf(z-SPANS[i])<d+64.:d=minf(d,absf(z-road_z(i,x)))
 return d

func closest_span(z:float)->float:
 return SPANS[clampi(roundi(z/378.)+2,0,4)]
func crossing_at(x:float,z:float)->bool:
 return absf(x-CHANNEL_X)<=DECK_HALF and absf(z-closest_span(z))<3.85
func deck_at(x:float,z:float):
 return DECK if crossing_at(x,z) else null
func tyre_height(x:float,z:float)->float:
 if crossing_at(x,z):return DECK
 return survey.at(x,z) if survey else height_at(x,z)

# Depth below a bridge is deliberately independent of the deck surface.
# Use tyre_height for a vehicle travelling over the bridge.
func river_bed(x:float,z:float)->float:
 if survey:return survey.at(x,z)
 return height_at(x,z)

func river_depth(x:float,z:float)->float:
 if absf(x-CHANNEL_X)>42. or absf(z)>REGION_Z+4. or not survey:return 0.
 return maxf(0.,survey.SEA-survey.at(x,z,true))

# Flow follows a streamline between the two surveyed banks. The shallows
# are slower than mid-channel. The shader uses the same bank fraction.
var river_run=0.
var river_speed=.43
func current_at(p:Vector3)->Vector3:
 if absf(p.z)>=CHANNEL_LIMIT or absf(p.x-CHANNEL_X)>42.:return Vector3.ZERO
 var left=bank_at(p.z,true)
 var u=inverse_lerp(left,bank_at(p.z,false),p.x)
 if u<=0. or u>=1.:return Vector3.ZERO
 var near_x=lerpf(bank_at(p.z-.5,true),bank_at(p.z-.5,false),u)
 var far_x=lerpf(bank_at(p.z+.5,true),bank_at(p.z+.5,false),u)
 var speed0=river_speed*smoothstep(.035,.365,minf(u,1.-u))
 return Vector3(far_x-near_x,0.,1.)*speed0*(1.-smoothstep(CHANNEL_LIMIT-6.,CHANNEL_LIMIT,absf(p.z)))

func wave_height(p:Vector3,t:float)->float:
 return -.225+sin(p.x*2.+p.z*.88-t*2.)*.034+sin(p.z*3.1-p.x*1.24-t*2.8)*.021

func reach_offset(z:float)->float:
 for port in PORTS:
  if absf(z-port[0])<9.:
   return lerpf(_bend(port[0]),_bend(z),smoothstep(3.5,9.,absf(z-port[0])))
 return _bend(z)
func _bend(z:float)->float:
 var d=absf(z)
 var bend=smoothstep(41.,70.,d)*(8.*sin(z*.052)+3.*cos(z*.119))
 var sweep=17.*sin(z*.018)+7.*cos(z*.034)
 return lerpf(bend,sweep,smoothstep(145.,230.,d))*smoothstep(12.,94.,absf(z-closest_span(z)))
func bank_at(z:float,left:bool)->float:
 var span=absf(z-closest_span(z))
 var side=-1. if left else 1.
 var free=smoothstep(5.,16.,span)
 var taper=free
 for port in PORTS:
  if port[1]==left:taper*=smoothstep(3.,7.,absf(port[0]-z))
 var radius=13.85+1.06*sin(.073*z)+.73*cos(.106*z)
 var x=CHANNEL_X+side*lerpf(SPAN_RADIUS,radius,free)
 if z>=CHANNEL_ROWS[0].x and z<=CHANNEL_ROWS[-1].x:
  for i in range(1,CHANNEL_ROWS.size()):
   var end=CHANNEL_ROWS[i]
   if z>end.x:continue
   var start=CHANNEL_ROWS[i-1]
   var local=start.lerp(end,smoothstep(start.x,end.x,z))
   var weight=smoothstep(-90.,-78.,z)*(1.-smoothstep(65.,80.,z))
   x=lerpf(x,local.y if left else local.z,weight)
   break
 # Restrict the roughness around the village. The narrow waterline
 # detail is separate from the large bends followed by boats.
 var phase=1.33 if left else 0.
 var edge=.16*sin(.52*z+phase)+.08*cos(1.17*z+phase)
 return x+reach_offset(z)+edge*taper
# Shared by grading, scenery and traversal. Columns are X, Z, facing in
# quarter turns, wall finish and (optionally) the public room at that site.
const STORE_Z=-21.5
const VILLAGE_PLAN=[
 [-9,5,1,2,"CHAYA"],[-11,23,1,3,"HOME"],[-11,-36,1,0,"SCHOOL"],
 [8,STORE_Z,0,4,"STORES"],[50,1,-1,2],[-11,-21.6,0,0],[-21,-20.9,0,5],
 [46,-27,0,0,"POST OFFICE"],[49,14,-1,2],
 [-26,32,1,1],[-23,16,1,1],[-28,1,1,1],[-59,-26.5,0,1],
 [13,39,2,2],[43,33,2,2],[12,-42,0,0],[44,-43,0,0],[59,-39,0,0]]
const MOVED_HOUSES=[Vector2(-59,-26.5),Vector2(50,1),Vector2(44,-43),Vector2(59,-39),Vector2(-11,-21.6),Vector2(-21,-20.9)]
# Only a legacy position under one of the new footprints needs to move.
# Each landing is centred outside the front steps on the graded plot.
func relocate_legacy(p:Vector3)->Vector3:
 for i in house_sites.size():
  var q=house_sites[i]
  if Vector2(q.x,q.z) not in MOVED_HOUSES:continue
  if absf(p.x-q.x)>house_radii[i].x+.35 or absf(p.z-q.z)>house_radii[i].y+.35:continue
  var landing=q+Basis(VECUP,VILLAGE_PLAN[i][2]*PI*.5).z*5.25
  for lot in frontages:
   if lot.center==q:
    landing=lot.entry
    break
  landing.y=surface_height(landing.x,landing.z)+.07
  return landing
 return p

# A bend can cut a corner even when the centreline of the lot looks dry.
# Survey the complete width at the resolution of the village terrain.
func bank_clearance(x:float,z:float,rx:float,rz:float)->float:
 var steps=maxi(1,ceili(rz*4.))
 var low=INF
 for i in steps+1:
  var row=z+lerpf(-rz,rz,float(i)/steps)
  low=minf(low,maxf(bank_at(row,true)-x-rx,x-rx-bank_at(row,false)))
 return low

var plots={}
var foundations={}
func grade():
 for rec in [["Kadavu",2,2],["Kallumala",0,0],["Puthenchantha",1,2],["Kayalpuram",0,3],["Elamkulam",1,4],["Vettukad",3,3],["Kurisumukku",4,2],["Mukkavala",3,0]]:
  districts.append([rec[0],junction(rec[1],rec[2])])
 for site in VILLAGE_PLAN:
  var x=site[0]
  var z=site[1]
  var h=natural(x,z)
  if (x>=-11 and x<=18 and z>=-18) or (x==8 and z==STORE_Z):h=0.
  if x==-11 and z==-36:h=.44
  if x==46:h=1.22
  for i in range(floori(x/8.)-2,floori(x/8.)+3):
   for j in range(floori(z/8.)-2,floori(z/8.)+3):
    var k=Vector2i(i,j)
    if not plots.has(k):plots[k]=[]
    plots[k].append(Vector3(x,h,z))
 # Take the surveyed level after hills, landing ramps and bank falloff.
 # Reapply it only across the building pad. A quarter-turn swaps its axes.
 var pads={}
 for site in VILLAGE_PLAN:
  var at=Vector2(site[0],site[1])
  var half=plot_radius(site[2]%2!=0)
  pads[at]=Vector3(half.x,height_at(at.x,at.y),half.y)
 foundations=pads
func plot_radius(sideways:bool)->Vector2:
 return Vector2(3.4,4.45) if sideways else Vector2(4.45,3.4)

# Long, low grades let a loaded bus climb out of the valley. A narrow high
# resolution strip preserves the original footpaths and floors in Kadavu.
func regional_level(x:float,z:float,gap:float)->float:
 var land=3.3+1.18*sin(x*.021+z*.011)+1.16*sin(z*.017)*cos(x*.019)
 var ridge=smoothstep(185.,865.,absf(x))*(.4+.6*smoothstep(230.,670.,-z)+.4*smoothstep(50.,560.,x))
 land+=ridge*(10.+4.5*cos(z*.018+x*.008)+4.7*cos(x*.014)+1.06*sin(z*.037+x*.013))
 var slope=land*smoothstep(0.,55.,gap-5.)
 var span=absf(z-closest_span(z))
 if span<15. and gap<54.:
  var ramp=DECK*(1.-smoothstep(.82,31.,gap)) + land*smoothstep(8.,60.,gap)
  slope=lerpf(slope,ramp,1.-smoothstep(6.,15.,span))
 return slope

func height_at(x:float,z:float)->float:
 var left=x<28.75+reach_offset(z)
 return land_sample(x,z,absf(bank_at(z,left)-x),left)

func land_sample(x:float,z:float,gap:float,left:bool)->float:
 var outside=regional_level(x,z,gap)
 if x< -140. or x>152. or absf(z)>124.:return holy_sites.grade(x,z,outside)
 var mix_x=smoothstep(82.,137.,-x)+smoothstep(103.,149.,x)
 var mix_z=smoothstep(78.,122.,absf(z))
 var bay=0. if x<21.5 else 1.64
 bay*=smoothstep(0.,23.,gap)
 var core=bay
 if absf(z)<54. and x>=-51. and x<=73.:
  core=field_height(x,z)
  core*=smoothstep(.8,4.6,gap)
  for port in PORTS:
   if left==port[1]:core*=smoothstep(2.1,5.,maxf(absf(port[0]-z),gap))
  var d=absf(z+11.)
  if d<7.8 and x>4.4 and x<53.1:
   # Ease in gently at the provision store, then climb to the abutment.
   var apron=smoothstep(2.45,3.5,d)
   var ascent=smoothstep(4.4,CHANNEL_X-DECK_HALF+.025,x)
   var grade0=ascent*(1.-smoothstep(CHANNEL_X+DECK_HALF+.1,53.1,x))
   grade0*=1.-apron*(1.-smoothstep(10.4,15.8,x))*.78
   core=lerpf(core,DECK,grade0*(1.-smoothstep(3.94,7.8,d)))
  var approach=maxf(smoothstep(33.,49.,absf(z)),maxf(smoothstep(27.,44.,-x),smoothstep(50.,65.,x)))
  # Fade hills earlier at the bus turning circle, away from house foundations.
  if absf(x)<5.:approach=maxf(approach,smoothstep(29.,45.,absf(z)))
  core=lerpf(core,bay,approach)
  if not foundations.is_empty() and gap>1.:
   # Keep the shoulder of the bridge ramp clear of the shop veranda.
   var edge=smoothstep(1.,3.,gap)*smoothstep(2.45,3.5,d)
   var strongest=0.
   var weight=0.
   var level=0.
   for q in plots.get(Vector2i(floori(x/8.),floori(z/8.)),[]):
    var pad=foundations[Vector2(q.x,q.z)]
    var dist=maxf(absf(x-q.x)-pad.x,absf(z-q.z)-pad.z)
    var hillside=q.x>35. and q.z< -34.
    var radius=6.5 if hillside else 3.65
    if dist>=radius:continue
    var blend=1.-smoothstep(.75,radius,dist)
    var w=blend*blend if hillside else blend*exp(-5.*maxf(0.,dist))
    strongest=maxf(strongest,blend)
    weight+=w
    level+=pad.y*w
   if weight>0.:core=lerpf(core,level/weight,edge*strongest)
 var level=lerpf(core,outside,maxf(mix_x,mix_z))
 # Kadavu South. Cut the intervening knoll down to a single gentle
 # descent from the bamboo gate to the bus road. Blend the banks out
 # before the neighbouring compound wall and the bus stop platform.
 if x> -22.5 and x< -3. and z>28.65 and z<37. and not foundations.is_empty():
  var top=foundations[Vector2(-26,32)].y
  var lane=lerpf(top,natural(-3.2,z),smoothstep(-20.7,-3.2,x))
  var south=lerpf(37.,34.,smoothstep(-12.,-5.,x))
  var width=smoothstep(28.65,31.,z)*(1.-smoothstep(33.,south,z))
  var ends=smoothstep(-22.5,-21.,x)*(1.-smoothstep(-4.35,-3.,x))
  level=lerpf(level,lane,width*ends)
 # A narrow raised lane along the east bank climbs to the bridge. Keep
 # the landing and the existing house foundations on their own levels.
 if x>41.5 and x<45.35 and z> -7. and z<27.:
  var verge=smoothstep(41.5,43.,x)*(1.-smoothstep(43.9,45.35,x))
  var ramp=smoothstep(-7.,-5.,z)*(1.-smoothstep(24.,27.,z))
  var lane=1.46+.66*(1.-smoothstep(-6.,-.5,z))-.59*(1.-smoothstep(0.,5.,absf(z-12.)))
  # Meet the east-bank steps at their foot instead of leaving their
  # raised collision ramp suspended above the sunken lane.
  if not foundations.is_empty() and z>8. and z<19.:
   # Start the climb at the north edge of the landing. Starting at
   # its centre left a steep lip across the three homes' shared path.
   var entry=smoothstep(10.75,14.,z)*(1.-smoothstep(15.,19.,z))
   lane=lerpf(lane,foundations[Vector2(49,14)].y,entry)
  level=lerpf(level,lane,verge*ramp)
  # The raised house lane is 1.6 m above the East Bank jetty. Keep
  # its lower landing until the bend towards the house at z=14.
  # Spread the climb over the full approach. A smoothstep on the
  # short verge alone produced a >60 degree triangle across the path.
  if x<43.35 and absf(z-12.)<2.:
   var approach_grade=lane*clampf((x-41.51)/1.84,0.,1.)
   level=lerpf(approach_grade,level,smoothstep(.82,2.,absf(z-12.)))
 # A single level terrace for the wing and playing field. Ease back to
 # the existing road, neighbouring plots and the paddy to the west.
 if x< -4. and z< -27. and z> -85.:
  var terrace=smoothstep(-51.,-50.,x)*(1.-smoothstep(-8.,-4.,x))*smoothstep(-85.,-80.,z)*(1.-smoothstep(-30.,-27.,z))
  level=lerpf(level,.44,terrace)
  if x< -51.:
   var flat=smoothstep(-82.,-79.,x)*(1.-smoothstep(-52.,-51.,x))*smoothstep(-81.,-77.,z)*(1.-smoothstep(-50.,-47.,z))
   level=lerpf(level,0.,flat)
 return level
func field_height(x,z):
 var h=natural(x,z)
 if x>=4.5 and x<=21.5 and z>=-13.7 and z<=24.:return 0.
 var weight=0.
 var level=0.
 var strongest=0.
 for q in plots.get(Vector2i(floori(x/8.),floori(z/8.)),[]):
  var d=maxf(absf(x-q.x),absf(z-q.z))
  var blend=1.-smoothstep(5.3,9.,d)
  strongest=maxf(strongest,blend)
  var w=blend if q.x>35. and q.z< -34. else pow(blend,4.)
  level+=w*q.y
  weight+=w
 return lerpf(h,level/weight,strongest) if weight>0. else h
func natural(x,z):
 # Leveled areas at houses, rice plots and the bridge meet graded paths.
 var d=abs(x-road(z))
 var h=(1.32*sin(z*.126+.23)+.59*sin(z*.23))*smoothstep(12.,29.,abs(z))*(1.-smoothstep(2.8,7.,d))
 var slope=smoothstep(14.,26.,-x)*smoothstep(3.,13.,abs(z+11))
 h+=slope*(1.24+.63*cos(z*.29)+.7*sin(x*.38))
 h+=smoothstep(37.,48.,x)*(1.74+.45*sin(x*.13)+.67*sin(z*.18))
 h+=smoothstep(24.,35.,abs(z))*smoothstep(4.,12.,d)*(1.38+.9*sin(x*.21+z*.09)+.47*sin(z*.58))
 h+=smoothstep(45.,67.,abs(z))*6.4+smoothstep(54.,71.,abs(x))*4.5
 if absf(z+11)<4. and x>18 and x<37:return 0.
 return h*(smoothstep(0.,4.,x-37.) if x>37 else (1.-smoothstep(16.,21.,x)))
 
# Keep the height used by footsteps and saved positions on the same slope
# as each rural entrance. Only inspect the plots touching this eight-metre cell.
var porch_cells={}
func register_porch(f,top,run,rise):
 var a=f.center
 var record=[a,f.forward,top,run,rise]
 for x in range(floori((a.x-5.)*.125),floori((a.x+5.)*.125)+1):
  for z in range(floori((a.z-5.)*.125),floori((a.z+5.)*.125)+1):
   var cell=Vector2i(x,z)
   if not porch_cells.has(cell):porch_cells[cell]=[]
   porch_cells[cell].append(record)

# A public ferry deck shares the collision height of its wooden planks.
# Keep the small rectangle list available to terrain and swimming alike.
var ferry_decks=[]
func ferry_deck(x,z,margin=0.):
 for center in ferry_decks:
  if absf(z-center.z)<=1.80+margin and absf(x-center.x)<=center.y+margin:return true
 return false

func surface_height(x,z):
 if ferry_deck(x,z):return .12
 if x>=-49. and x<=-32. and z>=-38.35 and z<=-30.85:return .44+.06*smoothstep(-38.35,-37.95,z)
 if x>=-50. and x<=-10. and z>=-53. and z<=-44.:return .44+.06*(1.-smoothstep(-44.4,-44.,z))
 var a=tyre_height(x,z)
 if absf(x)>69. or absf(z)>60.:
  var houses=porch_cells.get(Vector2i(floori(x*.125),floori(z*.125)))
  if houses:
   for h in houses:
    var dx=x-h[0].x
    var dz=z-h[0].z
    var u=absf(dx*h[1].z-dz*h[1].x)
    var v=dx*h[1].x+dz*h[1].z
    if u<=4.225 and absf(v)<=3.195:return h[2]
    if u<=1.02 and v>3.195 and v<3.195+h[3]:
     return maxf(a,h[2]-h[4]*(v-3.195)/h[3])
 var plot=holy_sites.grid.get(Vector2i(floori(x/48.),floori(z/48.)))
 if plot and plot.kind==1:
  var local=(Vector2(x,z)-plot.p).rotated(plot.angle)
  if absf(local.x)<2.76 and local.y>=-.9 and local.y<=4.7:return plot.level+.354
  if absf(local.x)<1.575 and local.y>4.7 and local.y<5.42:return plot.level+.354*(5.42-local.y)/.72
 if (z>1.6 and z<22.4 and x>4.8 and x<20.5) or (absf(z)>50. and absf(z)<77. and (x< -24. or x>9.) and x> -80. and x<20.):
  a=maxf(a,preload("res://paddy_beds.gd").bund(x,z))
 for port in PORTS:
  if absf(z-port[0])>1.27:continue
  var depth=(x-bank_at(port[0],port[1]))*(1. if port[1] else -1.)
  if depth>=-1.8 and depth<=1.56:return .12*clampf((depth+1.8)/.48,0.,1.)
 for i in house_sites.size():
  var q=house_sites[i]
  var half=house_radii[i]
  if absf(x-q.x)<half.x and absf(z-q.z)<half.y:return q.y+.34
 # The counter, public queue and player all use the same veranda ramp.
 if absf(x-post_steps.x)<=1.03 and z>=post_steps.z and z<=post_steps.z+verandas.EXTENT:
  return post_steps.y+verandas.TOP*(1.-(z-post_steps.z)/verandas.EXTENT)
 # Match the collision ramp on the tea shop's side entrance. Foot IK
 # samples either side of each ankle, so include the landing itself.
 if absf(z-2.19)<1.03 and x>=-5.6 and x< -4.65:return .34*(-4.65-x)/.95
 if abs(z-23)<1.1 and x> -7.6 and x< -6.65:return .34*(-6.65-x)/.95
 return a

func col_mesh(verts:PackedVector3Array):
 var collider=CollisionShape3D.new()
 var shape=ConcavePolygonShape3D.new()
 shape.backface_collision=true
 shape.set_faces(verts)
 collider.shape=shape
 floor_forms.add_child(collider)
func slope_piece(a,b,c,d):
 col_mesh(PackedVector3Array([a,c,b,a,d,c]))
func collide_top(origin,turn,width,depth):
 var f=turn.z*depth*.5
 var right=turn.x*width*.5
 var p=origin+VECUP*.34
 slope_piece(p-right+f,p+right+f,p+right-f,p-right-f)
 var edge=origin+f
 var lip=turn.x*1.03
 verandas.add(edge,turn,minf(1.03,width*.5))
 var foot=edge+turn.z*verandas.EXTENT
 slope_piece(foot-lip,foot+lip,edge+lip+VECUP*.34,edge-lip+VECUP*.34)

func building_y(x,z):
 return height_at(x,z)

func make_plaster(code):
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=code
 return mat

func install_textures():
 # World-space detail remains at the same scale whatever the size of a wall.
 var common="""float hash21(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
 }
 float grain(vec2 p){
 vec2 f=fract(p);f=f*f*(3.0-2.0*f);
 vec2 i=floor(p);
 return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.,1.)),f.x),f.y);
 }
 """
 var prefix="""shader_type spatial;
 render_mode cull_disabled;
 varying vec3 world;
 varying vec3 base_n;
 uniform float storm = 0.;
 uniform float clock_s = 0.;
 """
 var static_vertex="""void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 base_n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 }"""
 var surface="""void fragment(){
 vec3 n=abs(base_n);
 vec2 a= n.y>.6?world.xz:(n.x>n.z?world.zy:world.xy);
 float dirt=grain(a*.82)*.39+grain(a*6.4)*.33+grain(a*39.)*.18+hash21(floor(a*154.))*.1;
 vec3 pigment=COLOR.rgb;
 float woodmask=step(pigment.b*1.55,pigment.r)*step(pigment.g*1.16,pigment.r);
 float fibre=grain(a*vec2(3.,92.)+grain(a*7.)*2.);
 float low=1.-smoothstep(.18,.97,world.y+.32*grain(a*2.5));
 vec3 coat=pigment*(.61+dirt*.64)*mix(1.,.73+.39*fibre,woodmask);
 ALBEDO=coat*mix(vec3(1.),vec3(.55,.62,.43),low*.74);
 ROUGHNESS=.84-storm*.28;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 }"""
 plaster=make_plaster(prefix+common+static_vertex+surface)
 grass_shader=ShaderMaterial.new()
 grass_shader.shader=Shader.new()
 grass_shader.shader.code=prefix+common+"""uniform vec2 breeze;
 void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 base_n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 float amount=COLOR.g>COLOR.r*.92 && COLOR.g>COLOR.b*1.17 ? 1.0:0.;
 float sway=sin(clock_s*1.75+world.x*.46+world.z*.27)+.3*sin(clock_s*3.4+world.z*1.44);
 float strength=(smoothstep(.0,.5,VERTEX.y)*.036+smoothstep(3.,10.,VERTEX.y)*.24);
 VERTEX.xz+=breeze*amount*(.76+.53*sway)*strength;
 }void fragment(){
 float tint=grain(world.xz*.69);
 ALBEDO=COLOR.rgb*(.58+.49*tint);
 BACKLIGHT=COLOR.rgb*.28;
 ROUGHNESS=.75;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 }"""
 ground_shader=ShaderMaterial.new()
 ground_shader.shader=Shader.new()
 ground_shader.shader.code=prefix+common+static_vertex+"""
 uniform sampler2D paths : filter_linear,repeat_disable;
 uniform float deck_y;
 uniform float channel_x;
 uniform float deck_half;
 uniform float standing_water=0.;
 uniform sampler2D hollows : filter_linear,repeat_enable;
 uniform vec3 step_a=vec3(0.,0.,-4.);
 uniform vec3 step_b=vec3(0.,0.,-4.);
 uniform vec3 step_c=vec3(0.,0.,-4.);
 uniform vec3 step_d=vec3(0.,0.,-4.);
 float track_ring(vec2 p,vec3 event0){
  float age=clock_s-event0.z;
  float d=length(p-event0.xy)-age*1.1;
  return (1.-smoothstep(.02,.094,abs(d)))*(1.-smoothstep(.04,.92,age));
 }
 uniform sampler2D routes : filter_linear,repeat_disable;
 float distance_to_roads(float p, float s, float band){
  float u=(s+1024.25)/2048.;
  vec4 d=abs(vec4(p)-texture(routes,vec2(u,band)));
  return min(min(d.x,d.y),min(d.z,d.w));
 }
 void fragment(){
 vec2 uv=world.xz;
 float x=uv.x;float z=uv.y;
 vec2 spine=vec2(texture(routes,vec2((z+1024.25)/2048.,.5)).r,texture(routes,vec2((x+1024.25)/2048.,.5)).g);
 vec2 village=abs(uv-spine);
 float ns=min(village.x,distance_to_roads(x,z,1./6.));
 float ew=min(village.y,distance_to_roads(z,x,5./6.));
 float d=min(ns,ew)-1.7*(1.-smoothstep(5.5,11.,max(ns,ew)))*smoothstep(58.,97.,length(uv));
 // Swept areas for coaches and goods lorries turning off the highway.
 vec2 bay=abs(vec2(x+6.,abs(z)-60.5))-vec2(8.1,11.1);
 vec2 bayEW=abs(vec2(abs(x-10.5)-66.2,z+5.))-vec2(11.7,8.1);
 float turning=min(length(max(bay,vec2(0.))),length(max(bayEW,vec2(0.))));
 float center=d;
 d=min(d,turning);
 float cloud=grain(uv*.5);
 float dirt=grain(uv*4.4);
 float detail=grain(uv*32.);
 float grainy=hash21(floor(uv*131.));
 float grit=dirt*.39+detail*.35+grainy*.26;
 float verge=d+.43*(dirt-.5)+.57*(cloud-.5)+.12*grainy;
 float path=abs(z-(12.+.58*sin(x*.62)))+max(0.,max(3.-x,x-21.));
 path=min(path,abs(z-(23.+.48*sin(x*.45)))+max(0.,max(-8.-x,x-20.)));
 path=min(path,abs(z-(5.+.33*sin(x)))+max(0.,max(-7.-x,x)));
 path=min(path,abs(z-1.)+max(0.,max(2.-x,x-20.)));
 path=min(path,abs(x-(43.+.72*sin(z*.5)))+max(0.,max(-23.-z,z+11.)));
 path=min(path,abs(z+36.)+max(0.,max(-8.-x,x)));
 path=min(path,abs(z+4.)+max(0.,max(2.-x,x-11.)));
 float grass=smoothstep(4.04,5.34,verge)*smoothstep(.48,1.66,path+.6*(dirt-.5)+.38*detail);
 verge=min(verge,min(length(vec2(max(0.,888.-abs(x)),max(0.,ew-8.))),length(vec2(max(0.,948.-abs(z)),max(0.,ns-8.)))));
 float asphalt=1.-smoothstep(3.30,3.64,verge);
 float patchwork=grain(uv*.086+cloud*.52);
 float moisture=smoothstep(.27,.76,patchwork*.74+cloud*.26);
 vec3 meadow=mix(vec3(.205,.265,.054),vec3(.036,.143,.046),moisture);
 meadow*=.76+.38*cloud+.18*dirt;
 float speck=smoothstep(.72,.9,detail)*smoothstep(.48,.78,dirt);
 meadow=mix(meadow,vec3(.52,.36,.085),speck*.38);
 vec3 soil=mix(vec3(.20,.060,.024),vec3(.54,.255,.106),dirt);
 soil=mix(soil,vec3(.39,.16,.067),.32+.28*patchwork);
 float fringe=(cloud-.5)*.22+(detail-.5)*.24;
 grass=smoothstep(.04,.96,grass+fringe);
 float track=texture(paths,uv/2048.0+vec2(.5)).r;
 grass*=1.-smoothstep(.18,.85,track+fringe);
 vec3 ground=mix(soil,meadow,grass);
 ground=mix(ground,vec3(.32,.29,.087),grass*(1.-grass)*1.38);
 // Weathered bitumen with broad repairs, pale stone chips and a
 // broken, dusty edge. Fade fine grains before they shimmer at distance.
 float distance0=length(VERTEX);
 float near0=1.-smoothstep(4.,19.,distance0);
 float wear=texture(hollows,uv/67.).r;
 float patchiness=texture(hollows,vec2(x*.8+z*.6,z*.8-x*.6)/143.+vec2(.37,.19)).r;
 vec3 road=mix(vec3(.081,.079,.077),vec3(.178,.171,.157),.5*cloud+.5*patchiness);
 road*=.81+.36*wear-.12*smoothstep(.58,.62,patchiness+.11*(dirt-.5));
 road+=vec3(.096,.086,.072)*smoothstep(.69,.89,grainy)*near0*detail;
 road=mix(road,soil,.32*smoothstep(2.74,3.59,verge)*dirt);
 // Faded roadside aggregate, tyre tracks and a broken centre line outside Kadavu.
 float tracks=1.-smoothstep(.12,.43,abs(abs(center-1.63)-.78));
 road*=1.-tracks*.17;
 float side=ns;
 float way=side<.1?z:x;
 float stripe=(1.-smoothstep(.045,.09,center))*step(.6,fract(way/7.3))*smoothstep(115.,148.,length(uv));
 road=mix(road,vec3(.72,.62,.43),stripe*(.32+.38*grit));
 // The bridge has a sealed centre, concrete margins and two steel
 // expansion joints. The riverbed below it uses a separate material.
 float end_gap=deck_half-abs(x-channel_x);
 float margin=0.;
 if(end_gap>=-.64 && ew<3.86 && world.y>deck_y-.15){
  asphalt=1.;
  grass=0.;
  margin=smoothstep(3.19,3.235,ew+.035*(dirt-.5));
  vec3 kerb=vec3(.32,.305,.263)*(.75+.33*dirt+.16*cloud);
  kerb*=1.-.26*smoothstep(3.4,3.72,ew);
  road=mix(road,kerb,margin);
  float joint=abs(end_gap-.20);
  road*=1.-.39*(1.-smoothstep(.011,.038,joint));
  road+=vec3(.060)*(1.-smoothstep(.015,.027,abs(joint-.06)));
 }
 vec3 base=mix(ground,road,asphalt)*(.76+.43*mix(grit,.62*dirt+.19,asphalt*(1.-near0)));
 float puddle=0.;
 float rings=0.;
 float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
 if(standing_water>.015 && grass<.97){
  float hollow=.68*wear+.32*patchiness+.043*(dirt-.5)+.021*(detail-.5)*near0;
  float pool0=standing_water*smoothstep(.814-.24*standing_water,.925-.24*standing_water,hollow);
  puddle=pool0*(1.-grass)*(1.-margin)*smoothstep(.86,.99,base_n.y);
  vec2 cell=uv*1.9+vec2(patchiness,wear);
  float age=fract(clock_s*2.1+hash21(floor(cell)));
  float drops=abs(length(fract(cell)-.5)-.46*age);
  rings=storm*(1.-age)*(1.-smoothstep(.0,.056,drops));
  rings+=track_ring(uv,step_a)+track_ring(uv,step_b)+track_ring(uv,step_c)+track_ring(uv,step_d);
 }
 // Damp stone retains its grain. Only low spots have a continuous
 // film of water, and falling rain breaks up even those reflections.
 float wet=clamp(.55*standing_water+.45*storm,0.,1.);
 float film=puddle*clamp(1.-.21*rings,0.,1.);
 float distant=smoothstep(8.,40.,distance0);
 float aggregate=.65+.13*(grit-.5)+.072*(cloud-.5);
 vec3 damp=base*(1.-.24*wet)+vec3(.019,.024,.032)*asphalt*wet*(.42+fres);
 vec3 sky=mix(vec3(.065,.093,.101),vec3(.245,.302,.343),fres);
 float reflectance=(.34+.36*fres)*(1.-.72*distant);
 ALBEDO=mix(damp,sky,film*reflectance)+vec3(.146,.17,.18)*rings*puddle;
 // Keep low-angle sunlight off soil and meadow, including when the
 // shower has just ended. Give exposed water its own softer highlight.
 float sheen=asphalt*(1.-margin);
 ROUGHNESS=mix(mix(.97,mix(.91,aggregate,sheen),wet),.41+.064*storm+.12*distant,film);
 SPECULAR=mix(.044+.074*sheen+wet*(.025+.045*sheen),.245-.07*distant,film);
 }"""

 # Sample the same five longitudinal and transverse splines as NPCs at
 # 50 cm spacing. The texture stores world coordinates, not paint colours.
 var lookup=Image.create(4096,3,false,Image.FORMAT_RGBAF)
 for i in 4096:
  var a=i*.5-1024.
  lookup.set_pixel(i,0,Color(road_x(0,a),road_x(1,a),road_x(3,a),road_x(4,a)))
  lookup.set_pixel(i,1,Color(road(a),path_z(a),0.,1.))
  lookup.set_pixel(i,2,Color(road_z(0,a),road_z(1,a),road_z(3,a),road_z(4,a)))
 ground_shader.set_shader_parameter("routes",ImageTexture.create_from_image(lookup))
 ground_shader.set_shader_parameter("hollows",ImageTexture.create_from_image(monsoon.hollows_image()))
 ground_shader.set_shader_parameter("deck_y",DECK)
 ground_shader.set_shader_parameter("channel_x",CHANNEL_X)
 ground_shader.set_shader_parameter("deck_half",DECK_HALF)

var holy_sites=preload("res://courts.gd").new()
func add_rolling_ground(progress=Callable()):
 holy_sites.prepare(self)
 floor_forms=StaticBody3D.new()
 add_child(floor_forms)
 survey=preload("res://survey.gd").new()
 await survey.build(self,progress)

func make_water():
 var sh=preload("res://river_surface.gdshader")
 var mat=ShaderMaterial.new()
 mat.shader=sh
 var noise=FastNoiseLite.new()
 noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 noise.frequency=.049
 noise.fractal_octaves=4
 noise.seed=733
 var tile=noise.get_seamless_image(256,256,false,false,.25)
 tile.generate_mipmaps()
 mat.set_shader_parameter("currents",ImageTexture.create_from_image(tile))
 return mat


# Stored separately from the original quest-house array, whose indices
# select individual interiors and the atlas.
var frontages=[]
var hut_sites=[]
var courts=[]
var plot_blockers=[]
func clear_new_plot(p:Vector3)->Vector3:
 for obj in plot_blockers:
  var half=obj.shape.size*.5
  if absf(p.x-obj.position.x)>half.x+.34 or absf(p.z-obj.position.z)>half.z+.34:continue
  var best=INF
  var next=p
  for court in frontages:
   var distance=Vector2(court.center.x-p.x,court.center.z-p.z).length_squared()
   if distance>=best:continue
   next=court.entry
   best=distance
  next.y=surface_height(next.x,next.z)+.07
  return next
 return p
