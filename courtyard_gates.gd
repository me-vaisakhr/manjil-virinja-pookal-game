extends RefCounted
# Pair of hinged, folding leaves. The second half folds back against
# the first, keeping the whole swing in the narrow band inside the wall.
const Craft=preload("res://craft.gd")
const Finish=preload("res://building_finish.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const APPROACH=3.3
var by_cell={}
var all=[]
var moving=[]
var parts={}

func _model(g,style,inner):
 var id=style*2+int(inner)
 if parts.has(id):return parts[id]
 var b=Craft.new()
 var frame=[Color("31463b"),Color("593820"),Color("844432"),Color("36373a")][style]
 var picket=[Color("617362"),Color("b07d45"),Color("bc7040"),Color("595751")][style]
 var wood=style in [1,2]
 var brass=Color("b89853")
 var start=b.vertices.size()
 for x in [.022,.978]:
  b.box(Vector3(x,.53,0.),Vector3(.045,.91,.055),frame)
 Finish.mark(b,start,Finish.TEAK if wood else Finish.IRON)
 start=b.vertices.size()
 for y in [.13,.89]:
  b.box(Vector3(.5,y,0.),Vector3(.965,.066,.059),frame)
 Finish.mark(b,start,Finish.RAIL if wood else Finish.IRON)
 # Group the pickets separately from their brass caps and fixings.
 start=b.vertices.size()
 for j in 5:
  var x=.124+.188*j
  var h=.818+.104*sin((x+float(inner))*PI*.5)
  if wood:
   b.box(Vector3(x,h*.5+.098,0.),Vector3(.147,h,.028),picket*(.86+.04*j))
  else:
   b.box(Vector3(x,.53,0.),Vector3(.028,.82,.023),picket)
   b.box(Vector3(x,.53,0.),Vector3(.10,.07,.038),frame,Basis(Z,PI/4))
 Finish.mark(b,start,Finish.TEAK if wood else Finish.IRON)
 for y in [.205,.812]:
  b.rod(U*(y-.053),U*(y+.053),.035,frame,.035,8)
  start=b.vertices.size()
  b.box(Vector3(.095,y,0.),Vector3(.192,.041,.066),frame)
  Finish.mark(b,start,Finish.IRON)
 start=b.vertices.size()
 for j in 5:
  var x=.124+.188*j
  if wood:
   for y in [.132,.89]:b.box(Vector3(x,y,.032),Vector3(.025,.015,.009),brass)
  else:
   b.box(Vector3(x,.942,0.),Vector3(.055,.062,.033),brass,Basis(Z,PI/4))
   b.box(Vector3(x,.53,0.),Vector3(.05,.035,.048),brass,Basis(Z,PI/4))
 if inner:
  for s in [-1.,1.]:
   var p=Vector3(.885,.54,.053*s)
   b.box(p,Vector3(.041,.173,.026),brass)
   for y in [-.075,.075]:b.box(p+U*y,Vector3(.042,.034,.092),brass)
 Finish.mark(b,start,Finish.BRASS)
 var sample=b.flush(g)
 sample.mesh.surface_set_material(0,g.architecture)
 parts[id]=sample.mesh
 sample.free()
 return parts[id]

func _pose(row):
 var a=smoothstep(0.,1.,row.progress)*1.526
 for i in 2:
  var sign0=1.-2.*i
  var a0=row.panels[i*2]
  var a1=row.panels[i*2+1]
  var start=row.hinges[i]
  var inward=row.plot.right*sign0
  var axis=inward*cos(a)-row.plot.front*sin(a)
  var outer=inward*cos(a)+row.plot.front*sin(a)
  a0.transform=Transform3D(Basis(axis*row.span,U,axis.cross(U)),start)
  a1.transform=Transform3D(Basis(outer*row.span,U,outer.cross(U)),start+axis*row.span)
 if row.block.disabled!=(row.progress>=.91):row.block.disabled=row.progress>=.91

func setup(g):
 var houses={}
 for f in g.frontages:
  if f.kind=="house":houses[f.center]=true
 for p in g.courts:
  if not houses.has(p.center):continue
  var home=p.center.distance_squared_to(g.house_sites[1])<.01
  var span=(p.half-.191)*.5
  var mark="%d_%d"%[roundi(p.center.x*10.),roundi(p.center.z*10.)]
  var open=home or posmod(mark.hash(),4)==1
  var centre=p.gate-p.front*.083
  var low=centre.y
  var high=low
  for offset in [-1.,-.5,0.,.5,1.]:
   var v=centre+p.right*(offset*span*2.)
   var h=g.surface_height(v.x,v.z)
   low=minf(low,h)
   high=maxf(high,h)
  var size=p.right.abs()*(span*4.+.04)+p.front.abs()*.094+U*(high-low+1.07)
  g.solid(centre.x,centre.z,size.x,size.z,size.y,low-.055)
  var block=g.walls.get_child(-1)
  block.set_meta("property","House gate")
  var row={"plot":p,"home":home,"id":mark,"initial":open,"open":open,"progress":float(open),
   "block":block,"span":span,"hinges":[],"panels":[]}
  for s in [-1.,1.]:
   var side=centre+p.right*s*(span*2.+.013)
   side.y=high
   row.hinges.append(side)
   for inner in [false,true]:
    var panel=MeshInstance3D.new()
    panel.name="GateLeaf"
    panel.mesh=_model(g,p.style,inner)
    panel.visibility_range_end=78.
    panel.visibility_range_end_margin=6.
    g.add_child(panel)
    row.panels.append(panel)
  _pose(row)
  all.append(row)
  for x in range(floori((centre.x-APPROACH)/8.),floori((centre.x+APPROACH)/8.)+1):
   for z in range(floori((centre.z-APPROACH)/8.),floori((centre.z+APPROACH)/8.)+1):
    var cell=Vector2i(x,z)
    if not by_cell.has(cell):by_cell[cell]=[]
    by_cell[cell].append(row)

func _at(p):
 return by_cell.get(Vector2i(floori(p.x/8.),floori(p.z/8.)),[])

func near(g):
 if g.mode!="foot" or not g.board.is_empty() or g.groves.holding or g.cafe.locked():return null
 for row in _at(g.pos):
  var d=g.pos-row.plot.gate
  var depth=d.dot(row.plot.front)
  if absf(d.y)>1.6:continue
  var side=absf(d.dot(row.plot.right))
  # Approaching along the wall, the post blocks a straight walk towards
  # the steps. Offer the latch from beside either post on the street.
  if not row.open and depth>=0. and depth<=2. and side<=APPROACH:return row
  if side>row.plot.half-.055:continue
  if depth>=-1.08 and depth<=1.39:return row
 return null

func prompt(g):
 var row=near(g)
 if not row:return false
 g.active="Courtyard"
 g.prompt="Close gate" if row.open else "Open gate"
 return true

func _blocks(row,p,extra=.0):
 var q=p-row.plot.gate
 var depth=q.dot(row.plot.front)
 return absf(q.dot(row.plot.right))<row.plot.half+extra and depth<.34+extra and depth>-.878-extra

func _occupied(g,row):
 if row.get("family_crossing",false) or _blocks(row,g.actor.position):return true
 for m in g.cast:
  if m.root!=g.hero.root and m.root.visible and _blocks(row,m.root.global_position,.055):return true
 for item in [g.bicycle,g.jeep,g.bus]:
  if item and item.visible and _blocks(row,item.position,.74 if item==g.bicycle else (1.9 if item==g.jeep else 4.8)):return true
 if g.loan.body and _blocks(row,g.loan.body.position,g.loan.contact.half_size.length()):return true
 for bike in g.riding.machines:
  if _blocks(row,bike.art.position,.94):return true
 return false

func use(g):
 var row=near(g)
 if not row:return
 if row.open and _occupied(g,row):
  g.message("Leave the gate clear before closing it.",1.8)
  return
 row.auto_close=false
 row.open=not row.open
 if row.open and (g.pos-row.plot.gate).dot(row.plot.front)>=0.:
  g.message("Follow the centre steps to the front door.",3.5)
 if not moving.has(row):moving.append(row)
 g.sound(279.,.13,.62,.10)
 prompt(g)
 g.save_game()

func tick(g,dt):
 for i in range(moving.size()-1,-1,-1):
  var row=moving[i]
  if not row.open and _occupied(g,row):row.open=true
  row.progress=move_toward(row.progress,float(row.open),dt*1.44)
  _pose(row)
  if row.progress==float(row.open):moving.remove_at(i)

func snapshot():
 var changes={}
 for row in all:
  var intended=row.open and not row.get("auto_close",false)
  if row.initial!=intended:changes[row.id]=intended
 return changes

func restore(g,changes):
 moving.clear()
 for row in all:
  var value=changes.get(row.id,row.initial) if changes is Dictionary else row.initial
  row.open=(value if value is bool else row.initial) or _blocks(row,g.actor.position,.12)
  row.auto_close=false
  row.family_crossing=false
  row.progress=float(row.open)
  _pose(row)
