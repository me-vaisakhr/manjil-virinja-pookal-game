extends RefCounted
# Only the three nearest sites are sampled. Distances and the blend vary
# across a vehicle, so walking around a parked car does not steer its sky.
const Finish=preload("res://vehicle_finish.gd")
const Sites=preload("res://reflection_points.gd")
const ATLAS="res://art/road_probes.kv"
static var atlas:Texture2D
var points=[]
var centres=PackedVector4Array()
var anchor=Vector2.INF
var slots=Vector4i(-1,-1,-1,-1)
var params={}
var targets=[]

static func texture_map():
 if not atlas:
  var img=Image.new()
  var data=FileAccess.get_file_as_bytes(ATLAS)
  if data.is_empty() or img.load_webp_from_buffer(data)!=OK:return null
  img.generate_mipmaps()
  atlas=ImageTexture.create_from_image(img)
 return atlas

func nearest(where:Vector2):
 var ids=Vector4i(-1,-1,-1,-1)
 var best=Vector4.INF
 for i in points.size():
  var site=points[i]
  var delta=where-Vector2(site.x,site.y)
  var d=delta.length_squared()
  if d>=best.w:continue
  var k=3
  while k>0 and d<best[k-1]:
   best[k]=best[k-1]
   ids[k]=ids[k-1]
   k-=1
  best[k]=d
  ids[k]=i
 return ids

func prepare(g):
 points=Sites.sites(g)
 for i in points.size():
  var site=points[i]
  var y=maxf(0.,g.tyre_height(site.x,site.y))+1.5
  centres.append(Vector4(site.x,y,site.y,i))

func publish(m):
 for key in params:m.set_shader_parameter(key,params[key])

func update(g):
 var level=int(g.water_mat.get_shader_parameter("water_detail"))
 if level<=0:return
 if points.is_empty():prepare(g)
 var pos=Vector2(g.actor.position.x,g.actor.position.z)
 if anchor.distance_squared_to(pos)>.16:
  anchor=pos
  var selected=nearest(pos)
  if selected!=slots:
   slots=selected
   if params.is_empty():
    params.road_probes=texture_map()
    params.probes_ready=params.road_probes!=null
    targets=[g.water_mat]
    for bed in g.floodbeds:targets.append(bed.material_override)
   params.stop_a=centres[slots.x]
   params.stop_b=centres[slots.y]
   params.stop_c=centres[slots.z]
   params.stop_d=centres[slots.w]
   params.stop_range=Vector4(points[slots.x].z,points[slots.y].z,points[slots.z].z,points[slots.w].z)
   Finish.sync(params)
   for material in targets:publish(material)
 var puddles=g.monsoon.reflections
 if puddles and not targets.has(puddles):
  publish(puddles)
  targets.append(puddles)
