extends RefCounted
# Only an explicit request in Director builds a depth pass. The village clock
# is paused there, so the subject and its clearance are selected once.
const SOLID=1|2|4|32
const RANGE=10.
var panel:MeshInstance3D
var material:ShaderMaterial
var target={}
var previous={}
var label:Label
var notice=""

func supported(g):
 return not (g.atmosphere.compact or OS.has_feature("mobile") or ("phone" in g.distance_lod and g.distance_lod.phone))

func show_at(g,distance:float,margin:float=-1.):
 if not is_instance_valid(panel):
  panel=MeshInstance3D.new()
  panel.name="Director animal lens"
  var quad=QuadMesh.new()
  quad.size=Vector2(2.,2.)
  panel.mesh=quad
  panel.layers=1<<18 # excluded by rear-view cameras
  panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  panel.extra_cull_margin=100000.
  material=ShaderMaterial.new()
  material.shader=preload("res://animal_focus.gdshader")
  material.render_priority=-126
  panel.material_override=material
  g.cam.add_child(panel)
 var behind=margin if margin>=0. else clampf(distance*.18,.16,.82)
 material.set_shader_parameter("sharp_until",maxf(.05,distance+behind))

func clear():
 if is_instance_valid(panel):
  panel.hide()
  panel.queue_free()
 panel=null
 material=null
 target={}
 previous={}
 notice=""

func hint(g,c):
 if not c.active or not c.guide or not supported(g):
  if is_instance_valid(label):label.hide()
  return
 if not is_instance_valid(label):
  label=Label.new()
  label.mouse_filter=Control.MOUSE_FILTER_IGNORE
  label.add_theme_color_override("font_color",Color("ffe2a4"))
  label.add_theme_font_size_override("font_size",16)
  var plate=StyleBoxFlat.new()
  plate.bg_color=Color("101d19e8")
  plate.set_content_margin_all(9.)
  plate.set_corner_radius_all(8)
  label.add_theme_stylebox_override("normal",plate)
  c.layer.add_child(label)
  label.position=Vector2(16.,12.)
 var text="F   Focus on nearby animal"
 if target:text=target.title+"   ·   F   Return to player"
 elif notice!="":text=notice
 if label.text!=text:
  label.text=text
  label.reset_size()
 label.show()

func _candidate(g,best,root,at,span,title):
 if not root.is_visible_in_tree():return best
 var distance=at.distance_squared_to(g.actor.global_position)
 if distance>=best.get("distance",RANGE*RANGE):return best
 var eye=g.actor.global_position+Vector3.UP*1.42
 var line=PhysicsRayQueryParameters3D.create(eye,at,SOLID)
 if g.get_world_3d().direct_space_state.intersect_ray(line):return best
 return {"node":root,"at":at,"span":span,"title":title,"distance":distance}

func nearest(g):
 var best={}
 var dog=g.village_dog.rig
 best=_candidate(g,best,dog.root,dog.spine.global_position.lerp(dog.head.global_position,.16),1.38,"Yard dog")
 for r in g.fauna.herd:
  var mid=r.body.global_position.lerp(r.head.global_position,.23)
  var span=r.height*(1.38 if r.get("pup",false) else (2.94 if r.bovine else 2.63))
  best=_candidate(g,best,r.root,mid,span,r.title)
 for b in g.wildlife.village.flock:
  var wader=b.kind==2
  var mid=b.body.global_position+Vector3.UP*(.075 if wader else .015)
  var span=(1.67 if wader else .67)*b.body.scale.y
  best=_candidate(g,best,b.body,mid,span,g.wildlife.village.TYPES[b.kind])
 return best

func toggle(g,c):
 if target:
  c.pivot=previous.pivot
  c.radius=previous.radius
  c.actual_radius=previous.actual
  c.yaw=previous.yaw
  c.elevation=previous.elevation
  c.lens=previous.lens
  c.auto_pan=previous.pan
  g.cam.fov=previous.fov
  g.cam.global_transform=previous.transform
  clear()
  return
 if not supported(g):return
 var animal=nearest(g)
 if animal.is_empty():
  notice="No animal in sight within 10 m"
  return
 # Fit the subject inside the visible matte and prefer a side portrait.
 var size=g.get_viewport().get_visible_rect().size
 var aspect=size.x/maxf(size.y,1.)
 var fit=minf(aspect*.78,1.22*(minf(1.,aspect/2.39) if c.matte else 1.))
 var distance=clampf(animal.span/(2.*tan(deg_to_rad(15.))*maxf(.23,fit)),.85,14.)
 for turn in [1.99,-1.99,2.72,-2.72,1.2,-1.2,0.]:
  var yaw=animal.node.global_rotation.y+turn
  var safe=g.sight.reach(g,animal.at,c.direction(yaw,.17),distance,SOLID|8)
  if safe<distance*.88:continue
  previous={"pivot":c.pivot,"radius":c.radius,"actual":c.actual_radius,"yaw":c.yaw,"elevation":c.elevation,"lens":c.lens,"pan":c.auto_pan,"fov":g.cam.fov,"transform":g.cam.global_transform}
  target=animal
  c.pivot=animal.at
  c.yaw=yaw
  c.elevation=.17
  c.lens=2
  c.auto_pan=false
  c.radius=safe
  c.actual_radius=safe
  g.cam.fov=c.LENSES[2]
  return
 notice="No clear view of the nearest animal"
