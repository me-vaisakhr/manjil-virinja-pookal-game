extends RefCounted
# Keep distance and surface choices out of the gameplay clocks. The current
# camera can change while time is paused in Director.
var mammals=preload("res://animal_mammal_lod.gd").new()
var birds=preload("res://animal_bird_lod.gd").new()
var coated={}
var materials=[]
var light=Vector3.INF
var contact_count=0

static func pixel_scale(camera,viewport):
 var size=viewport.get_visible_rect().size
 var axis=size.y if camera.keep_aspect==Camera3D.KEEP_HEIGHT else size.x
 return .5*axis*viewport.scaling_3d_scale/maxf(.001,tan(deg_to_rad(camera.fov*.5)))

func _create_materials():
 var rng=RandomNumberGenerator.new()
 rng.seed=82441
 var noise=PackedByteArray()
 noise.resize(128*128)
 for j in noise.size():noise[j]=rng.randi()&255
 var tile=Image.create_from_data(128,128,false,Image.FORMAT_L8,noise)
 tile.generate_mipmaps()
 var grain=ImageTexture.create_from_image(tile)
 for i in 3:
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://animal_coat.gdshader")
  mat.set_shader_parameter("fibres",grain)
  mat.set_shader_parameter("feather",float(i==1))
  mat.set_shader_parameter("gloss",float(i==2))
  materials.append(mat)
 # Preserve the same weather response across a distance change, including
 # the shared skinned tail. The distant meshes sample the coarser mip levels.
 mammals.coat=materials[0]
 birds.coat=materials[1]

func _coat(root,slot,eyes=[]):
 if not is_instance_valid(root) or coated.has(root):return
 coated[root]=true
 for node in root.find_children("*","MeshInstance3D",true,false):
  if not node.mesh or node.has_meta(&"a9_proxy") or node.has_meta(&"a9_contact"):continue
  # Keep custom shaders, transparent meshes and future authored materials.
  if node.material_override or node.mesh.get_surface_count()!=1:continue
  var mat=node.get_active_material(0)
  if mat is StandardMaterial3D and mat.vertex_color_use_as_albedo and mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and not mat.albedo_texture:
   node.material_override=materials[2 if node in eyes else slot]

func update(g):
 if not is_instance_valid(g.cam):return
 var scale=pixel_scale(g.cam,g.get_viewport())
 if not "atmosphere" in g or not "fauna" in g or not g.fauna or not "herd" in g.fauna:return
 if materials.is_empty():_create_materials()
 mammals.update(g,scale)
 birds.update(g,scale)
 if "village_dog" in g and g.village_dog and g.village_dog.rig:
  var dog=g.village_dog.rig
  # Director moves the camera while pose() and the village clock are paused.
  if "cinema" in g and g.cinema.active:
   if dog.root.visible:dog.form.detail(g.cam,dog.root)
   for actor in g.fauna.herd:
    if actor.has("dog") and actor.root.visible:actor.dog.form.detail(g.cam,actor.root)
  _coat(dog.root,0,dog.eyes)
 for r in g.fauna.herd:
  if r.has("root"):_coat(r.root,0,r.dog.eyes if r.has("dog") else r.get("eyes",[]))
 if "wildlife" in g and g.wildlife and "village" in g.wildlife:
  for r in g.wildlife.village.flock:_coat(r.body,1)
 if "egret_flock" in g:
  for r in g.egret_flock:_coat(r.body,1)
 var sky=g.atmosphere
 var current=Vector3(sky.daylight,sky.cloud,g.weather_amount)
 if current.distance_squared_to(light)<.000025:return
 light=current
 for mat in materials:
  mat.set_shader_parameter("daylight",light.x)
  mat.set_shader_parameter("overcast",light.y)
  mat.set_shader_parameter("wetness",light.z)

func _mammal(g,batch,r,canine):
 var node=r.root
 if not is_instance_valid(node) or not node.is_visible_in_tree():return
 var p=node.global_position
 var h=node.global_basis.y.length()*(.70 if canine else 1.)
 var d2=p.distance_squared_to(batch.eye)
 var reach=clampf(h*18.,3.8,14.)*(.80 if batch.compact else 1.)
 if d2>reach*reach or g.cam.is_position_behind(p):return
 var floor_y=g.surface_height(p.x,p.z)
 if absf(p.y-floor_y)>.2*h+.035:return
 var rest=r.down if canine else r.nap
 var grade=batch.surface(g,Vector3(p.x,floor_y,p.z),false)
 p.y=floor_y+.009
 var gain=1.-smoothstep(.64*reach,reach,sqrt(d2))
 var axis=node.global_basis.x
 batch.place(p,axis,grade,h*(1.08+.17*rest),h*2.01,(.39+.25*rest)*gain)
 if d2>h*h*65. or rest>.85:return
 # The foot pivot is above the tread. Use the actual paw height above the
 # local floor to release the shadow on the swing portion of the stride.
 for leg in r.legs:
  var foot=leg.paw if canine else leg.foot
  var q=foot.global_position
  var ground=g.surface_height(q.x,q.z)
  var gap=(q.y-ground)/h
  var strength=1.-smoothstep(.11,.225,gap)
  if strength<=0. or gap<-.09:continue
  q.y=ground+.012
  batch.place(q,axis,grade,.35*h,.52*h,.76*gain*strength)

func contacts(g,batch):
 contact_count=0
 if not "fauna" in g or not g.fauna or not "herd" in g.fauna:return
 var start=batch.used
 var budget=batch.budget
 batch.budget=mini(budget,start+(16 if batch.compact else 32))
 if "village_dog" in g and g.village_dog and g.village_dog.rig:_mammal(g,batch,g.village_dog.rig,true)
 for r in g.fauna.herd:
  if batch.used>=batch.budget:break
  if r.has("root"):_mammal(g,batch,r.get("dog",r),r.has("dog"))
 if "wildlife" in g and g.wildlife and "village" in g.wildlife:
  for b in g.wildlife.village.flock:
   if batch.used>=batch.budget:break
   var u=b.body
   if not u.visible or b.get("wire",false) or b.flight>0.:continue
   var q=u.global_position
   var d2=q.distance_squared_to(batch.eye)
   if d2>25. or g.cam.is_position_behind(q):continue
   var y=g.surface_height(q.x,q.z)
   if absf(q.y-y-b.feet)>.044:continue
   q.y=y
   var size=.39 if b.kind==2 else .21
   batch.place(q+Vector3.UP*.008,u.global_basis.x,batch.surface(g,q,false),size*1.52,size*2.43,.54*(1.-smoothstep(12.,25.,d2)))
 batch.budget=budget
 contact_count=batch.used-start
