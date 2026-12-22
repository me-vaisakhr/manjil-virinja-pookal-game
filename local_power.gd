extends RefCounted
# Cross-arms and the paired service wires share the same surveyed endpoints.
# Bake into static scenery once. No per-house nodes, lights or physics ticks.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const CABLE=Color("241d1c")
const IRON=Color("4b4540")
const GLAZE=Color("d4ded0")
const TEAK=Color("734327")

var poles=[]
var perches=[]
var c=Craft.new()

func _wire(mesh,a,b,sag):
 # Collect exact midpoints on one outside conductor of each span.
 # Ignore short household drops and preserve the actual mesh sag.
 if mesh==c and a.distance_to(b)>6. and absf(a.y-b.y)<2.:
  var mid=a.lerp(b,.5)-U*sag
  if perches.is_empty() or perches.back().point.distance_to(mid)>2.:
   perches.append({"point":mid,"yaw":atan2(b.z-a.z,a.x-b.x)})
 var here=a
 # Two crossing strips keep the wire visible both from below and side-on.
 var lateral=(b-a).cross(U).normalized()*.013
 for i in range(1,7):
  var t=i/6.
  var next=a.lerp(b,t)-U*(4.*sag*t*(1.-t))
  mesh.face(here-U*.013,here+U*.013,next+U*.013,next-U*.013,CABLE)
  mesh.face(here-lateral,here+lateral,next+lateral,next-lateral,CABLE)
  here=next

func _insulator(mesh,tip):
 mesh.rod(tip-U*.22,tip,.023,IRON,-1,5)
 mesh.rod(tip-U*.17,tip-U*.045,.065,GLAZE,.047,6)
 mesh.rod(tip-U*.054,tip-U*.019,.067,GLAZE,.049,6)

func _pole(g,x,z,axis,height=7.25):
 var foot=Vector3(x,g.height_at(x,z),z)
 var top=foot+U*height
 c.rod(foot-U*.19,top,.129,Color("887d68"),.079,7)
 g.solid(x,z,.24,.24,height,foot.y)
 g.walls.get_child(-1).set_meta("property","Electric pole")
 c.box(top-U*.18,axis*1.51+U*.092+axis.cross(U).abs()*.12,IRON)
 for side in [-1.,1.]:
  c.rod(top-U*.63,top+axis*.52*side-U*.18,.022,IRON,-1,4)
 for offset in [-.66,0.,.66]:_insulator(c,top+axis*offset)
 poles.append([top,axis])
 return poles.back()

func _branch(g,start,points,axis):
 var previous=start
 for p in points:
  var next=_pole(g,p.x,p.y,axis)
  for offset in [-.66,0.,.66]:
   _wire(c,previous[0]+previous[1]*offset,next[0]+next[1]*offset,previous[0].distance_to(next[0])*.035)
  previous=next
 return previous

func network(g):
 var trunk=[]
 for z in [-44,-30,-17,-3,11,25]:
  var x=g.road(z)-(4.75 if z==-44 else 3.95)
  var at=_pole(g,x,z,X,6.22)
  if trunk:
   for offset in [-.66,0.,.66]:
    _wire(c,trunk.back()[0]+X*offset,at[0]+X*offset,.58)
  trunk.append(at)
 _branch(g,trunk[2],[Vector2(-14,-15.4),Vector2(-29,-16.5),Vector2(-48,-16.5),Vector2(-65,-16.5)],Z)
 var bridge=_branch(g,trunk[2],[Vector2(7,-15.5),Vector2(14.8,-17.5)],Z)
 var east=_branch(g,bridge,[Vector2(41.9,-16.3)],Z)
 _branch(g,bridge,[Vector2(14,-29)],X)
 var post=_branch(g,east,[Vector2(56,-16.3)],Z)
 _branch(g,post,[Vector2(51,-37)],X)
 var landing=_branch(g,east,[Vector2(41.9,-4),Vector2(41.9,8.6),Vector2(41.5,25.5)],X)
 _branch(g,landing,[Vector2(52,21.25)],Z)
 _branch(g,trunk[4],[Vector2(-17,5),Vector2(-17.5,26)],X)
 _branch(g,trunk[5],[Vector2(8,25)],Z)
 var net=c.flush(g)
 net.name="Kadavu electricity lines"
 net.visibility_range_end=199.
 net.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A Bakelite meter and a fuse on a varnished board, with conduit following
# the post to a pair of porcelain bobbins just beyond the drip edge.
func _board(mesh,post,frame,out,height):
 var front=frame.z
 var panel=post+U*1.76+front*.117
 mesh.box(panel,Vector3(.35,.52,.051),TEAK,frame)
 mesh.box(panel+front*.078+U*.047,Vector3(.24,.294,.122),CABLE,frame)
 mesh.box(panel+front*.14+U*.076,Vector3(.185,.091,.012),GLAZE,frame)
 for digit in 5:
  mesh.box(panel+front*.149+U*.078+frame.x*(digit-2)*.029,Vector3(.015,.034,.012),IRON,frame)
 mesh.box(panel+front*.066-U*.175,Vector3(.118,.065,.096),GLAZE,frame)
 var joint=post+front*.116+U*(height-.345)
 var rack=post+front*out+U*height
 mesh.rod(panel+U*.224,joint,.021,IRON,-1,5)
 mesh.rod(joint,joint+front*(out-.116),.021,IRON,-1,5)
 mesh.rod(joint+front*(out-.116),rack-U*.175,.026,IRON,-1,5)
 mesh.box(rack-U*.18,Vector3(.37,.054,.067),IRON,frame)
 for side in [-1.,1.]:
  _insulator(mesh,rack+frame.x*side*.115)
 return rack

func _source(at,frame,grid):
 var best=null
 var cost=INF
 for pole in grid:
  var d=pole[0]-at
  if d.length_squared()>2500.:continue
  var ahead=d.dot(frame.z)
  if ahead<4.25:continue
  var score=d.length_squared()+absf(d.dot(frame.x))*5.
  if score<cost:
   cost=score
   best=pole
 return best

func _drop(mesh,rack,frame,pole):
 var sag=minf(.63,rack.distance_to(pole[0])*.033)
 for side in [-1.,1.]:
  _wire(mesh,pole[0]+pole[1]*.66*side,rack+frame.x*.115*side,sag)

# A gap beside a hamlet can be too long for a service drop. Extend an
# existing roadside line to a free patch of verge, clear of the gate.
func _spur(scenery,grid,f,frame,mesh):
 var best=null
 var cost=INF
 for along in [3.,-3.,6.,-6.,10.,-10.,15.,-15.]:
  var p=f.entry+frame.x*along
  for offset in [0.,1.,2.,3.,4.]:
   var base=p+frame.z*offset
   if not scenery._available(base.x,base.z,.38,.38,5.5):continue
   base=scenery._base(base.x,base.z)
   for source in grid:
    var d=base.distance_to(source[0]-U*7.33)
    if d>64. or d+absf(along)*.65>=cost:continue
    cost=d+absf(along)*.65
    best=[base,source]
 if not best:return null
 var base=best[0]
 var source=best[1]
 var arm=Z if absf(frame.z.z)>.5 else X
 scenery._place("pole",base,PI*.5 if arm==Z else 0.)
 scenery._reserve(base.x,base.z,.36,.36)
 scenery.world.solid(base.x,base.z,.22,.22,7.87,base.y-.27)
 var top=base+U*7.33
 for side in [-.66,0.,.66]:
  _wire(mesh,source[0]+source[1]*side,top+arm*side,1.1)
 grid.append([top,arm])
 return grid.back()

func wire_houses(g,scenery,grid):
 var service={}
 for i in g.house_sites.size():
  var at=g.house_sites[i]
  var frame=Basis(U,g.VILLAGE_PLAN[i][2]*PI*.5)
  var pole=_source(at,frame,poles)
  if not pole:continue
  var side=1. if (pole[0]-at).dot(frame.x)>0 else -1.
  var rack=_board(c,at+frame*Vector3(4.15*side,0,3.),frame,1.27,3.13)
  _drop(c,rack,frame,pole)
  service[at]=pole[0]
 var drops=c.flush(g)
 drops.name="Kadavu house connections"
 drops.set_meta("services",service)
 drops.visibility_range_end=103.
 drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Reuse one meter mesh per style across the outlying lots. Wire strips
 # are batched per village sector so distant houses don't cost draw calls.
 var cells={}
 for f in g.frontages:
  if service.has(f.center):f.supply=service[f.center]
 for hut in [false,true]:
  var key="hut meter" if hut else "meter"
  var out=.74 if hut else .92
  var height=2.56 if hut else 3.36
  var rack=_board(scenery.c,Vector3.ZERO,Basis.IDENTITY,out,height)
  scenery._save(key)
  for f in g.frontages:
   if service.has(f.center) or (f.kind=="hut")!=hut:continue
   var at=f.center
   var angle=atan2(f.forward.x,f.forward.z)
   var frame=Basis(U,angle)
   var local=absf(at.x)<80. and absf(at.z)<65.
   var cell=Vector2i(floori(at.x/160.),floori(at.z/160.))
   if not cells.has(cell):cells[cell]=Craft.new()
   var pole=_source(at,frame,poles if local else grid)
   if not pole and not local:pole=_spur(scenery,grid,f,frame,cells[cell])
   if not pole:continue
   var side=1. if (pole[0]-at).dot(frame.x)>0 else -1.
   var post=at+frame*(Vector3(1.02*side,0,2.286) if hut else Vector3(3.94*side,0,2.91))
   scenery._place(key,post,angle)
   _drop(cells[cell],post+frame*rack,frame,pole)
   f.supply=pole[0]
 for mesh in cells.values():
  if mesh.vertices.is_empty():continue
  var wires=mesh.flush(scenery.root)
  wires.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wires.visibility_range_end=208.
