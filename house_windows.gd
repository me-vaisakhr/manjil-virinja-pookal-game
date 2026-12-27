extends RefCounted
const Finish=preload("res://building_finish.gd")

# House coordinates face +Z. Each ground floor uses one draw for six
# hinged pairs. All homes reuse the same fielded timber meshes.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const TEAK=Color("77442a")
const REBATE=Color("462a21")
const IRON=Color("424244")
const LIME=Color("cfbc95")
const BRASS=Color("bf8944")
const HEIGHT=1.74
const HINGE=.145
const OPEN=2.966
var windows=[]
var moving=[]
var batch:MultiMesh
var inverse:Transform3D

# The three wall faces meet the same footprints used for collision. The
# waist wall and fixed grille still exclude a person even with leaves open.
static func _ground(player):
 var bays=[]
 for side in [-1.,1.]:
  bays.append([Vector3(side*(2.48 if player else 2.51),HEIGHT,1.51),0.,3.46 if player else 3.40,.735])
  bays.append([Vector3(side*2.61,HEIGHT,-3.05),PI,3.18,.714])
  bays.append([Vector3(side*4.1,HEIGHT,.506),side*PI*.5,2.002,.488])
 return bays

static func shell(b,wall,player=false):
 for bay in _ground(player):
  _bay(b,bay[0],bay[1],bay[2],bay[3],wall,TEAK)
 for side in [-1.,1.]:
  _vent(b,Vector3(side*4.1,2.616,-1.777),side*PI*.5,wall)
 Finish.wash(b,Vector3(0.,1.68,-3.05),Vector3(2.04,2.7,.19),wall)
 Finish.wash(b,Vector3(0.,.554,-3.05),Vector3(2.04,.43,.206),wall.darkened(.37))

# Upper rooms in the outlying two-storey homes use the same open rebates.
# Their return walls are thinner, without the downstairs splash coat.
static func loft(b,wall,paint):
 for s in [-1.,1.]:
  for i in [-1.,0.,1.]:
   _bay(b,Vector3(i*7.9/3.,4.55,s*2.65),0. if s>0 else PI,7.9/3.,.625,wall,paint)
  for i in [-1.,1.]:
   _bay(b,Vector3(s*3.855,4.55,i*1.28),s*PI*.5,2.56,.598,wall,paint)

static func _vent(b,p,angle,wall):
 var r=Basis(U,angle)
 Finish.wash(b,p-U*1.22,Vector3(2.566,2.14,.19),wall,r)
 Finish.wash(b,p+U*.282,Vector3(2.566,.27,.19),wall,r)
 Finish.wash(b,p-U*2.062,Vector3(2.566,.43,.206),wall.darkened(.37),r)
 for side in [-1.,1.]:
  Finish.wash(b,p+r.x*(.904*side),Vector3(.758,.303,.19),wall,r)
  Finish.board(b,p+r.x*(.51*side),Vector3(.312,.043,.21),TEAK,r*Basis(Z,PI*.5))
  Finish.board(b,p+U*(.146*side),Vector3(1.119,.046,.232),TEAK,r)
 for i in [-1,0,1]:
  Finish.board(b,p+U*(i*.082),Vector3(.981,.021,.129),REBATE,r*Basis(X,.46))

static func _bay(b,p,angle,span,half,wall,paint):
 var r=Basis(U,angle)
 var lower=p.y<3.
 var datum=.34 if lower else 3.285
 var flank=span*.5-half
 # Split the actual masonry around the reveal. There is no dark backing.
 var render_start=b.vertices.size()
 Finish.wash(b,p-U*(1.014 if lower else .977),Vector3(span,.80 if lower else .726,.19),wall,r,datum)
 Finish.wash(b,p+U*.954,Vector3(span,.68,.19),wall,r,datum)
 if lower:Finish.wash(b,p-U*1.186,Vector3(span,.43,.206),wall.darkened(.37),r,datum)
 Finish.reveal(b,render_start,p,r,half)
 for side in [-1.,1.]:
  render_start=b.vertices.size()
  Finish.wash(b,p+r.x*(half+flank*.5)*side,Vector3(flank,1.228,.19),wall,r,datum)
  Finish.reveal(b,render_start,p,r,half)
  Finish.board(b,p+r.x*(half-.027)*side,Vector3(.083,1.242,.224),TEAK,r)
  Finish.board(b,p+U*(side*.586),Vector3(2.*half+.051,.078,.226),TEAK,r)
  if lower:
   # Stop beads inside and strap hinge knuckles outside.
   Finish.board(b,p+r.x*(half-.069)*side-r.z*.08,Vector3(.023,1.106,.04),REBATE,r)
   for y in [-.39,.39]:
    var pin=p+r.x*(half-.034)*side+r.z*HINGE+U*y
    b.rod(pin-U*.065,pin+U*.065,.017,BRASS,-1,6)
 b.box(p-U*.653+r.z*.041,Vector3(2.*half+.18,.068,.328),LIME,r)
 Finish.wash(b,p-U*.701+r.z*.105,Vector3(2.*half+.117,.037,.154),wall.darkened(.42),r,datum)
 Finish.board(b,p+U*.642+r.z*.038,Vector3(2.*half+.162,.052,.277),REBATE,r)
 # Slender square iron bars in the depth of the wall, with a cross tie.
 var bars=b.vertices.size()
 var n=7 if half>.65 else 5
 var pitch=(half-.066)*2./(n+1)
 for k in range(1,n+1):
  var at=p+r.x*(k-(n+1)*.5)*pitch-r.z*.043
  # Four long faces only. Both ends are mortised into the timber rails.
  var dx=r.x*.0095
  var dz=r.z*.0095
  var h=U*.551
  for edge in 4:
   b.face(at-dx+dz-h,at+dx+dz-h,at+dx+dz+h,at-dx+dz+h,IRON)
   var temp=dx
   dx=-dz
   dz=temp
 b.box(p+U*.227-r.z*.032,Vector3(2.*half-.121,.022,.012),IRON,r)
 Finish.mark(b,bars,Finish.IRON,datum)
 if not lower:
  var width=half-.034
  for side in [-1.,1.]:
   var fold=OPEN+side*.056
   var local=_pivot(p,r,width,side,fold)
   _panel(b,local,paint,false)

static func _pivot(p,r,width,side,angle):
 var turn=r*Basis(U,side*angle)
 var hinge=p+r.x*(width*side)+r.z*HINGE
 # The panel occupies [-.5,.5] along its width. It shuts against the
 # opposing leaf with a narrow clearance at the centre.
 return Transform3D(Basis(turn.x*(width-.004),turn.y,turn.z),hinge-turn.x*width*side*.5)

# Two fielded panels with a raised perimeter, bevel and a central rail.
# Static shutters face the viewer with their inside surface when folded.
static func _panel(b,frame,paint,movable):
 var r=frame.basis
 var q=frame.origin
 var start=b.vertices.size()
 b.box(q,Vector3(1.,1.105,.046),paint,r)
 for face in ([-1.,1.] if movable else [-1.]):
  var z=r.z*face
  var first=b.vertices.size()
  for side in [-1.,1.]:
   var center=q+U*(side*.258)+z*.024
   var a=r.x*.385
   var v=U*.212
   var dx=r.x*.341
   var dy=U*.185
   var raised=center+z*.012
   b.face(center-a-v,center+a-v,raised+dx-dy,raised-dx-dy,paint.darkened(.42))
   b.face(center+a-v,center+a+v,raised+dx+dy,raised+dx-dy,paint.darkened(.29))
   b.face(center+a+v,center-a+v,raised-dx+dy,raised+dx+dy,paint.lightened(.14))
   b.face(center-a+v,center-a-v,raised-dx-dy,raised-dx+dy,paint.darkened(.33))
   b.face(raised-dx-dy,raised+dx-dy,raised+dx+dy,raised-dx+dy,paint.darkened(.135))
  Finish.mark(b,start,Finish.TEAK)
  for offset in [0,20]:Finish.routed(b,first+offset,1,z)
  if movable:
   Finish.board(b,q+z*.026,Vector3(.835,.053,.018),paint.lightened(.045),r)
   Finish.board(b,q+z*.041,Vector3(.097,.073,.015),REBATE,r)
   var brass_start=b.vertices.size()
   b.rod(q+z*.046,q+z*.093,.013,BRASS,.021,6)
   b.rod(q+z*.092-U*.036,q+z*.092+U*.036,.013,BRASS,-1,6)
   Finish.mark(b,brass_start,Finish.BRASS)
   start=b.vertices.size()

static func timber(g,paint):
 var b=Craft.new()
 _panel(b,Transform3D.IDENTITY,paint,true)
 var panel=b.flush(g)
 var mesh=panel.mesh
 mesh.surface_set_material(0,g.architecture)
 panel.free()
 return mesh

func build(g,frame,wall):
 shell(g.b,wall,true)
 mount(g,frame,timber(g,Color("38645b")),true)

func mount(g,frame,mesh,player=false):
 inverse=frame.affine_inverse()
 windows.clear()
 moving.clear()
 for bay in _ground(player):
  windows.append({"at":bay[0],"r":Basis(U,bay[1]),"width":bay[3]-.034,"open":true,"travel":1.})
 batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=mesh
 batch.instance_count=windows.size()*2
 var shutters=MultiMeshInstance3D.new()
 shutters.name="Home • timber shutters"
 shutters.transform=frame
 shutters.multimesh=batch
 shutters.visibility_range_end=102. if player else 68.
 g.add_child(shutters)
 for i in windows.size():_place(i)

func _place(i):
 var w=windows[i]
 for j in 2:
  var side=2.*j-1.
  var angle=smoothstep(0.,1.,w.travel)*(OPEN+side*.046)
  batch.set_instance_transform(2*i+j,_pivot(w.at,w.r,w.width,side,angle))

func nearest(pos:Vector3,reach=1.59)->int:
 if windows.is_empty():return -1
 var p=inverse*pos
 if absf(p.x)>5.8 or p.z< -4.7 or p.z>3.2 or absf(p.y-.33)>.82:return -1
 var best=reach*reach
 var id=-1
 for i in windows.size():
  var w=windows[i]
  var d=p-w.at
  if absf(w.r.x.dot(d))>w.width+.23:continue
  var dist=d.x*d.x+d.z*d.z
  if dist<best:
   best=dist
   id=i
 return id

func is_open(id:int)->bool:
 return id>=0 and id<windows.size() and windows[id].open

func toggle(g,id:int):
 if id<0 or id>=windows.size():return
 var w=windows[id]
 w.open=not w.open
 if not moving.has(id):moving.append(id)
 g.contacts.emit(g,"latch",inverse.affine_inverse()*w.at,-13.)

func tick(dt):
 if moving.is_empty():return
 for n in range(moving.size()-1,-1,-1):
  var id=moving[n]
  var w=windows[id]
  w.travel=move_toward(w.travel,float(w.open),dt*1.17)
  _place(id)
  if w.travel==float(w.open):moving.remove_at(n)

func snapshot()->Array:
 return windows.map(func(w):return w.open)

func restore(data):
 moving.clear()
 for i in windows.size():
  var w=windows[i]
  w.open=data[i] if data is Array and i<data.size() and data[i] is bool else true
  w.travel=float(w.open)
  _place(i)
