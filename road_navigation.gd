extends RefCounted
# Navigation follows the same centreline graph that the paper map draws.
# Arrows are fixed to the road, not to the car. They do not cast shadows or
# introduce collisions. A single small instance batch covers the visible run.
const LIMIT=4
var remaining=0.
var instruction=""
var signs:MultiMeshInstance3D
var visible_hint=false
var destination=Vector2.INF
var label=""
var cue=""
var heading=Vector2.UP
var arrived=false
var priority=""
var radius=4.
var timer=0.
var segment=0
var progress=0.
var approach=0.
var start=Vector2.INF
var last_sign=-1
var on_road=false

func context(g):
 if g.passengers.chosen:return g.passengers.chosen.kind
 if g.hailed:return "hail"
 if g.passengers.selected>=0 and g.mode=="foot":return "trip"+str(g.passengers.selected)
 return ""

func target(a):
 var g=a.g
 var trip=context(g)
 if priority!=trip:priority=""
 if a.pin!=Vector2.INF and (trip=="" or priority==trip):
  return [a.pin,a.pin_name,1.2 if a.pin_name==g.stalls.guided else 9.]
 var pos=a.planar(g.goal_pos)
 if g.trails.book.has("tiffin") and g.task.begins_with("TIFFIN RUN"):return [pos,g.trails.destination(),3.]
 if trip=="jeep":
  if g.mode=="jeep":return [a.planar(g.passengers.chosen.dest),"School gate",5.2]
  return [a.planar(g.jeep.global_position),"Balan’s jeep",3.]
 if trip=="hail":return [pos,"Meet "+g.hailed.driver,2.]
 if g.mode=="foot" and (trip=="boat" or g.passengers.selected>=0):
  if g.task.begins_with("TRIPS"):return [pos,"Home",4.]
  if g.passengers.selected==0:return [a.planar(g.passengers.riders[0].home),"Balan at the banyan",2.2]
  return [pos,"Bus stop" if g.passengers.selected==2 else "Canoe",3.]
 if g.task.begins_with("TEA RUN"):
  var who="Chayakada"
  if g.tea:who=g.objective.trim_prefix("Take hot tea to ") if g.objective.begins_with("Take hot tea to ") else "Home"
  return [pos,who,3.]
 var names={"CHACKO’S DELIVERY":"Market","ACROSS THE BRIDGE":"Post office","BY HAND":"School"}
 if names.has(g.task):return [pos,names[g.task],4.]
 return [Vector2.INF,"",0.]

func hide():
 visible_hint=false
 if signs:signs.hide()

func tick(a,dt):
 var g=a.g
 var menu=g.show_map or g.viewer!=null or g.frozen or g.help or g.wardrobe!=null or g.playback.opened or g.dialogue!=""
 var inside=g.in_house or g.cafe.menu.active or g.cafe.locked() or g.chaya.active
 if menu or inside or g.groves.holding or g.mode in ["fish","hen","boat","bus","ride"] or g.swimming.wet:
  hide()
  timer=0.
  return
 timer-=dt
 if timer>0.:return
 timer=.10
 refresh(a,false)

func refresh(a,chart):
 var g=a.g
 var p=a.planar(g.pos)
 var goal=target(a)
 var changed=goal[0]!=destination or label!=goal[1]
 destination=goal[0]
 label=goal[1]
 radius=goal[2]
 if destination==Vector2.INF:
  if changed or chart:a.route.clear()
  hide()
  return
 var d=p.distance_to(destination)
 arrived=d<=radius
 if label=="School gate" and g.mode=="jeep" and g.passengers.chosen:
  arrived=g.passengers.at_school(g.passengers.chosen)
 var r=a.route
 # Replot on a missed turn or a new waypoint. On the road, projecting
 # onto a handful of segments advances the instructions without an A* call.
 var replan=chart or changed or start==Vector2.INF
 if not replan and not r.route.is_empty():
  locate(r,p)
  replan=approach>5. and (on_road or start.distance_to(p)>9.)
 elif not replan:replan=start.distance_to(p)>6.
 if replan:
  start=p
  segment=0
  progress=0.
  last_sign=-1
  r.plot(g,p,destination)
  if not r.route.is_empty():locate(r,p)
 on_road=not r.route.is_empty() and approach<=5.
 heading=p.direction_to(destination)
 var near=d<9. or r.route.is_empty() or r.metres-progress<3.
 cue=a.measure(d)+"  ·  Destination"
 if arrived:cue="Arrived"
 elif not near:
  var end=r.route[-1].distance_to(destination)
  var left=r.metres-progress+end
  if not on_road:
   heading=p.direction_to(r.route[segment])
   cue="Join road in "+a.measure(approach)
  else:
   heading=p.direction_to(r.route[mini(segment+3,r.route.size()-1)])
   cue="Ahead  ·  "+a.measure(left)
   for turn in r.turns:
    var gap=turn[0]-progress
    if gap<-.2:continue
    cue=turn[1]+(" now" if gap<4. else " in "+a.measure(gap))+"  ·  "+a.measure(left)
    break
 remaining=d if near or arrived else maxf(0.,r.metres-progress)+r.route[-1].distance_to(destination)+(0. if on_road else approach)
 instruction=cue.get_slice("  ·  ",0)
 if near and not arrived:instruction="To destination"
 if instruction=="Ahead":instruction="Continue straight"
 if chart:
  hide()
  return
 visible_hint=not arrived or a.pin==destination
 if near or arrived or approach>45.:
  if signs:signs.hide()
 else:
  if not signs:build(g)
  if last_sign!=segment:paint(g,r)
  signs.visible=signs.multimesh.visible_instance_count>0

func locate(r,p):
 var best=INF
 for i in range(maxi(0,segment-4),mini(segment+14,r.route.size()-1)):
  var v=r.route[i]
  var q=Geometry2D.get_closest_point_to_segment(p,v,r.route[i+1])
  var gap=p.distance_squared_to(q)
  if gap<best:
   best=gap
   progress=r.station[i]+v.distance_to(q)
   segment=i
 approach=sqrt(best)

func build(g):
 signs=MultiMeshInstance3D.new()
 signs.name="RoadGuidance"
 signs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 var mesh=ImmediateMesh.new()
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform bool moving = true;
varying vec2 road;
varying vec2 phase_fade;
void vertex() {
 road = VERTEX.xz;
 phase_fade = INSTANCE_CUSTOM.xy;
}
void fragment() {
 // Local -Z points towards the destination. Carry the light across bends.
 float phase = phase_fade.x + road.y / 18.0;
 float pulse = moving ? pow(0.5 + 0.5*cos(6.283185*(phase + TIME*0.75)),4.0) : 0.0;
 float x = abs(road.x);
 float y = road.y - x*0.78;
 float edge = max(min(abs(y+0.85)-0.205,abs(y-0.04)-0.155),x-0.80);
 float aa = clamp(fwidth(edge)*0.55,0.008,0.15);
 vec3 ink = vec3(0.015,0.09,0.12);
 vec3 fill = mix(vec3(0.06,0.96,0.80),vec3(1.0,0.82,0.22),pulse);
 fill = mix(fill,vec3(1.0),0.72*smoothstep(-0.10,-0.025,edge));
 ALBEDO = mix(fill,ink,smoothstep(-aa,aa,edge));
 ALPHA = (1.0-smoothstep(0.105-aa,0.105+aa,edge))*phase_fade.y;
}
"""
 mat.set_shader_parameter("moving",g.get_meta(&"route_motion",true))
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,mat)
 # Lift the nose slightly so the chevrons read at a low driving angle.
 for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
  mesh.surface_add_vertex(Vector3(v.x,(1.-v.y)*.09,v.y*1.25))
 mesh.surface_end()
 batch.mesh=mesh
 batch.instance_count=LIMIT
 batch.visible_instance_count=0
 signs.multimesh=batch
 g.add_child(signs)

func above(g,p):
 return Vector3(p.x,g.tyre_height(p.x,p.y)+.063,p.y)

func paint(g,r):
 last_sign=segment
 var batch=signs.multimesh
 var n=0
 for i in range(segment+1,mini(segment+30,r.route.size()-1)):
  if r.station[i]-progress>26.:break
  # Anchor spacing to the destination so reroutes do not shift the paint.
  if (r.route.size()-i)%2:continue
  batch.set_instance_transform(n,chevron(g,r,i))
  var phase=fposmod(r.metres-r.station[i],18.)/18.
  batch.set_instance_custom_data(n,Color(phase,1.-smoothstep(1.,4.,n),0.,1.))
  n+=1
  if n==LIMIT:break
 batch.visible_instance_count=n

func chevron(g,r,i):
 var f=r.route[i-1].direction_to(r.route[i+1])
 var p=r.route[i]+Vector2(f.y,-f.x)*1.34
 var centre=above(g,p)
 var forward=above(g,p-f*.57).direction_to(above(g,p+f*.57))
 var side=Vector2(-f.y,f.x)*.76
 var right=above(g,p-side).direction_to(above(g,p+side))
 var frame=Basis(right,right.cross(forward).normalized(),-forward).orthonormalized()
 return Transform3D(frame,centre)
