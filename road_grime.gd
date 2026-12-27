extends RefCounted
# Distance-based surface history, shared by compact and detailed geometry.
# Values are independent per vehicle; no textures or meshes are duplicated.
const Finish=preload("res://vehicle_finish.gd")
const LIMIT=384
const UPDATE=.12
var saved={}
var runtime={}
var elapsed=0.
var track_mesh:MultiMesh
var marks=[]
var cursor=0
var time=0.
var track_node:MultiMeshInstance3D
const TRACK_SHADER=preload("res://tyre_tracks.gdshader")

static func clean_state():
 return Vector4.ZERO # dry dust, adhered mud, wetness, previous spray reach

static func integrate(state:Vector4, metres:float, loose:float, water:float, rain:float, dt:float):
 var travel=clampf(metres,0.,8.)
 var wet=clampf(water,0.,1.)
 var soil=clampf(loose,0.,1.)
 var dust_gain=travel*soil*(1.-wet)*.021
 var mud_gain=travel*soil*wet*.048
 # Clear road water rinses the tyres; rain alone gradually washes dust.
 var rinse=travel*(1.-soil)*wet*.018
 var s=state
 s.x=clampf(s.x+dust_gain*(1.-s.x)-rain*dt*.031-rinse,0.,1.)
 s.y=clampf(s.y+mud_gain*(1.-s.y)-rain*dt*.008-rinse*.7,0.,1.)
 s.z=move_toward(s.z,maxf(wet,rain*.65),dt*(1.8 if wet>s.z else .12))
 s.w=maxf(smoothstep(.0,.38,mud_gain)*.8,s.w*exp(-dt*.035))
 return s

static func skid_strength(speed:float,decel:float,slip:float):
 if speed<2.8:return 0.
 return maxf(smoothstep(4.2,9.,decel),smoothstep(.85,3.75,slip))*smoothstep(2.8,6.,speed)

func setup(g):
 var mat=ShaderMaterial.new()
 mat.shader=TRACK_SHADER
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 plane.material=mat
 track_mesh=MultiMesh.new()
 track_mesh.transform_format=MultiMesh.TRANSFORM_3D
 track_mesh.use_colors=true
 track_mesh.mesh=plane
 track_mesh.instance_count=LIMIT
 track_mesh.visible_instance_count=0
 track_node=MultiMeshInstance3D.new()
 track_node.name="Tyre traces"
 track_node.multimesh=track_mesh
 track_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(track_node)
 track_node.hide()

func snapshot():
 var out={}
 for slot in saved:
  var v:Vector4=saved[slot]
  out[slot]=[v.x,v.y,v.z,v.w]
 return out

func restore(data,g=null):
 if g:
  for art in g.get_tree().get_nodes_in_group("road_contacts"):
   if is_instance_valid(art):publish(art,Vector4.ZERO)
 saved.clear()
 runtime.clear()
 marks.clear()
 cursor=0
 if track_mesh:
  track_mesh.visible_instance_count=0
  track_node.hide()
 if not data is Dictionary:return
 for slot in data:
  if not slot is String or slot.length()>30:continue
  var a=data[slot]
  if not a is Array or a.size()!=4:continue
  var valid=true
  for v in a:
   if not (v is int or v is float) or not is_finite(v):valid=false
  if valid:saved[slot]=Vector4(clampf(a[0],0.,1.),clampf(a[1],0.,1.),clampf(a[2],0.,1.),clampf(a[3],0.,1.))

func slot_for(g,art):
 if art==g.jeep_art:return "jeep"
 if g.loan.art==art and g.loan.slot!="":return g.loan.slot
 for m in g.riding.machines:
  if m.art==art:return m.kind
 if art==g.bicycle:return "bike"
 return ""

static func publish(art,state:Vector4):
 if not art.has_meta("paint_parts"):return
 # The rest-frame floor and panel offset keep stains below the beltline,
 # even when doors rotate or a damaged panel changes mesh resolution.
 var hubs=art.get_meta("contact_hubs",[])
 var floor_y=-.49
 if not hubs.is_empty():
  floor_y=0.
  for hub in hubs:floor_y+=art.to_local(hub[0].global_position).y-hub[1]
  floor_y/=hubs.size()
 for path in art.get_meta("paint_parts"):
  var group=path.get_slice("/",0)
  var kind=path.get_slice("/",1)
  if kind not in ["paint","alloy","tyre","glass"] or group.begins_with("Driver") or group.ends_with("Chest") or group=="Steering":continue
  var obj=art.get_meta("paint_parts")[path]
  if not is_instance_valid(obj):continue
  if not obj.mesh:continue
  var pivot=obj.get_parent().position
  var frame=Vector4(pivot.x,pivot.y,pivot.z,floor_y)
  var active=maxf(state.x,state.y)>.035
  var existing=obj.get_surface_override_material(0)
  var own=obj.get_meta("grime_material") if obj.has_meta("grime_material") else null
  var base=obj.mesh.surface_get_material(0)
  if own and existing!=own:
   Finish.untrack(own)
   obj.remove_meta("grime_material")
   if obj.has_meta("grime_prior"):obj.remove_meta("grime_prior")
   own=null
  if active and base is ShaderMaterial and base.shader in [Finish.Coat,Finish.Glass,Finish.Rubber]:
   if own==null:
    var source=existing if existing is ShaderMaterial else base
    own=source.duplicate()
    Finish.track(own)
    obj.set_meta("grime_material",own)
    if existing:obj.set_meta("grime_prior",existing)
    obj.set_surface_override_material(0,own)
   own.set_shader_parameter("road_grime",state)
   own.set_shader_parameter("grime_frame",frame)
  elif own:
   obj.set_surface_override_material(0,obj.get_meta("grime_prior") if obj.has_meta("grime_prior") else null)
   Finish.untrack(own)
   obj.remove_meta("grime_material")
   if obj.has_meta("grime_prior"):obj.remove_meta("grime_prior")
  # Crash skins, flat tyres and laminated glass already own independent
  # materials. Preserve their current damage and publish the same mask.
  var damaged=obj.material_override
  if damaged is ShaderMaterial:
   var supported=false
   for uniform in damaged.shader.get_shader_uniform_list():
    if uniform.name=="road_grime":supported=true;break
   if supported:
    damaged.set_shader_parameter("road_grime",state if active else Vector4.ZERO)
    damaged.set_shader_parameter("grime_frame",frame)
 art.set_meta("road_grime_state",state)

static func dematerialize(art,state):
 # Keep the logical dirt when a vehicle leaves the active radius but give
 # the renderer its original shared materials back.
 publish(art,Vector4.ZERO)
 art.set_meta("road_grime_state",state)

func add_mark(g,a:Vector3,b:Vector3,width:float,strength:float,mud:bool):
 var delta=b-a
 delta.y=0.
 if delta.length()<.15 or delta.length()>2.1:return
 a.y=g.tyre_height(a.x,a.z)+.014
 b.y=g.tyre_height(b.x,b.z)+.014
 var f=(b-a).normalized()
 var side=Vector3.UP.cross(f).normalized()
 var normal=f.cross(side).normalized()
 if normal.y<0.:normal=-normal
 var xf=Transform3D(Basis(side*width,normal,f*(a.distance_to(b)+.045)),(a+b)*.5)
 var colour=Color(.21,.125,.066,strength*.67) if mud else Color(.025,.025,.024,strength*.82)
 var row={"xf":xf,"color":colour,"age":0.,"life":25. if mud else 52.}
 if marks.size()<LIMIT:
  marks.append(row)
 else:
  marks[cursor]=row
  cursor=(cursor+1)%LIMIT

func draw_marks(dt,rain):
 var n=0
 for row in marks:
  row.age+=dt*(1.+rain*1.8)
  if row.age>=row.life:continue
  var col:Color=row.color
  col.a*=1.-smoothstep(row.life*.24,row.life,row.age)
  track_mesh.set_instance_transform(n,row.xf)
  track_mesh.set_instance_color(n,col)
  n+=1
 track_mesh.visible_instance_count=n
 track_node.visible=n>0
 if marks.size()>=LIMIT and n==0:
  marks.clear()
  cursor=0

func tick(g,dt):
 elapsed+=dt
 if elapsed<UPDATE:return
 var step=minf(elapsed,.35)
 elapsed=0.
 time+=step
 var rain=clampf(g.weather_amount,0.,1.)
 var seen={}
 for art in g.get_tree().get_nodes_in_group("road_contacts"):
  if not is_instance_valid(art) or not art.is_visible_in_tree() or art.global_position.distance_squared_to(g.pos)>65.*65.:continue
  var id=art.get_instance_id()
  seen[id]=true
  var slot=slot_for(g,art)
  var r=runtime.get(id)
  var hubs=art.get_meta("contact_hubs",[])
  if hubs.is_empty():continue
  if r==null:
   var initial:Vector4=saved.get(slot,art.get_meta("road_grime_state",Vector4.ZERO))
   r={"art":weakref(art),"p":art.global_position,"speed":0.,"state":initial,"wheels":{},"published":Vector4.INF}
   runtime[id]=r
  var delta=art.global_position-r.p
  delta.y=0.
  r.p=art.global_position
  var length=delta.length()
  var speed=length/step
  if speed>34.:r.wheels.clear();r.speed=0.;continue
  var decel=maxf(0.,(r.speed-speed)/step)
  r.speed=speed
  var side=art.global_basis.x
  side.y=0.
  var slip=absf(delta.dot(side.normalized()))/step
  var sk=skid_strength(speed,decel,slip)
  var soil=0.
  var wet=0.
  var grounded=0
  for h in hubs:
   var wheel=h[0]
   if not is_instance_valid(wheel):continue
   var p=wheel.global_position
   var height=g.tyre_height(p.x,p.z)
   var wid=wheel.get_instance_id()
   var previous=r.wheels.get(wid,p)
   r.wheels[wid]=p
   if absf(p.y-h[1]-height)>.25:continue
   grounded+=1
   var road=g.road_distance(p.x,p.z)
   var loose=.025+.975*smoothstep(2.65,3.8,road)
   var moisture=maxf(maxf(g.monsoon.pool(p.x,p.z),g.monsoon.film*.67),rain*.6)
   if g.monsoon.paddy(g,p):
    loose=1.
    moisture=maxf(.7,moisture)
   if g.deck_at(p.x,p.z)!=null:loose=.015
   soil+=loose
   wet+=moisture
   if speed>2.8 and road<3.35 and (sk>.13 or r.state.y>.2):
    var muddy=r.state.y>.2 and sk<.35
    var amount=clampf(r.state.y*(1.-moisture*.35)*.72 if muddy else sk*(1.-moisture*.45),0.,1.)
    if amount>.1:add_mark(g,previous,p,clampf(h[2],.09,.31),amount,muddy)
  if grounded:
   soil/=grounded
   wet/=grounded
  r.state=integrate(r.state,length if grounded else 0.,soil,wet,rain,step)
  if slot!="":saved[slot]=r.state
  # Quantize change to avoid hundreds of redundant uniform writes every tick.
  var q=Vector4(snappedf(r.state.x,.025),snappedf(r.state.y,.025),snappedf(r.state.z,.05),snappedf(r.state.w,.05))
  if q!=r.published:
   publish(art,q)
   r.published=q
 for id in runtime.keys():
  if not seen.has(id):
   var r=runtime[id]
   var art=r.art.get_ref()
   if is_instance_valid(art):dematerialize(art,r.state)
   runtime.erase(id)
 draw_marks(step,rain)
