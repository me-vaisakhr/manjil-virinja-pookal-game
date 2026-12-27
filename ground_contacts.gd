extends RefCounted

# Near-field ambient occlusion. One depth-tested batch for the village,
# independent of the sun atlas, including when Smooth switches it off.
const UP=Vector3.UP
const CAP=128
const LIGHT_CAP=64
const SOLE=Vector3(0.,-.061,-.051)
var batch:MultiMeshInstance3D
var marks:MultiMesh
var used=0
var budget=CAP
var compact=false
var eye=Vector3.ZERO
var strength=1.
var animals=preload("res://animal_render.gd").new()

func setup(g):
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
 vec2 d=UV*2.-1.;
 vec2 v=d*d;
 // Rounded rectangles below chassis, ellipses below feet and tyres.
 float r=mix(dot(v,vec2(1.)),dot(v,v),COLOR.r);
 float a=1.-clamp(r,0.,1.);
 ALBEDO=vec3(.012,.009,.008);
 ALPHA=COLOR.a*a*a;
}"""
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 plane.material=mat
 marks=MultiMesh.new()
 marks.transform_format=MultiMesh.TRANSFORM_3D
 marks.use_colors=true
 marks.mesh=plane
 marks.instance_count=CAP
 marks.visible_instance_count=0
 batch=MultiMeshInstance3D.new()
 batch.name="GroundContacts"
 batch.multimesh=marks
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(batch)

func clear():
 if used:
  used=0
  marks.visible_instance_count=0

# A plane through a sampled support point. Clamp the derivative at steps
# rather than stretching a shadow across a vertical riser or a river bank.
static func surface(g,p:Vector3,road:bool)->Vector2:
 var step=.32 if road else .12
 var x=g.tyre_height(p.x+step,p.z) if road else g.surface_height(p.x+step,p.z)
 var z=g.tyre_height(p.x,p.z+step) if road else g.surface_height(p.x,p.z+step)
 var grad=Vector2(x-p.y,z-p.y)/step
 if absf(grad.x)>.45:grad.x=0.
 if absf(grad.y)>.45:grad.y=0.
 return grad

func place(p:Vector3,axle:Vector3,grade:Vector2,width:float,length:float,alpha:float,body=false):
 if used>=budget or alpha<.01:return
 var x=Vector2(axle.x,axle.z).normalized()
 if x.is_zero_approx():return
 var z=Vector2(-x.y,x.x)
 var basis=Basis(Vector3(x.x,x.dot(grade),x.y)*width,UP,Vector3(z.x,z.dot(grade),z.y)*length)
 marks.set_instance_transform(used,Transform3D(basis,p))
 marks.set_instance_color(used,Color(1. if body else 0.,0.,0.,alpha*strength))
 used+=1

func person(g,m):
 if used>=budget or not m or not is_instance_valid(m.root) or not m.root.is_visible_in_tree():return
 var root=m.root
 var p=root.global_position
 var distance=p.distance_squared_to(eye)
 var reach=10. if compact else 16.
 if distance>reach*reach or g.cam.is_position_behind(p):return
 if root.get_parent()==g.feast.group or m.get("ride_active",false) or m.get("lap_mix",0.)>.2:return
 if not m.has("feet") or m.feet.size()!=2:return
 var size=clampf(root.global_basis.y.length(),.45,1.45)
 var alpha=1.-smoothstep(.6*reach,reach,sqrt(distance))
 var floor_y=g.surface_height(p.x,p.z)
 if absf(p.y-floor_y)>.26:return
 p.y=floor_y
 var grade=surface(g,p,false)
 var lift=.019 if g.crossing_at(p.x,p.z) else .009
 # Wide, faint occlusion from the body plus a tight core under each
 # supported sandal. The swing foot loses contact as it leaves the road.
 place(p+UP*lift,root.global_basis.x,grade,1.11*size,.94*size,.32*alpha)
 if compact and distance>49.:return
 for foot in m.feet:
  if not is_instance_valid(foot) or not foot.is_visible_in_tree():continue
  var at=foot.to_global(SOLE)
  var h=g.surface_height(at.x,at.z)
  var gap=at.y-h
  if gap<-.115*size or gap>.23*size:continue
  var support=1.-smoothstep(.018,.19,gap/size)
  at.y=h+lift+.001
  place(at,foot.global_basis.x,grade,.34*size,.56*size,.69*support*alpha)

func tyre(g,hub,radius,width,grade,alpha):
 if not is_instance_valid(hub) or not hub.is_visible_in_tree():return
 var p=hub.global_position
 var h=g.tyre_height(p.x,p.z)
 var drop=hub.get_meta(&"tyre_drop",0.)
 var gap=p.y-h-(radius-drop)
 if gap<-.19 or gap>.28:return
 p.y=h+(.019 if g.crossing_at(p.x,p.z) else .01)
 # Local X follows steering but remains invariant under wheel spin.
 place(p,hub.global_basis.x,grade,.21+width*1.65+drop,.24+radius*1.35+drop,.78*alpha*(1.-smoothstep(.035,.235,gap)))

func vehicle(g,art):
 if not art.is_visible_in_tree():return
 var distance=art.global_position.distance_squared_to(eye)
 var reach=16. if compact else 24.
 if distance>reach*reach:return
 var frame=art.global_transform
 if g.cam.is_position_behind(frame.origin) and distance>36.:return
 var alpha=1.-smoothstep(.68*reach,reach,sqrt(distance))
 var tyres=art.get_meta(&"contact_hubs")
 var hull=art.get_meta(&"contact_hull")
 var p=frame*Vector3(0.,hull.w,hull.z)
 var h=g.tyre_height(p.x,p.z)
 var gap=absf(p.y-h)
 if gap>.6:return
 p.y=h
 var grade=surface(g,p,true)
 var owned=art.get_node_or_null("UnderbodyShade")
 if not owned and gap<.33:
  var power=.39 if tyres.size()>2 else .23
  var lift=.02 if g.crossing_at(p.x,p.z) else .013
  place(p+UP*lift,frame.basis.x,grade,hull.x,hull.y,power*alpha*(1.-smoothstep(.08,.33,gap)),true)
 # The service bus already fits six independent patches to its route.
 if art==g.bus_art and not g.loan.coach:return
 if compact and distance>100.:return
 for item in tyres:tyre(g,item[0],item[1],item[2],grade,alpha)

func update(g):
 if not batch:return
 animals.update(g)
 if g.viewer!=null or g.bedtime.active or g.feast.scene_time>=0.:
  clear()
  return
 eye=g.cam.global_position
 compact=g.atmosphere.compact
 budget=LIGHT_CAP if compact else CAP
 # Avoid crushing the dark side of a directional shadow or a moonlit road.
 strength=(.82 if g.sun.shadow_enabled else 1.)*(1.-.26*g.darkening)
 used=0
 if g.mode in ["foot","fish","hen"] and g.board.is_empty() and not g.swimming.wet and g.swimming.air<=0.:
  person(g,g.hero)
 for art in g.get_tree().get_nodes_in_group(&"road_contacts"):
  if used>=budget/2:break
  vehicle(g,art)
 var cart=g.market_beat.haul.art
 if is_instance_valid(cart.root) and cart.root.is_visible_in_tree() and eye.distance_squared_to(cart.root.global_position)<256.:
  for w in cart.wheels:tyre(g,w,cart.RADIUS,.106,Vector2.ZERO,1.)
 animals.contacts(g,self)
 for i in range(1,g.cast.size()):
  if used>=budget:break
  person(g,g.cast[i])
 for row in g.presence.rows:
  if used>=budget:break
  person(g,row.model)
 marks.visible_instance_count=used
