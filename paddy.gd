extends RefCounted
# Accelerated Virippu crop. A strip, its stage, the prompt and the reward
# share one planting time. Growth also advances across sleep and fast travel.
const Beds=preload("res://paddy_beds.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const HOURS=12.
const HARVEST=HOURS*60.
const LABELS=["Stubble","Seedlings","Tillering","Heading","Ripening","Ripe rice"]
const HEIGHTS=[.143,.265,.53,.677,.725,.742]
const COLOURS=["b69851","90bc43","548d30","789a31","a09937","bd9231"]
# A free strip on the south edge of each northern bed belongs to the
# original three-row job and Leela's own nursery, respectively.
const VILLAGE=[Rect2(5.59,2.49,6.42,6.28),Rect2(13.29,2.49,6.42,7.34),
 Rect2(5.59,13.61,6.42,7.88),Rect2(13.29,13.61,6.42,7.88)]
const START=[.24,.52,1.,.77,.91,.19,.65,.41,.13,.81,.31,.53,.74,.09,1.]
var rows=[]
var nursery=[]
var legacy_rebase=false
var crops=[]
var tools={}
var action={}
var now=0.
var refresh=-1.
var harvested=0
var rng=RandomNumberGenerator.new()

func _time(g):
 return g.day*1440.+g.mins

func setup(g):
 rng.seed=19840617
 now=_time(g)
 for n in LABELS.size():crops.append(_rice(n))
 var i=0
 for r in VILLAGE:
  _divide(g,r,i,3)
  i+=1
 for r in Beds.BEDS:
  _pond(g,r)
  _divide(g,r.grow(-.36),i,4)
  i+=1
 for k in 2:
  var patch=_strip(g,Rect2(13.3+k*.87,9.88,.87,.66),1. if k==0 else .41)
  patch.staff=true
  nursery.append(patch)
 _strip(g,Rect2(15.04,9.88,4.67,.66),.57)
 _equipment(g)
 _refresh()

func _pond(g,r):
 # The same three bands supply both the sloped collision and visible
 # trapezoidal earthen bund. One shared concave collider per field.
 var b=Craft.new()
 var c=r.get_center()
 var faces=PackedVector3Array()
 Beds.bank(b,r,faces)
 g.col_mesh(faces)
 var mud=r.grow(-Beds.TOE+.005)
 b.box(Vector3(c.x,-.013,c.y),Vector3(mud.size.x,.039,mud.size.y),Color("735232"))
 var bund=b.flush(g)
 bund.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bund.material_override=g.bund_shader
 g.water(c.x,c.y,r.size.x,r.size.y,g.farm_level)

# Pointed leaves and grain clusters need only one triangle at the tip.
# Preserve the two-sided winding used by Craft without a collapsed quad.
func _tip(b,a:Vector3,c:Vector3,tip:Vector3,col:Color):
 var k=b.vertices.size()
 var n=(c-a).cross(tip-a).normalized()
 for v in [a,c,tip]:
  b.vertices.append(v)
  b.normals.append(n)
  b.colors.append(col)
 b.colors[k+2]=col.lightened(.11)
 b.indices.append(k)
 b.indices.append(k+2)
 b.indices.append(k+1)

# Two tillers carry the heads at different heights. As the grain fills,
# the stem bends and its branches hang down either side of the rachis.
func _panicle(b,h,stage,j,tint):
 var weight=(stage-3)*.5
 var grain=Color(["c4d85b","dfbf68","dfa84b"][stage-3])
 var d=X if j==0 else Vector3(-.67,0.,.742)
 var across=d.cross(U)
 var root=d*.018
 var neck=d*(.06+.046*weight)+U*h*(.99-.103*j)
 b.face(root-across*.009,root+across*.009,neck+across*.008,neck-across*.008,tint)
 var bow=neck+d*(.043+.028*weight)+U*(.091-.09*weight)
 var end=bow+d*(.062-.027*weight)+U*(.045-.18*weight)
 var side=across*(.013+.007*weight)
 b.face(neck-side*.39,neck+side*.39,bow+side,bow-side,grain)
 _tip(b,bow-side,bow+side,end,grain)
 for i in (5-j):
  var t=.18+.165*i
  var p=neck.lerp(bow,2.*t) if t<.5 else bow.lerp(end,2.*t-1.)
  var s=1. if i%2==0 else -1.
  var reach=across*s*(.042-.004*i)+d*.025-U*(.018+.042*weight+.004*i)
  var edge=(d*.008+U*.011)*s
  _tip(b,p-edge,p+edge,p+reach,grain.darkened(.045*i+.045*j))

func _rice(stage):
 var b=Craft.new()
 var tint=Color(COLOURS[stage])
 var h=HEIGHTS[stage]
 var sparse=PackedInt32Array()
 # Lower blades splay outward and curve below the upright flag leaves.
 # The cut clump keeps its blunt, straw-coloured ends above the flood.
 var count=[4,5,8,5,5,5][stage]
 for i in count:
  var d=Vector3(cos(i*2.4),0,sin(i*2.4))
  var side=d.cross(U)*(.012 if stage<2 else .017)
  var root=d*(.016+.005*(i%3))
  var age=(i*3%count)/float(count)
  var bend=root+h*(d*(.105+.16*age)+U*(.77-.205*age))
  var tip=bend+h*(d*(.15+.248*age)+U*(.31-.49*age))
  if stage==0:bend=root+(U+d*.15)*h*(1.-age*.41)
  var col=tint.darkened(age*.28)
  b.face(root-side*.52,root+side*.52,bend+side,bend-side,col)
  for k in [4,3]:b.colors[b.colors.size()-k]=col.darkened(.52)
  if stage>0:_tip(b,bend-side,bend+side,tip,col)
  if i==2:sparse=b.indices.duplicate()
 if stage>=3:
  var first=b.indices.size()
  _panicle(b,h,stage,0,tint)
  # Retain the whole arch at distance but omit its individual awns.
  sparse.append_array(b.indices.slice(first,first+15))
  _panicle(b,h,stage,1,tint)
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=b.vertices
 data[Mesh.ARRAY_NORMAL]=b.normals
 data[Mesh.ARRAY_COLOR]=b.colors
 data[Mesh.ARRAY_INDEX]=b.indices
 var lod={}
 if stage>=2:lod[.042]=sparse
 var result=ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lod)
 return result

func _divide(g,r,i,count):
 for k in count:
  var size=Vector2(r.size.x/count,r.size.y)
  var rect=Rect2(r.position+Vector2(size.x*k,0.),size)
  var start=clampf(START[i]-.029*k,0.,1.)
  if i==2:start=1.
  if i==0 and k==0:start=-1.
  _strip(g,rect,start)

func _strip(g,r,start):
 var obj=MultiMeshInstance3D.new()
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=crops[0]
 var nx=maxi(2,roundi(r.size.x/.39))
 var nz=maxi(2,roundi(r.size.y/.39))
 mm.instance_count=nx*nz
 var c=r.get_center()
 for x in nx:
  for z in nz:
   var p=Vector3(r.size.x*((x+.5)/nx-.5)+rng.randf_range(-.035,.035),0.,
     r.size.y*((z+.5)/nz-.5)+rng.randf_range(-.035,.035))
   var rot=Basis(U,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*rng.randf_range(.83,1.13))
   mm.set_instance_transform(x*nz+z,Transform3D(rot,p))
   # Neighbours mature together in patches. Reuse the seeded positions
   # so crop colours never move a row or change the random sequence.
   var patch=sin((c.x+p.x)*2.03+(c.y+p.z)*1.17)*.5+.5
   var shade=.89+.1*patch
   mm.set_instance_color(x*nz+z,Color(shade,.99-.11*patch,shade*.95))
 obj.multimesh=mm
 obj.material_override=g.grass_shader
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 obj.visibility_range_end=98.
 obj.visibility_range_end_margin=4.
 obj.position=Vector3(c.x,.005,c.y)
 g.add_child(obj)
 var row={"area":r,"node":obj,"stage":-1,"cut":start<0.,"sown":now-HARVEST*start,
  "weeded":false,"staff":false}
 rows.append(row)
 return row

func _fraction(row):
 return 0. if row.cut else clampf((now-row.sown)/HARVEST,0.,1.)

func _show(row):
 var f=_fraction(row)
 var stage=0 if row.cut else (1 if f<.22 else (2 if f<.49 else (3 if f<.74 else (4 if f<1. else 5))))
 if row.stage!=stage:
  row.stage=stage
  row.node.multimesh.mesh=crops[stage]
 # Each strip grows continuously between the more conspicuous changes
 # of leaf and grain shape. Its root remains at ground level.
 if stage>0:
  var h=.19+.55*smoothstep(-.09,.71,f)
  row.node.scale.y=h/HEIGHTS[stage]
 else:row.node.scale.y=1.

func _refresh():
 for row in rows:_show(row)
 refresh=now

func contains(p):
 var point=Vector2(p.x,p.z)
 if absf(p.z)<50. or absf(p.z)>77. or p.x>20. or p.x< -78.:return false
 for rect in Beds.BEDS:
  if rect.grow(-Beds.WIDTH).has_point(point):return true
 return false

func _nearest(p):
 var point=Vector2(p.x,p.z)
 if not (p.x>5. and p.x<20. and p.z>2. and p.z<22.) and not contains(p):return null
 var closest=null
 var d=.12
 for row in rows:
  if row.staff:continue
  var gap=(point-row.area.get_center()).abs()-row.area.size*.5
  var dist=maxf(gap.x,gap.y)
  if dist<d:
   d=dist
   closest=row
 return closest

func _verb(row):
 if row.cut:return "Transplant"
 if row.stage==5:return "Harvest"
 if not row.weeded:return "Weed"
 return "Inspect"

func prompt(g):
 if g.mode!="foot":return false
 if not action.is_empty():
  g.active="Paddy"
  g.prompt=action.verb+"  ·  "+str(roundi(100.*action.t))+"%"
  return true
 var r=_nearest(g.actor.position)
 if r==null:return false
 g.active="Paddy"
 match _verb(r):
  "Transplant":g.prompt="Transplant seedlings"
  "Harvest":g.prompt="Harvest ripe rice  ·  ₹3"
  _:g.prompt="%s  ·  %s  %d%%"%[_verb(r),LABELS[r.stage],floori(100.*_fraction(r))]
 return true

func _start(g,r,verb):
 _stop()
 g.hand_anim=0.
 action={"pos":g.actor.position,"row":r,"t":0.,"verb":verb,"applied":false,
  "duration":1.52 if verb=="Transplant" else (1.86 if verb=="Harvest" else 1.3)}

func transplant(g,_index):
 # Legacy rice jobs continue to commit and pay through game.gd.
 _start(g,null,"Transplant")

func interact(g):
 if not action.is_empty() or g.mode!="foot":return
 var r=_nearest(g.actor.position)
 if r==null:return
 var verb=_verb(r)
 if verb=="Inspect":
  var minutes=ceili(HARVEST*(1.-_fraction(r)))
  g.message("%s  ·  %dh %02dm until harvest  ·  %d cm of water"%[LABELS[r.stage],floori(minutes/60.),minutes%60,roundi(g.farm_level*100.)])
  return
 if verb=="Transplant" and g.farm_level>.078:
  g.message("Open the sluice by Leela’s path before planting in deep water.")
  return
 _start(g,r,verb)

func _change(r,verb):
 match verb:
  "Harvest":r.cut=true
  "Transplant":
   r.sown=now
   r.cut=false
   r.weeded=false
  "Weed":
   r.sown-=90.
   r.weeded=true
 _show(r)

func _commit(g):
 var r=action.row
 if r==null or action.verb!=_verb(r):return
 _change(r,action.verb)
 g.stamina=maxf(0.,g.stamina-4.)
 match action.verb:
  "Harvest":
   harvested+=1
   g.cash+=3
   g.finished("Rice bundled  ·  +₹3     Replant when the water is low.")
  "Weed":g.finished("Weeds pulled  ·  Harvest 90 minutes earlier.")
  "Transplant":g.finished("Rice planted  ·  Weed once to shorten the 12-hour crop cycle.")

func tick(g,dt):
 if legacy_rebase:
  # Importing the old game on day N keeps the intended mixture of
  # new and mature stands, even if the save is several days old.
  for row in rows:row.sown+=_time(g)-now
  legacy_rebase=false
 now=_time(g)
 if absf(now-refresh)>=.2:_refresh()
 if action.is_empty():return
 if g.mode!="foot" or not g.board.is_empty() or g.actor.position.distance_squared_to(action.pos)>.16:
  _stop()
  return
 action.t+=dt/action.duration
 if action.t>=.54 and not action.applied:
  action.applied=true
  _commit(g)
 if action.t>=1.:_stop()

func _stop():
 action={}
 for n in tools.values():n.hide()

func snapshot():
 var strips=[]
 for r in rows:strips.append([r.sown,r.cut,r.weeded])
 return {"version":1,"rows":strips,"harvested":harvested}

func restore(data):
 _stop()
 legacy_rebase=true
 if typeof(data)!=TYPE_DICTIONARY or data.get("version",0)!=1:return
 var state=data.get("rows",[])
 if typeof(state)!=TYPE_ARRAY or state.size()!=rows.size():return
 legacy_rebase=false
 for i in rows.size():
  var a=state[i]
  if typeof(a)!=TYPE_ARRAY or a.size()!=3:continue
  if typeof(a[0]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(a[0]):continue
  rows[i].sown=float(a[0])
  rows[i].cut=bool(a[1])
  rows[i].weeded=bool(a[2])
 harvested=maxi(0,int(data.get("harvested",0)))
 refresh=-1.

func staff_plan(k):
 if nursery.is_empty():return "Harvest"
 return _verb(nursery[k])

func staff_work(k,verb,level):
 if nursery.is_empty() or verb=="Inspect" or (verb=="Transplant" and level>.078):return
 if staff_plan(k)==verb:_change(nursery[k],verb)

func _equipment(g):
 var b=Craft.new()
 # A bound fistful of shoots, and a fuller bundle of cut rice.
 for kind in ["shoots","sheaf","tuft"]:
  var dry=kind=="sheaf"
  var col=Color("c9a449") if dry else Color("8ebe41")
  for i in (12 if dry else 8):
   var dir=Vector3(cos(i*2.4),0.,sin(i*2.4))
   var top=dir*(.059+.033*sin(i))+U*(.31+.055*cos(i))*(1. if dry else .72)
   var base=dir*.024-U*(.21 if dry else .119)
   b.rod(base,top,.008,col,.004,5)
   if dry:b.rod(top,top+dir*.051-U*.051,.013,Color("f0cc5b"),.004,5)
   else:b.rod(base,base+dir*.018-U*.037,.004,Color("804d2e"),.002,4)
  if kind!="tuft":b.rod(-U*.035,U*.015,.041,Color("765535"),.041,9)
  tools[kind]=b.flush(g)
 b.rod(Z*.081,-Z*.131,.018,Color("77381a"),.015,10)
 b.rod(-Z*.117,-Z*.138,.017,Color("9a7c4a"))
 # Sweeping inside edge of the sickle.
 for i in 11:
  var a=i*PI/11.
  var c=(i+1)*PI/11.
  var mid=-Z*.138-X*.104
  var v=X*cos(a)-Z*sin(a)
  var w=X*cos(c)-Z*sin(c)
  b.face(mid+v*.091,mid+v*(.117-.02*pow(a/PI,4.)),mid+w*(.117-.02*pow(c/PI,4.)),mid+w*.091,Color("a8ada6"))
 tools.sickle=b.flush(g)
 _stop()

func _held(m,kind,i,angle=0.,tilt=0.):
 var n=tools[kind]
 n.visible=true
 var palm=m.hands[i].to_global(-U*.049)
 n.global_transform=Transform3D(m.root.global_basis*Basis(U,angle)*Basis(X,tilt),palm)

func animate(g,_dt):
 if action.is_empty():return
 for n in tools.values():n.hide()
 if g.mode!="foot" or not g.board.is_empty() or g.actor.position.distance_squared_to(action.pos)>.16:
  _stop()
  return
 var m=g.hero
 if g.get("carry")!=null:g.carry.hide()
 var t=action.t
 var w=smoothstep(0.,.2,t)*(1.-smoothstep(.79,1.,t))
 var dip=smoothstep(.09,.39,t)*(1.-smoothstep(.57,.89,t))
 var cut=action.verb=="Harvest"
 var plant=action.verb=="Transplant"
 var draw=smoothstep(.39,.6,t)
 # Feet stay on the terrain as the weight drops from the hips, then
 # shifts back and up through the knees when the sheaf is lifted.
 var feet=[m.feet[0].global_position,m.feet[1].global_position]
 var bend=Basis(X,-(.11*w+1.19*dip))
 var pivot=m.hips.position
 m.body.transform*=Transform3D(bend,pivot-bend*pivot)
 m.body.position+=(Z*.076-U*.156)*dip
 for j in 2:g.plant(m,j,feet[j],-m.root.global_basis.z)
 g.finish_clothes(m)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.34+.62*dip,w)
 var reach=Vector3(-.114,.94,-.34).lerp(Vector3(-.114,.327,-.535),dip)
 var work=Vector3(.163,.942,-.32).lerp(Vector3(.202-.16*draw,.239,-.525+.12*draw),dip)
 if plant:work.z-=.087*draw*dip
 if not cut:reach.y+=.076*dip
 g.grasp(m,0,m.root.to_global(reach),w)
 g.grasp(m,1,m.root.to_global(work),w)
 if w<.33:return
 if cut:
  _held(m,"sickle",1,.24-.56*draw,.14*dip)
  if draw>.12:_held(m,"sheaf",0,0.,-.27*(1.-dip))
 elif plant:
  if draw<.9:_held(m,"shoots",1,0.,-.25*(1.-dip))
 elif draw>.36:_held(m,"tuft",1,.2,-.66*draw)
