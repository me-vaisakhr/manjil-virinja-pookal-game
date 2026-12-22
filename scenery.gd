extends RefCounted
# The outer villages share building parts and plant meshes. Occlusion ranges
# are local to each lot or grove, so the entire district is never drawn at once.
const Woods=preload("res://woodland.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TIMBER=Color("523027")
const TILE=Color("a84125")
const MILK=Color("fae6b2")
const INK=Color("27352d")
const MOSS=Color("365d3d")
const TEAL=Color("24675c")
const RED=Color("ab3223")
const YELLOW=Color("f2be56")
const STONE=Color("857967")
const CREAM=Color("dbc598")
const LETTERS=["കടവ്","കല്ലുമല","പുത്തൻചന്ത","കായൽപുരം","ഏലംകുളം","വെട്ടുകാട്","കുരിശുമുക്ക്","മുക്കവല"]
const SHOPS=["","മലഞ്ചരക്ക്","ചന്ത","കയർ സംഘം","അരിമിൽ","എസ്റ്റേറ്റ് ഓഫീസ്","പള്ളി സ്റ്റോർ","ടൗൺ ഹാൾ"]
const CENTRES=[[2,2],[0,0],[1,2],[0,3],[1,4],[3,3],[4,2],[3,0]]
var world
var root: Node3D
var rng=RandomNumberGenerator.new()
var meshes={}
# Household jobs use these surveyed positions even in a headless world.
var orchards={"palm":PackedVector2Array(),"tree":PackedVector2Array(),"banana":PackedVector2Array()}
var batches={}
var occupied={}
var power_lines=[]
var compact_yards={}
var c=Craft.new()
var malayalam
var lot_size=112.
var path_mask:Image
var yard=preload("res://plots16.gd").new()

func build(g):
 world=g
 rng.seed=19840618
 _reserve(-29.,-55.,22.,25.)
 _reserve(-65.,-64.,14.,14.)
 yard.setup(g)
 yard.local_buildings()
 _walkways()
 # Reserve the grounds before allocating any of the outlying homes or
 # their gated compounds. Include the approach from the Route 12 stop.
 for plot in world.holy_sites.plots:
  var gate=plot.p+Vector2(sin(plot.angle),cos(plot.angle))*25.
  _reserve(plot.p.x,plot.p.y,20.,20.)
  for home in plot.homes:
   var center=plot.p+home.at.rotated(-plot.angle)
   _reserve(center.x,center.y,6.5,6.5)
   _trail(home.start,home.end)
  var last=Vector2(-5.,19.)
  for point in preload("res://courts.gd").staff_lane(plot).slice(2):
   var next=Vector2(point.x,point.z)
   _trail(plot.p+last.rotated(-plot.angle),plot.p+next.rotated(-plot.angle))
   last=next
  var beyond=plot.p+Vector2(sin(plot.angle),cos(plot.angle))*28.
  _trail(plot.p+Vector2(sin(plot.angle),cos(plot.angle))*19.,beyond)
  if plot.kind==2:
   # Round the corner before turning towards the bus stop.
   var corner=plot.p+Vector2(-11.,28.).rotated(-plot.angle)
   _trail(beyond,corner)
   beyond=corner
  _trail(beyond,plot.road)
  for j in 7:
   var path=gate.lerp(plot.road,j/6.)
   _reserve(path.x,path.y,8.,8.)
  _reserve(gate.x,gate.y,16.,12.)
 root=Node3D.new()
 root.name="Outlying villages"
 world.add_child(root)
 malayalam=preload("res://fonts/board.tres")
 # Prepare meshes once, then use local transforms in each culling cell.
 for i in 4:_homestead(i)
 # The same fired-clay tread is instanced at each site's measured rise.
 c.box(-U*.51,Vector3(2.,.98,.996),Color("914528"))
 c.box(-U*.026,Vector3(2.04,.052,1.),Color("bc6841"))
 _save("veranda step")
 _palm()
 _jackfruit()
 _banana()
 _verge()
 _pole()
 _marker()
 for i in range(1,world.districts.size()):_district(i)
 for across in [false,true]:
  for r in 5:_corridor(across,r)
 _resettle_houses()
 world.service_lines.wire_houses(world,self,power_lines)
 world.ground_shader.set_shader_parameter("paths",ImageTexture.create_from_image(path_mask))
 path_mask=null
 _groves()
 # Survey secondary signs last to preserve seeded lots, footpaths and trees.
 _hamlets()
 _understory()
 _shade_lanes()
 _flush()
 yard=null
 world=null

func randf_in(a,b):
 return rng.randf_range(a,b)
func _save(key,mat=null):
 var old=c.flush(root)
 if mat:old.mesh.surface_set_material(0,mat)
 meshes[key]=old.mesh
 root.remove_child(old)
 old.free()
func _place(key,p,angle=0.,scale=1.):
 var id=Vector2i(floori(p.x/lot_size),floori(p.z/lot_size))
 if not batches.has(id):batches[id]={}
 var zone=batches[id]
 if not zone.has(key):zone[key]=[]
 var base=Basis(U,angle).scaled(Vector3.ONE*scale)
 zone[key].append(Transform3D(base,p-Vector3(id.x+.5,0,id.y+.5)*lot_size))
func _flush():
 root.set_meta("orchards",orchards)
 for id in batches:
  for key in batches[id]:
   var transforms=batches[id][key]
   var obj=MultiMeshInstance3D.new()
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=meshes[key]
   mm.instance_count=transforms.size()
   for i in transforms.size():mm.set_instance_transform(i,transforms[i])
   obj.multimesh=mm
   obj.position=Vector3(id.x+.5,0,id.y+.5)*lot_size
   obj.visibility_range_end=208. if key is String and key=="grass" else 302.
   obj.visibility_range_end_margin=14.
   if key is String and key in ["grass","fern"]:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if key is String and key=="fern":
    obj.visibility_range_end=84.
    obj.visibility_range_end_margin=4.
   obj.set_meta("scenery_kind",str(key))
   root.add_child(obj)
 batches.clear()

# Test neighbouring plots before accepting a site. No decorative prop blocks a
# traffic lane, the river or the manoeuvring aprons in the original village.
func _available(x,z,rx,rz,margin=6.3,include_yards=true):
 if absf(x)+rx>884. or absf(z)+rz>943.:return false
 if (x+rx> -79 and x-rx<101 and absf(z)-rz<66) or (x+rx> -32 and x-rx<12 and absf(z)-rz<89):return false
 if x+rx> -25 and x-rx<78:
  if absf(z)-rz<177.:return false
  if world.bank_clearance(x,z,rx,rz)<3.:return false
 var d=world.road_distance(x,z)
 if d<margin+maxf(rx,rz):return false
 if rx>1. or rz>1.:
  for a in [-rx,rx]:
   for b in [-rz,rz]:
    if world.road_distance(x+a,z+b)<margin:return false
 for i in range(floori((x-rx)*.0625),floori((x+rx)*.0625)+1):
  for j in range(floori((z-rz)*.0625),floori((z+rz)*.0625)+1):
   for r in occupied.get(Vector2i(i,j),[]):
    if absf(x-r.x)<rx+r.z and absf(z-r.y)<rz+r.w:return false
 return not include_yards or not _in_yard(x,z,rx,rz)

# Keep the extra apron of a compact yard separate from the old footprint.
# A tree that loses its site still draws its rotation from the original
# random stream, so a new fence cannot reshuffle the next village.
func _in_yard(x,z,rx,rz):
 for r in compact_yards.get(Vector2i(floori(x*.0625),floori(z*.0625)),[]):
  if absf(x-r.x)<rx+r.z and absf(z-r.y)<rz+r.w:return true
 return false

func _extra_yard(x,z,rx,rz):
 var box=Vector4(x,z,rx,rz)
 for i in range(floori((x-rx-14.)*.0625),floori((x+rx+14.)*.0625)+1):
  for j in range(floori((z-rz-14.)*.0625),floori((z+rz+14.)*.0625)+1):
   var k=Vector2i(i,j)
   if not compact_yards.has(k):compact_yards[k]=[]
   compact_yards[k].append(box)

func _reserve(x,z,rx,rz):
 var box=Vector4(x,z,rx,rz)
 for i in range(floori((x-rx)*.0625),floori((x+rx)*.0625)+1):
  for j in range(floori((z-rz)*.0625),floori((z+rz)*.0625)+1):
   var k=Vector2i(i,j)
   if not occupied.has(k):occupied[k]=[]
   occupied[k].append(box)

func _base(x,z):
 return Vector3(x,world.height_at(x,z),z)
func _lane(across,r,t,off):
 return Vector2(t,world.road_z(r,t)+off) if across else Vector2(world.road_x(r,t)+off,t)
func _label(pos,text,ang,scale,col=MILK,ml=false,max_width=2.23):
 var sign=world.text3(root,pos,text,scale,ang,col)
 if ml:
  sign.font=malayalam
  sign.language="ml"
  sign.pixel_size=minf(scale,max_width/malayalam.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x)
 sign.visibility_range_end=94.
 sign.outline_size=1
 return sign
func _roof(y,span,depth,color):
 # Hipped terracotta roof with clay ridge tiles and lapped courses.
 var peak=y+1.72
 var top=span-depth*.76
 for s in [-1.,1.]:
  var a=Vector3(-span,y,depth*s)
  var b=Vector3(span,y,depth*s)
  var v=Vector3(top,peak,0)
  var w=Vector3(-top,peak,0)
  if s>0:c.face(a,b,v,w,color)
  else:c.face(b,a,w,v,color*.91)
  var l=Vector3(span*s,y,-depth)
  var h=Vector3(span*s,y,depth)
  var e=Vector3(top*s,peak,0)
  if s<0:c.face(l,h,e,e,color*.93)
  else:c.face(h,l,e,e,color*.93)
  for j in 12:
   var t=j/12.
   var left=a.lerp(w,t)
   var right=b.lerp(v,t)
   var col=color*randf_in(.64,.89)
   c.box((left+right)*.5,Vector3(right.x-left.x,.055,.084),col)
   c.box((l.lerp(e,t)+h.lerp(e,t))*.5,Vector3(.084,.055,depth*2.*(1.-t)),col)
  c.rod(l,e,.087,color*1.22,-1,5)
  c.rod(h,e,.087,color*1.22,-1,5)
 c.box(U*peak,Vector3(top*2.,.16,.18),color*1.26)
 c.box(U*(y-.11),Vector3(2.*span,.17,2.*depth),TIMBER)
 for i in 20:
  c.box(Vector3(-span+.23+i*(span*2.-.46)/19.,y-.25,0),Vector3(.1,.14,depth*2.-.12),TIMBER*.75)
func _homestead(i):
 # The front verandah points to local +Z. Deep plinths embed in hillside plots.
 var shop=i==2
 var tall=i==3
 var walls=[MILK,Color("8eb6a2"),Color("d69254"),Color("ded7bc")][i]
 var wood=[TIMBER,TEAL,Color("775440"),Color("345f60")][i]
 var roof=[TILE,TILE*.74,Color("91371e"),Color("8f3e29")][i]
 c.box(-U*.35,Vector3(8.4,1.62,6.3),Color("814331"))
 c.box(U*.45,Vector3(8.53,.14,6.42),STONE)
 c.box(U*.55,Vector3(8.56,.07,6.46),Color("a5492c"))
 if shop:
  c.box(Vector3(0,1.94,-.54),Vector3(8.08,2.74,4.94),walls)
  c.box(Vector3(0,.84,-.54),Vector3(8.1,.57,4.96),wood*.83)
 else:
  var start=c.vertices.size()
  preload("res://house_rooms.gd").exterior(c,walls)
  for j in range(start,c.vertices.size()):c.vertices[j].y+=.245
 for k in [-3.94,-1.53,1.53,3.94]:
  var a=Vector3(k,.54,2.91)
  c.box(a+U*1.27,Vector3(.14,2.58,.14),wood)
  for h in [.13,2.42]:c.box(a+U*h,Vector3(.26,.27,.26),CREAM)
 for side in [-1.,1.]:
  for u in [-1.5,.62]:
   _window(Vector3(4.05*side,1.94,u),side*PI*.5,wood)
  if shop:_window(Vector3(2.66*side,1.92,-3.03),PI,wood)
 if shop:
  c.box(Vector3(0,1.66,1.95),Vector3(7.33,2.2,.12),INK*.43)
  for side in [-1.,1.]:
   for i0 in 6:
    c.box(Vector3(side*(3.75-i0*.158),1.66,2.04),Vector3(.144,2.16,.15),wood)
   c.box(Vector3(side*1.45,1.1,2.41),Vector3(2.65,1.08,.71),TIMBER)
   c.box(Vector3(side*1.45,1.65,2.41),Vector3(2.76,.09,.78),CREAM)
   for k in 7:
    for row in 2:
     var fruit=Vector3(side*(.41+k*.35),1.81+row*.16,2.63-row*.2)
     c.egg(fruit,Vector3(.17,.141,.15),[YELLOW,MOSS,RED][(k+row)%3],6,4)
  c.box(Vector3(0,2.85,3.55),Vector3(5.05,.76,.12),TEAL*.82)
  for y in [2.53,3.17]:c.box(Vector3(0,y,3.619),Vector3(4.99,.029,.03),YELLOW)
 else:
  for s in [-1.,1.]:
   c.box(Vector3(2.71*s,.77,2.99),Vector3(2.45,.38,.31),walls)
 if tall:
  c.box(U*3.15,Vector3(8.85,.27,6.75),wood)
  c.box(U*4.51,Vector3(7.9,2.63,5.48),walls)
  for s in [-1.,1.]:
   for x in [-2.44,0.,2.44]:_window(Vector3(x,4.53,2.75*s),0. if s>0 else PI,wood)
   for z in [-1.39,1.39]:_window(Vector3(3.96*s,4.53,z),PI*.5*s,wood)
 _roof(6. if tall else 3.34,4.77,3.65,roof)
 _save(i,world.plaster)
func _window(at,angle,wood):
 var turn=Basis(U,angle)
 c.box(at,Vector3(1.51,1.36,.12),wood,turn)
 c.box(at+turn.z*.08,Vector3(1.28,1.13,.045),Color("191d20"),turn)
 for k in 6:
  c.box(at+turn.z*.111+turn.x*(k*.218-.545),Vector3(.042,1.133,.042),wood,turn)
 for s in [-1.,1.]:c.box(at+U*s*.67+turn.z*.077,Vector3(1.74,.111,.21),wood,turn)
func _palm():
 var top=U*11.2+X*1.28
 for i in 12:
  var t=i/12.
  var a=top*t+X*(sin(t*PI)*.67)
  var b=top*(t+1./12.)+X*(sin((t+1./12.)*PI)*.67)
  if i==0:a.y-=.64
  c.rod(a,b,.241-t*.107,Color("77644b")*randf_in(.8,1.15),.223-t*.107,6)
 for i in 13:
  var f=Vector3(sin(i*2.4),0,cos(i*2.4))
  var length=randf_in(3.85,5.04)
  var drop=randf_in(1.47,4.29)
  var a=top
  for j in 7:
   var t=(j+1)/7.
   var b=top+f*length*t+U*(sin(t*PI*.72)*1.84-drop*t*t)
   var w=sin(t*PI)*.67+.12
   for s in [-1.,1.]:
    var tip=f.cross(U)*s*w+f*.37-U*w*.72
    var col=Color("5e852f")*randf_in(.69,1.08)
    var mid=a.lerp(b,.49)
    c.face(a,mid,mid+tip*.91-f*.17,a+tip,col)
    c.face(mid,b,b+tip*.76-f*.14,mid+tip,col*.81)
   a=b
 for i in 4:c.egg(top+Vector3(sin(1.6*i)*.26,-.22,cos(1.6*i)*.26),Vector3(.16,.23,.16),Color("9b9f37"),5,3)
 _save("palm",world.arbor_shader)
func _jackfruit():
 c.rod(-U*.58,U*4.4,.39,TIMBER,.18,7)
 for i in 9:
  var center=Vector3(sin(2.4*i)*2.,randf_in(4.8,7.7),cos(2.4*i)*2.)
  c.rod(U*2.6,center,.16,TIMBER,.07,5)
  var away=Woods.ray(PI*.5-2.4*i)
  Woods.spray(c,center+away*1.43-U*1.28,PI*.5-2.4*i,.97,Color("587f39"))
  c.egg(center,Vector3(2.42,2.08,2.55),Color("426d34")*randf_in(.77,1.23),7,4)
 c.egg(U*7.22,Vector3(2.88,2.36,2.71),Color("5f803d"),7,4)
 for i in 4:c.egg(Vector3(.25*sin(i*2.4),2.22+i*.37,.25*cos(i*2.4)),Vector3(.23,.37,.23),Color("969235"),6,4)
 _save("tree",world.arbor_shader)
func _banana():
 c.rod(-U*.4,U*2.22,.21,Color("7d8445"),.11,6)
 for i in 8:
  var f=Vector3(sin(i*2.4),0,cos(i*2.4))
  var a=U*2.22
  var length=randf_in(1.4,2.25)
  var drop=randf_in(.58,2.24)
  for k in 5:
   var t=(k+1)/5.
   var b=U*(2.22+sin(t*PI*.76)*1.54-drop*t*t)+f*t*length
   for s in [-1.,1.]:
    var offset=f.cross(U)*s*(sin(t*PI)*.39+.043)-U*.12
    c.face(a,b,b+offset*.74,a+offset+f*.1,Color("87a038")*randf_in(.8,1.25))
   a=b
 _save("banana",world.arbor_shader)
func _verge():
 for j in 16:
  var base=Vector3(randf_in(-.68,.68),-.124,randf_in(-.39,.39))
  var tip=base+Vector3(randf_in(-.21,.21),randf_in(.37,.91),randf_in(-.21,.21))
  c.face(base-X*.049,base+X*.051,tip,tip,Color("78953a")*randf_in(.72,1.3))
 _save("grass",world.grass_shader)
func _pole():
 c.rod(-U*.48,U*7.7,.102,STONE,.068,7)
 c.box(U*7.07,Vector3(1.51,.1,.13),TIMBER)
 for k in [-.66,0.,.66]:
  var p=U*7.07+X*k
  c.rod(p,p+U*.27,.026,TIMBER,-1,5)
  c.rod(p+U*.14,p+U*.23,.062,MILK,-1,6)
 _save("pole")
func _marker():
 for k in [-.98,.98]:
  c.box(X*k+U*.8,Vector3(.079,2.58,.073),INK)
 c.box(U*1.92,Vector3(2.55,.966,.16),MILK)
 c.box(U*1.92,Vector3(2.454,.889,.181),Color("0e5149"))
 _save("board")

const Names=preload("res://places.gd")
func _hamlets():
 for row in 5:
  for col in 5:
   if [col,row] in CENTRES:continue
   var entry=[Names.name_at(col,row),world.junction(col,row)]
   _approach(entry,[col,row],Names.MALAYALAM[row][col],true)

func _approach(district,lanes,letters,small=false):
 var centre=district[1]
 for across in [false,true]:
  var lane=lanes[int(across)]
  var t=centre.x if across else centre.y
  for direction in [-1.,1.]:
   for spacing in ([56.,74.,98.,41.] if small else [49.]):
    var pt=_lane(across,lane,t+direction*spacing,direction*(8.67 if across else -8.67))
    if not _available(pt.x,pt.y,1.4,1.4):continue
    var anchor=_base(pt.x,pt.y)
    var angle=direction*PI*.5 if across else (0. if direction>0 else PI)
    var front=Basis(U,angle).z
    _place("board",anchor,angle)
    _label(anchor+U*2.10+front*.101,letters,angle,.0074,MILK,true)
    var caption=_label(anchor+U*1.738+front*.101,district[0].to_upper(),angle,.00475)
    caption.set_meta("village",district[0])
    _reserve(pt.x,pt.y,1.38,1.38)
    for side in [-.98,.98]:
     var post=anchor+Basis(U,angle).x*side
     world.solid(post.x,post.z,.103,.103,2.48,anchor.y-.17)
    break

func _district(index):
 var district=world.districts[index]
 var centre=district[1]
 _approach(district,CENTRES[index],LETTERS[index])
 # An elevated landmark breaks the skyline as each junction comes into view.
 var sites=[]
 for a in [-1.,1.]:
  for b in [-1.,1.]:sites.append(centre+Vector2(24.*a,24.*b))
 for attempt in 4:
  var p=sites[(attempt+index)%4]
  if not _available(p.x,p.y,6.2,6.2):continue
  _landmark(index,_base(p.x,p.y),0. if p.y<centre.y else PI)
  break
 # Market spine, then scattered houses along the feeder road. Keep storefronts
 # facing their own side of the lane and the corner sight lines open.
 for across in [true,false]:
  var r=CENTRES[index][int(across)]
  var t=centre.x if across else centre.y
  for side in [-1.,1.]:
   for j in [-4,-3,-2,-1,1,2,3,4]:
    if abs(j)>1 and rng.randf()>(.81 if across else .58):continue
    var pt=_lane(across,r,t+sign(j)*(15.+(abs(j)-1)*12.3)+randf_in(-.72,.72),side*randf_in(12.35,14.55))
    var kind=rng.randi_range(0,1)
    var label=""
    if abs(j)==1:
     if across and j*side>0:
      kind=2
      label=SHOPS[index] if j<0 else ["പലചരക്കുകട","ചായയും പലഹാരവും","സൈക്കിൾ വർക്സ്","ബേക്കറി","മരുന്നുകട","ചായക്കട","സ്റ്റേഷനറി"][index-1]
     elif index in [1,2,6,7]:kind=3
    _site(pt,across,side,kind,label)
 # Short strings of bunting run alongside shops, clear of the carriageway.
 var r=CENTRES[index][1]
 var p=_lane(true,r,centre.x-31.,-7.23)
 var a=_base(p.x,p.y)
 p=_lane(true,r,centre.x-13.,-7.23)
 var b=_base(p.x,p.y)
 if _available(a.x,a.z,.3,.3) and _available(b.x,b.z,.3,.3):
  for pole in [a,b]:
   _reserve(pole.x,pole.z,.26,.26)
   world.solid(pole.x,pole.z,.103,.103,3.55,pole.y-.09)
   c.rod(pole-U*.4,pole+U*3.49,.055,TIMBER,.035,5)
  var v=a+U*3.4
  for i in 24:
   var f=(i+1)/24.
   var q=a.lerp(b,f)+U*(3.4-sin(f*PI)*.64)
   var tip=(q+v)*.5-U*.46
   c.face(v,q,tip,tip,[TEAL,RED,YELLOW,MILK][i%4])
   c.rod(v,q,.012,TIMBER,-1,3)
   v=q
  c.flush(root).visibility_range_end=138.

# A house and its yard are one reservation. Keep the sampled frontage where
# possible. On a bend try a tighter boundary, then step back from the road
# or slide along it a little. No extra random draws alter the district seed.
func _house_lot(pt,across,face):
 var right=Vector2(face.z,-face.x)
 var back=-Vector2(face.x,face.z)
 for offset in [Vector2.ZERO,Vector2(.7,0),Vector2(-.7,0),
    Vector2(0,1.),Vector2(0,2.),Vector2(1.5,0),Vector2(-1.5,0),
    Vector2(1.5,1.5),Vector2(-1.5,1.5),Vector2(0,3.),Vector2(2.5,0),Vector2(-2.5,0),
    Vector2(0,-.7),Vector2(.7,-.7),Vector2(-.7,-.7),
    Vector2(0,-1.35),Vector2(1.15,-1.35),Vector2(-1.15,-1.35)]:
  var p=pt+right*offset.x+back*offset.y
  for size in [Vector2(5.58,5.185),Vector2(5.14,4.76),Vector2(4.80,4.38)]:
   var extents=(size if across else Vector2(size.y,size.x))+Vector2(.235,.235)
   if not _available(p.x,p.y,extents.x,extents.y,5.6):continue
   var entry=p-back*(size.y+.61)
   if not _available(entry.x,entry.y,.91,.91,4.05):continue
   return [p,size.x,size.y]
 return []

func _site(pt,across,side,kind,label=""):
 var original=pt
 var width=4.89 if across else 3.76
 var depth=3.76 if across else 4.89
 if not _available(pt.x,pt.y,width,depth):return
 var a=_base(pt.x,pt.y)
 var low=a.y
 var high=a.y
 for x in [-width,width]:
  for z in [-depth,depth]:
   var h=world.height_at(pt.x+x,pt.y+z)
   high=maxf(high,h)
   low=minf(low,h)
 if high-low>1.46:return
 a.y=maxf(a.y,high-.32)
 var angle=(0. if side<0 else PI) if across else (-side*PI*.5)
 var seed0=absi(roundi(pt.x*13.57)+roundi(pt.y*8.61))
 var is_hut=kind<2 and seed0%5==1 and high-low<.79
 var face0=Basis(U,angle).z.round()
 var style=(1+seed0%2) if is_hut else (3 if kind==3 else seed0%4)
 var lot_w=5.58 if not is_hut else 4.89
 var lot_d=5.185 if not is_hut else 4.66
 var compact=false
 if kind!=2 and not is_hut:
  compact=not _available(pt.x,pt.y,(lot_w if across else lot_d)+.235,(lot_d if across else lot_w)+.235,5.6,false)
  var lot=_house_lot(pt,across,face0)
  if lot.is_empty():return
  lot_w=lot[1]
  lot_d=lot[2]
  if pt!=lot[0]:
   pt=lot[0]
   a=_base(pt.x,pt.y)
   high=a.y
   low=a.y
   for x in [-width,width]:
    for z in [-depth,depth]:
     var h=world.height_at(pt.x+x,pt.y+z)
     high=maxf(high,h)
     low=minf(low,h)
   if high-low>1.46:return
   a.y=maxf(a.y,high-.32)
 var entry=yard.ground(a+face0*4.11)
 var lot_x=lot_w if across else lot_d
 var lot_z=lot_d if across else lot_w
 var reserve_x=width
 var reserve_z=depth
 if kind!=2 and (not is_hut or _available(pt.x,pt.y,lot_x+.235,lot_z+.235,5.6)):
  entry=yard.compound(a,angle,style,lot_w,lot_d,lot_d)
  if compact:
   _extra_yard(entry.x,entry.z,.91,.91)
   _extra_yard(pt.x,pt.y,lot_x+.235,lot_z+.235)
  else:
   _reserve(entry.x,entry.z,.91,.91)
   reserve_x=lot_x+.235
   reserve_z=lot_z+.235
 if is_hut:
  yard.hut(a,angle,seed0%3)
 else:
  _place(kind,a,angle)
 yard.add_frontage(a,angle,"hut" if is_hut else ("shop" if kind==2 else "house"),entry)
 var direction=Vector2(face0.x,face0.z)
 world.frontages.back().walk=_footpath(pt+direction*3.3,Vector2(entry.x,entry.z),direction)
 if kind==2:
  world.frontages.back().caption=label
  var face=Basis(U,angle).z
  _label(a+face*3.65+U*2.84,label,angle,.00825,MILK,true,5.52)
 _reserve(original.x,original.y,reserve_x,reserve_z)
 if is_hut:return
 # Keep the shop shell solid. Homes have a plinth and a real entrance.
 world.solid(a.x,a.z,8.45 if across else 6.39,6.39 if across else 8.45,5.34 if kind==2 else 1.725,a.y-1.14)
 # Legacy players may have saved where the shifted plinth now stands.
 if pt!=original:world.plot_blockers.append(world.walls.get_child(-1))
 if kind!=2:_entrance(world.frontages.back(),angle,lot_d)

func _entrance(f,angle,depth):
 f.regional=true
 var front=f.forward
 var right=U.cross(front)
 var top=f.center+U*.585
 var edge=top+front*3.195
 var run=minf(depth-.1,4.85)-3.195
 var foot=edge+front*run
 foot.y=world.tyre_height(foot.x,foot.z)
 var rise=top.y-foot.y
 var count=clampi(roundi(rise/.158),3,7)
 for i in count:
  var t=(i+.5)/count
  var point=foot.lerp(edge,t)
  var scale=right.abs()+front.abs()*(run/count)+U*(rise*t+.41)
  _place("veranda step",point,angle,scale)
 world.register_porch(f,top.y,run,rise)
 # One static collision mesh for the ramp and four posts keeps them out
 # of the vehicle obstacle grid, which already includes the entire plinth.
 var lip=right*1.02
 var faces=PackedVector3Array([foot-lip,edge+lip,foot+lip,foot-lip,edge-lip,edge+lip])
 for x in [-3.94,-1.53,1.53,3.94]:
  var base=top+right*x+front*2.91
  var up=U*2.52
  var corners=[base-X*.094-Z*.094,base+X*.094-Z*.094,base+X*.094+Z*.094,base-X*.094+Z*.094]
  for i in 4:
   var a=corners[i]
   var b=corners[(i+1)%4]
   faces.append_array(PackedVector3Array([a,b,b+up,a,b+up,a+up]))
 world.col_mesh(faces)

func _landmark(i,a,angle):
 var hue=[MILK,Color("ccb595"),YELLOW,TEAL,RED,CREAM,MILK,Color("dfc6a1")][i]
 if i in [1,6,7]:
  # The parish bell tower, clock tower and hill signal tower share a masonry base.
  c.box(U*3.,Vector3(3.93,8.6,3.93),hue)
  for side in range(4):
   var face=Basis(U,side*PI*.5)
   for j in [-1.,1.]:
    c.box(face.z*1.99+face.x*j*1.7+U*3.7,Vector3(.29,7.38,.16),MILK,face)
    _window(face.z*1.98+U*(3.7+j*1.77),side*PI*.5,TIMBER)
   if i==7:
    var centre=face.z*1.79+U*9.24
    c.rod(centre,centre+face.z*.2,1.17,MILK,-1,24)
    for h in range(12):
     var vector=face.x*sin(h*PI/6.)+U*cos(h*PI/6.)
     c.rod(centre+vector+face.z*.22,centre+.84*vector+face.z*.22,.037,INK,-1,4)
    c.rod(centre+face.z*.21,centre+face.z*.42,.069,TIMBER)
   if i==1:
    c.box(face.z*1.83+U*9.,Vector3(3.28,1.28,.09),INK,face)
    for s in 6:c.box(face.z*1.91+face.x*(s*.52-1.3)+U*9.,Vector3(.1,1.41,.09),TIMBER,face)
  for y in [.35,7.41,7.9,10.66]:c.box(U*y,Vector3(4.51,.27,4.51),TIMBER if y>7.8 else RED)
  if i==6:
   for x in [-1.56,1.56]:
    for z in [-1.56,1.56]:c.box(Vector3(x,9.24,z),Vector3(.39,2.73,.39),MILK)
   c.rod(U*8.67,U*9.78,.78,YELLOW,.31,13)
   c.rod(U*9.5,U*10.66,.12,TIMBER)
   c.box(U*14.64,Vector3(.14,2.41,.14),MILK)
   c.box(U*15.05,Vector3(1.33,.13,.14),MILK)
   c.rod(U*10.64,U*13.7,3.04,TILE,.14,8)
  else:
   c.box(U*9.14,Vector3(3.52,2.96,3.52),hue)
   _roof(10.95,2.65,2.65,TILE)
  world.solid(a.x,a.z,4.,4.,13.,a.y-1.5)
 elif i in [4,5]:
  if i==4:
   # Twin limewashed grain silos, masonry chimney and a corrugated roof mill.
   c.box(U*1.5,Vector3(8.,5.,6.),CREAM)
   _roof(4.2,4.75,3.67,TILE*.79)
   c.rod(Vector3(-3,-.54,0),Vector3(-3,13,0),.71,RED,.46,12)
   for k in 5:c.rod(Vector3(-3,10+k*.65,0),Vector3(-3,10.17+k*.65,0),.566,MILK,-1,12)
   for x in [0.,2.44]:
    c.rod(Vector3(x,3.34,0.),Vector3(x,7.84,0.),1.14,MILK,-1,12)
    c.rod(Vector3(x,7.84,0.),Vector3(x,8.68,0.),1.18,TEAL,.07,12)
    for j in 5:c.rod(Vector3(x,5.56+j*.51,0.),Vector3(x,5.64+j*.51,0.),1.17,STONE,-1,12)
   for s in [-1.,1.]:
    c.box(Vector3(s*1.5,1.55,3.05),Vector3(2.51,3.,.22),TEAL)
    for j in 16:c.box(Vector3(s*1.5,.29+j*.155,3.2),Vector3(2.43,.05,.083),TEAL*.77)
   world.solid(a.x,a.z,8.,6.42,7.,a.y-1.4)
  else:
   # Estate water tank supported by crossed trestles.
   for side in range(4):
    var face=Basis(U,side*PI*.5)
    var corner=(face.z+face.x)*1.48
    c.box(corner+U*3.83,Vector3(.33,10.42,.33),STONE)
    for k in 3:
     var q=face.z*1.48+U*(k*2.93+.29)
     for sign0 in [-1.,1.]:
      c.rod(q+face.x*1.43*sign0,q-face.x*1.43*sign0+U*2.89,.078,CREAM,-1,5)
    var post=a+Basis(U,angle)*corner
    world.solid(post.x,post.z,.37,.37,9.84,a.y-1.)
   c.rod(U*8.56,U*9.61,2.53,STONE,3.48,20)
   c.rod(U*9.61,U*12.7,3.48,hue,-1,20)
   for y in [9.68,11.89,12.67]:c.rod(U*y,U*(y+.16),3.62,TEAL,-1,20)
   c.rod(U*12.8,U*13.35,3.58,STONE,1.34,20)
 else:
  # Coir yard or a covered market. Keep the space between stalls navigable.
  _roof(3.6,5.57,4.36,TILE)
  for x in [-4.84,4.84]:
   for z in [-3.77,0.,3.77]:
    var start=Vector3(x,-1.,z)
    c.rod(start,start+U*4.43,.12,TIMBER,-1,6)
    var post=a+Basis(U,angle)*start
    world.solid(post.x,post.z,.27,.27,4.57,a.y-1.05)
   var bench=Vector3(x*.68,.33,0.)
   c.box(bench-U*.39,Vector3(1.57,1.91,6.7),TIMBER)
   for row in 7:
    var at=bench+Z*(row-3)*.881+U*.57
    if i==2:
     c.box(at+U*.22,Vector3(1.34,.43,.77),Color("b38a5c"))
     for k in 6:
      var pt=at+Vector3((k%3-1)*.38,.51,k/3*.36-.18)
      c.egg(pt,Vector3(.194,.24,.188),[YELLOW,RED,MOSS][row%3],6,4)
    else:
     for k in 6:c.rod(at+U*(.31+k*.092)-X*.17,at+U*(.31+k*.092)+X*.17,.43,Color("b47940")*randf_in(.69,1.26),-1,10)
   var stall=a+Basis(U,angle)*bench
   world.solid(stall.x,stall.z,1.6,6.74,2.72,a.y-.94)
 _reserve(a.x,a.z,6.,6.)
 var model=c.flush(root,a,angle)
 model.material_override=world.plaster
 model.visibility_range_end=324.
 if i==7:
  var hands=Craft.new()
  for side in 4:
   var pivot=Node3D.new()
   model.add_child(pivot)
   pivot.rotation.y=side*PI*.5
   var origin=U*9.24+Z*1.79
   hands.rod(-U*.11,U*.59,.056,INK,.038,7)
   var hour=hands.flush(pivot,origin+Z*.268)
   hands.rod(-U*.11,U*.78,.043,INK,.028,7)
   var minute=hands.flush(pivot,origin+Z*.364)
   hour.visibility_range_end=324.
   minute.visibility_range_end=324.
   world.village_clock.bind_face(hour,minute,Z,"tower")

func _plant(pt,kind,scale=1.):
 var wide=.63*scale if kind=="banana" else 1.42*scale
 if not _available(pt.x,pt.y,wide,wide,6.3,false):return
 var angle=randf_in(-PI,PI)
 if _in_yard(pt.x,pt.y,wide,wide):return
 var a=_base(pt.x,pt.y)
 var size={"palm":.48,"tree":.81,"banana":.36}[kind]*scale
 if kind=="tree":world.wind_trees.append(a+U*4.7*scale)
 _reserve(a.x,a.z,wide,wide)
 _place(kind,a,angle,scale)
 orchards[kind].append(pt)
 if kind=="banana":world.plantains.add(a+U*2.22*scale,angle,scale)
 world.solid(a.x,a.z,size,size,4.*scale,a.y-.48)

func _corridor(across,r):
 var span=864 if across else 926
 var last=null
 for j in range(-span,span,36):
  var pt=_lane(across,r,j,7.37)
  if not _available(pt.x,pt.y,.33,.33):
   last=null
   continue
  var pole=_base(pt.x,pt.y)
  _place("pole",pole,PI*.5 if across else 0.)
  _reserve(pt.x,pt.y,.36,.36)
  world.solid(pole.x,pole.z,.22,.22,7.87,pole.y-.27)
  if last!=null:
   var arm=Z if across else X
   _wires(last,pole,arm)
   if power_lines.is_empty() or power_lines.back()[0]!=last+U*7.33:power_lines.append([last+U*7.33,arm])
   power_lines.append([pole+U*7.33,arm])
  last=pole
  if c.vertices.size()>1390:c.flush(root).visibility_range_end=258.
 if not c.vertices.is_empty():c.flush(root).visibility_range_end=258.
 for k in range(-span,span,111):
  var side=1. if rng.randf()<.5 else -1.
  var site=_lane(across,r,k+randf_in(-28.,28.),randf_in(13.12,21.22)*side)
  if rng.randf()>.36:_site(site,across,side,rng.randi_range(0,1))
 for k in range(-span,span,12):
  var dir=1. if rng.randf()<.5 else -1.
  var place=_lane(across,r,k+randf_in(-4.,4.),randf_in(8.5,22.6)*dir)
  var choice=rng.randf()
  var kind="palm" if choice<.59 else ("tree" if choice<.83 else "banana")
  _plant(place,kind,randf_in(.74,1.27))
  if kind=="banana" or rng.randf()<.23:
   var offset=Vector2(randf_in(-5.,5.),randf_in(-5.,5.))
   _plant(place+offset,kind,randf_in(.64,1.17))
 for k in range(-span,span,3):
  var side=1. if rng.randf()<.5 else -1.
  var pt=_lane(across,r,k+randf_in(-1.43,1.43),randf_in(6.43,8.66)*side)
  if _available(pt.x,pt.y,.02,.02,6.3,false):
   var angle=randf_in(0.,PI)
   var scale=randf_in(.65,1.36)
   if not _in_yard(pt.x,pt.y,.02,.02):_place("grass",_base(pt.x,pt.y),angle,scale)

func _wires(a,b,direction):
 for offset in [-.66,0.,.66]:
  var last=a+U*7.33+direction*offset
  for j in 5:
   var t=(j+1)/5.
   var q=a.lerp(b,t)+U*(7.33-1.22*sin(PI*t))+direction*offset
   c.face(last-U*.015,last+U*.015,q+U*.015,q-U*.015,INK)
   last=q
# Preserve the village housing stock when the wider floodplain displaces
# a plot. Try free stretches of existing roads before planting the groves.
func _resettle_houses():
 var remaining=191
 for f in world.frontages:
  if f.kind=="house":remaining-=1
 for i in 120:
  if remaining<=0:return
  var across=i%2==0
  var side=-1. if i%4<2 else 1.
  var site=_lane(across,i%5,-810.+fposmod(i*227.,1620.),side*16.)
  var previous=world.frontages.size()
  _site(site,across,side,0)
  if world.frontages.size()>previous and world.frontages.back().kind=="house":remaining-=1

func _groves():
 # Tree groups grow away from roads too. The western plain favours coconut
 # groves. In the eastern foothills jackfruit and plantain are more common.
 for i in 604:
  var pt=Vector2(randf_in(-867.,867.),randf_in(-917.,917.))
  var kind="palm" if rng.randf()<(.72 if pt.x<0 else .33) else "tree"
  for j in 3:_plant(pt+Vector2(randf_in(-15.,15.),randf_in(-15.,15.)),kind,randf_in(.7,1.36))
 # Small cultivated strips follow the land contours rather than a floating
 # rectangular plane. No rigid collider for soft paddy and meadow grasses.
 for i in 74:
  var across=i%2==0
  var r=rng.randi_range(0,4)
  var t=randf_in(-828.,828.)
  var base=_lane(across,r,t,(-1. if i%4<2 else 1.)*randf_in(30.,52.))
  if not _available(base.x,base.y,13.7,8.8):continue
  _reserve(base.x,base.y,13.7,8.8)
  for row in 8:
   for col in 17:
    var x=base.x+(col-8)*1.47+randf_in(-.054,.054)
    var z=base.y+(row-3.5)*1.67
    _place("grass",_base(x,z),0.,1.36)

func _understory():
 Woods.understory(c)
 _save("fern",world.arbor_shader)
 # The seed is local to scenery. Footpaths, lots and signs are already fixed.
 for i in 2050:
  var t=randf_in(-820.,820.)
  var v=_lane(i%2==0,rng.randi_range(0,4),t,randf_in(7.9,18.4)*(1 if i%4<2 else -1))
  if not _available(v.x,v.y,1.7,1.7,5.4):continue
  for j in 3:
   var x=v.x+randf_in(-1.04,1.04)
   var z=v.y+randf_in(-1.04,1.04)
   _place("fern",_base(x,z),j*1.87,randf_in(.58,1.43))
 for i in 450:
  var x=randf_in(-39.,56.)
  var z=randf_in(-51.,48.)
  if world.in_field(x,z) or world.in_turnout(x,z) or world.road_distance(x,z)<5.32:continue
  if x>4. and x<37. and z> -9. and z<24.:continue
  if x<0 and minf(absf(z-5),minf(absf(z-23),absf(z+36)))<3.5:continue
  if world.near_building(x,z,3.1) or world.bank_clearance(x,z,1.,1.)<2.7:continue
  var clear=true
  for hut in world.hut_sites:
   if absf(x-hut.center.x)<hut.half.x+1.6 and absf(z-hut.center.z)<hut.half.z+1.6:
    clear=false
    break
  if clear and not yard.on_lane(x,z,1.35):_place("fern",_base(x,z),i*1.85,randf_in(.52,1.17))

# A single mask follows the same terrain triangles as the grass, without
# floating path meshes or an extra draw call per gate.
func _walkways():
 path_mask=Image.create(2048,2048,false,Image.FORMAT_L8)
 path_mask.fill(Color.BLACK)
 for lot in world.frontages:
  var front=Vector2(lot.forward.x,lot.forward.z)
  var origin=Vector2(lot.center.x,lot.center.z)
  var gate=Vector2(lot.entry.x,lot.entry.z)
  var start=origin+front*3.3
  if yard.LANES.has(origin):
   var walk=PackedVector2Array([gate])
   for bend in yard.LANES[origin]:walk.append(bend)
   _trail(start,gate)
   for i in range(1,walk.size()):_trail(walk[i-1],walk[i])
   lot.walk=walk
  else:
   lot.walk=_footpath(start,gate,front)
 for site in world.VILLAGE_PLAN:
  if site.size()<5 or site[4]=="HOME":continue
  var frame=Basis(U,site[2]*PI*.5)
  var door=frame*Vector3(2.81 if site[4] in ["STORES","CHAYA"] else 0.,0,3.45)
  var start=Vector2(site[0]+door.x,site[1]+door.z)
  var front=Vector2(frame.z.x,frame.z.z).round()
  _footpath(start,start+front,front)


# Sample the centre line instead of filling a diagonal path's bounding box.
func _trail(a,b):
 var count=maxi(1,ceili(a.distance_to(b)*2.))
 for j in count+1:
  var p=a.lerp(b,float(j)/count)
  path_mask.fill_rect(Rect2i(Vector2i(p.round())+Vector2i(1023,1023),Vector2i(2,2)),Color.WHITE)
  if j%4==0:_reserve(p.x,p.y,1.65,1.65)

func _footpath(start,gate,front):
 var end=gate
 for step in 36:
  if world.road_distance(end.x,end.y)<3.6:break
  var next=end+front*.65
  if world.bank_clearance(next.x,next.y,.65,.65)<.4:break
  if world.road_distance(next.x,next.y)>world.road_distance(end.x,end.y)+.12:break
  if absf(world.height_at(next.x,next.y)-world.height_at(end.x,end.y))>.38:break
  end=next
 var mid=(gate+end)*.5
 var half=(gate-end).abs()*.5+Vector2.ONE
 _extra_yard(mid.x,mid.y,half.x,half.y)
 var a=(start+Vector2.ONE*1024.).floor()
 var b=(end+Vector2.ONE*1024.).floor()
 path_mask.fill_rect(Rect2i(a.min(b)-Vector2.ONE,(a-b).abs()+Vector2.ONE*2.),Color.WHITE)
 return PackedVector2Array([gate,end])

func _shade_lanes():
 # Staggered clusters leave gaps for views across the paddy.
 rng.seed=198909
 for across in [true,false]:
  for r in 5:
   for t in range(-854,855,29):
    var side=rng.randf_range(-1.,1.)
    var base=_lane(across,r,t+randf_in(-10.,10.),signf(side)*randf_in(12.,32.))
    for j in 4:
     var pt=base+Vector2(randf_in(-9.,9.),randf_in(-8.,8.))
     _plant(pt,["palm","palm","tree","banana"][j],randf_in(.79,1.23))
