extends "res://shared_game.gd"

func person(pos,shirt:Color,skirt:Color,hair_style=0,female=false,ang=0.,spec=null):
 var model=super.person(pos,shirt,skirt,hair_style,female,ang,spec)
 if distance_lod.safe and not distance_lod.desktop_safe:
  _distant_portrait(model)
 return model

# On a small recovery canvas a face at 12 m is only a few pixels across.
# Keep the actual hair, skin colour and silhouette, but skip the individual
# corneas, eyelids and mouth meshes. Visibility is per camera (also mirrors).
func _distant_portrait(model):
 var face=model.head.get_node("Portrait")
 var reach=12.
 face.visibility_range_end=reach
 for detail in face.find_children("*","GeometryInstance3D",true,false):
  detail.visibility_range_end=reach
 var profile=model.profile
 var outline=preload("res://portrait.gd")
 var previous=[]
 for height in [-.02,.012,.07,.126,.19,.25,.30,.323]:
  var row=[]
  for i in 12:
   row.append(outline.scalp(profile,height,i*TAU/12.))
  if previous:
   for i in 12:
    b.face(previous[i],previous[i-1],row[i-1],row[i],profile.skin)
  previous=row
 for side in [-1.,1.]:
  b.egg(Vector3(.046*side,.15,-.148),Vector3(.019,.01,.011),profile.skin.darkened(.7),5,3)
 var distant=b.flush(model.head)
 distant.name="DistantPortrait"
 distant.scale=face.scale
 distant.visibility_range_begin=reach
 # Match the visibility switch point even with different face proportions.
 distant.custom_aabb=face.get_aabb()

# Avoid the procedural plaster fragment shader on WebGL. Multiply the
# authored vertex colours by one shared, mipmapped tile in world space.
func make_plaster(_code):
 var grain=FastNoiseLite.new()
 grain.seed=143
 grain.frequency=.11
 grain.fractal_octaves=4
 var tile=grain.get_seamless_image(256,256)
 var pixels=tile.get_data()
 for i in pixels.size():pixels[i]=209+int(pixels[i]*.18)
 tile=Image.create_from_data(256,256,false,Image.FORMAT_L8,pixels)
 tile.generate_mipmaps()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 mat.roughness=.84
 mat.albedo_texture=ImageTexture.create_from_image(tile)
 mat.uv1_triplanar=true
 mat.uv1_world_triplanar=true
 mat.uv1_scale=Vector3.ONE*.45
 return mat

# Keep the terrain streaming and camera ramp from the mobile base when
# loading the shared game script instead of the older compiled game.gdc.
func finish_terrain(staging_web):
 await survey.stream(self,startup_progress)
 stream_terrain=survey.streaming
 if staging_web:
  var far_plane=cam.far
  var gradual=distance_lod.phone or distance_lod.safe
  if gradual:cam.far=20.
  get_viewport().disable_3d=false
  if gradual:
   for reach in [44.,far_plane]:
    await RenderingServer.frame_post_draw
    await get_tree().process_frame
    cam.far=reach

# The village has just enabled 3D behind the loading screen. Compile the
# weather passes without submitting the entire district in the same frame.
func _prime_weather():
 if not OS.has_feature("web"):
  await super._prime_weather()
  return
 var normal_range=cam.far
 cam.far=4.
 await super._prime_weather()
 for distance in [16.,44.,normal_range]:
  cam.far=distance
  await RenderingServer.frame_post_draw

# When the renderer falls behind, the physics step cap discards elapsed time.
# Keep the boarding animation moving without enlarging any collision step.
var boarding_clock=0
var previous_elapsed=-1.
var step_credit=0.
func boarding_pose(dt):
 if distance_lod.web and (distance_lod.phone or distance_lod.safe) and not board.is_empty():
  var now=Time.get_ticks_usec()
  if board.elapsed>0. and board.elapsed==previous_elapsed:
   var gap=(now-boarding_clock)*.000001
   # No time jump when the browser resumes after being backgrounded.
   if gap<.5:
    step_credit=clampf(step_credit+gap-dt,-dt,.15)
    if step_credit>dt*Engine.max_physics_steps_per_frame:
     dt+=step_credit
     step_credit=0.
   else:step_credit=0.
  else:step_credit=0.
  boarding_clock=now
  previous_elapsed=board.elapsed+dt
 super.boarding_pose(dt)

# Guide the player to the closest usable table in the shared layout.
func update_goal():
 super.update_goal()
 if objective=="Choose a free bench":
  var place=cafe.nearest_seat(self)
  if not place.is_empty():goal_pos=place.approach
