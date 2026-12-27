extends RefCounted

# A positive X offset is on the driver's LEFT in fleet artwork. All these
# mounts are local to the art node (not to the bus physics origin). The
# second vector gives glass size. Positions are from the coachwork models.
const BUS=[Vector3(1.412,2.083,3.139),Vector2(.111,.227)]
const TRUCK=[Vector3(1.215,1.591,2.177),Vector2(.089,.241)]
const FIT={
 "jeep":[Vector3(.840,.986,.462),Vector2(.110,.110)],
 "taxi":[Vector3(.898,.613,.654),Vector2(.100,.100)],
 "saloon":[Vector3(.830,.584,.593),Vector2(.111,.063)],
 "auto":[Vector3(.618,.742,.704),Vector2(.098,.101)],
 "pinkauto":[Vector3(.6566,1.057,.772),Vector2(.099,.132)],
 "matador":[Vector3(1.021,.974,1.809),Vector2(.104,.172)],
 "bus":BUS,"privatebus":BUS,"lorry":TRUCK,"goods":TRUCK,
 "classic":[Vector3(1.215,1.592,2.179),Vector2(.113,.224)],
 "bullet":[Vector3(.335,1.248,.278),Vector2(.109,.109)],
 "scooter":[Vector3(.319,1.186,.389),Vector2(.094,.094)]}
const RIGHT_ONLY=["taxi","saloon","auto"]
const SIZE=Vector2i(224,128)
const LENS_LAYER=1<<19
const BOTH=3
var vehicle
var key=""
var views=[]
var cameras=[]
var lenses=[]
var requested=-1
var elapsed=0.
var turn=0
var ready=0
var enabled=false
var last_frame=-1
var shader:Shader
var last_size=Vector2.ZERO
var rim=PackedVector2Array()
var reflected=PackedVector2Array()
var tint=PackedColorArray([Color.WHITE])

func _outline(width,high):
 # Reversed U coordinates map the driver's left to screen left, while
 # preserving height. Fit the feed inside a rounded enamel bezel.
 if last_size==Vector2(width,high):return
 last_size=Vector2(width,high)
 rim.clear()
 reflected.clear()
 var radius=9.
 for i in 4:
  var centre=Vector2(width-radius if i==0 or i==3 else radius,high-radius if i<2 else radius)
  for j in 6:
   var point=centre+Vector2.from_angle((i+j*.2)*PI*.5)*radius
   rim.append(point)
   reflected.append(Vector2(1.-point.x/width,point.y/high))

func _vehicle(g):
 if not g.board.is_empty():return null
 match g.mode:
  "jeep":return g.jeep_art
  "drive":return g.loan.art if g.loan.active else null
  "moto":return g.riding.active.art if g.riding.active and g.riding.active.state=="ride" else null
 return null

func toggle(g):
 var art=_vehicle(g)
 if not art:return false
 _select(art)
 requested=0 if (g.travel_view if requested<0 else requested>0) else 1
 g.message("Rear mirrors on" if requested==1 else "Rear mirrors off",1.)
 return true

func _select(art):
 if vehicle==art and (art!=null or key==""):return
 for lens in lenses:
  if is_instance_valid(lens):
   lens.hide()
   lens.queue_free()
 lenses.clear()
 key=art.get_meta(&"fleet_key","") if art else ""
 vehicle=art
 requested=-1
 _disable()

func _disable():
 if not enabled:return
 for view in views:view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 for lens in lenses:
  if is_instance_valid(lens):lens.hide()
 enabled=false
 ready=0
 turn=0
 elapsed=0.

func _build(g):
 # Shared world, separate cameras and no CanvasLayer HUD. Both feeds are
 # reused across vehicles. No CPU readback, texture copy or per-frame mesh.
 shader=Shader.new()
 shader.code="""shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D rear : source_color, filter_linear, repeat_disable;
uniform vec2 crop;
uniform bool round_lens;
void fragment(){
 if(round_lens && length(UV-.5)>.5)discard;
 ALBEDO=texture(rear,vec2(.5)+vec2(-1.,1.)*(UV-.5)*crop).rgb;
}
"""
 for i in 2:
  var view=SubViewport.new()
  view.name="Nearside" if i==0 else "Offside"
  view.size=SIZE
  view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  view.gui_disable_input=true
  view.audio_listener_enable_3d=false
  view.positional_shadow_atlas_size=0
  view.mesh_lod_threshold=4.
  g.add_child(view)
  var cam=Camera3D.new()
  cam.cull_mask=g.cam.cull_mask & ~LENS_LAYER & ~(1<<18) & ~(1<<17)
  cam.near=.085
  cam.far=57.
  cam.fov=38.
  view.add_child(cam)
  cam.current=true
  cameras.append(cam)
  views.append(view)

func _bind():
 var item=FIT[key]
 var span=item[1]
 for i in 2:
  if i==0 and key in RIGHT_ONLY:continue
  var side=1. if i==0 else -1.
  var pivot=vehicle.get_node("Body")
  if key in ["scooter","bullet"]:pivot=vehicle.get_node("Fork")
  elif key in ["taxi","saloon"]:pivot=vehicle.get_node("FrontR")
  var o=item[0]*Vector3(side,1.,1.)
  var yaw=-side*.24 if key=="pinkauto" else (.231 if key=="saloon" else 0.)
  var pitch=-side*.173 if key in ["goods","lorry"] else 0.
  var lens=MeshInstance3D.new()
  lens.layers=LENS_LAYER
  lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  lens.name="LiveRearL" if i==0 else "LiveRearR"
  lens.mesh=QuadMesh.new()
  lens.mesh.size=span
  var mat=ShaderMaterial.new()
  mat.shader=shader
  mat.set_shader_parameter("rear",views[i].get_texture())
  mat.set_shader_parameter("round_lens",key in ["jeep","auto","taxi","scooter","bullet"])
  mat.set_shader_parameter("crop",Vector2(span.x/span.y*SIZE.y/SIZE.x,1.))
  lens.material_override=mat
  lens.hide()
  pivot.add_child(lens)
  lens.transform=Transform3D(Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,PI+yaw),o-(pivot.position if pivot!=vehicle else Vector3.ZERO))
  lenses.append(lens)

func pose(i):
 var side=1. if i==0 else -1.
 var p=FIT[key][0]*Vector3(side,1.,1.)
 var fork=key in ["scooter","bullet"]
 var axis=vehicle.global_transform.orthonormalized()
 # Set the optical centre just outside the casing. Keep the near side
 # of the body near the inner edge of each view as a distance cue.
 if fork:
  var mount=vehicle.get_node("Fork")
  axis.origin=mount.to_global(p-mount.position)
  axis.basis=mount.global_basis.orthonormalized()
 else:axis.origin=vehicle.to_global(p)
 var down=.225 if p.y>1.5 else .158
 var direction=Vector3(.377*side,-down,-1.).normalized()
 var offset=Vector3(side*(.10 if fork or key in ["auto","pinkauto"] else .056),0.,-.05)
 return axis*Transform3D(Basis.looking_at(direction,Vector3.UP),offset)

func tick(g,dt):
 var art=_vehicle(g)
 _select(art)
 if not art or not FIT.has(key) or g.loan.detail!=0 or not (g.travel_view if requested<0 else requested==1):
  _disable()
  return
 if views.is_empty():_build(g)
 if lenses.is_empty():_bind()
 enabled=true
 # Alternate one small view per refresh, with a cheaper cadence when
 # frames are running late. Never request both during a physics catch-up.
 var frame=Engine.get_frames_drawn()
 elapsed+=dt
 if frame==last_frame:return
 var interval=1./(14. if g.distance_lod.average>.024 else 24.)
 if ready==BOTH and elapsed+.00001<interval:return
 last_frame=frame
 elapsed=0. if ready!=BOTH else clampf(elapsed-interval,0.,interval)
 cameras[turn].global_transform=pose(turn)
 views[turn].render_target_update_mode=SubViewport.UPDATE_ONCE
 ready|=1<<turn
 turn=1-turn
 if ready==BOTH:
  for lens in lenses:lens.show()

func draw(h):
 if not enabled or ready!=BOTH or h.g.dialogue!="" or _vehicle(h.g)!=vehicle:return
 var width=roundf(clampf(h.size.x*.155,176.,256.))
 var high=roundf(width*SIZE.y/SIZE.x)
 var top=roundf(clampf(h.size.y*.435-high*.5,208.,h.size.y-high-215.))
 _outline(width,high)
 for i in 2:
  var x=32. if i==0 else h.size.x-width-32.
  var frame=Rect2(x,top,width,high)
  h.box(Rect2(x,top+3,width,high).grow(7.),h.shadow,15)
  h.box(frame.grow(5.),Color("8a9387"),10)
  h.box(frame.grow(4.),h.ink,9)
  h.draw_set_transform(frame.position)
  h.draw_polygon(rim,tint,reflected,views[i].get_texture())
  h.draw_set_transform(Vector2.ZERO)
  var badge=Vector2(x+5. if i==0 else x+width-31.,top+high-27.)
  h.box(Rect2(badge,Vector2(26.,22.)),h.panel,5)
  h.line_text(badge.x+13.,badge.y+16.,"L" if i==0 else "R",14,h.gold,null,true)
