extends "res://shared_game.gd"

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
var phone_spawn_far=0.
func finish_terrain(staging_web):
 await survey.stream(self,startup_progress)
 stream_terrain=survey.streaming
 if staging_web:
  var far_plane=cam.far
  var gradual=distance_lod.phone or distance_lod.safe
  if distance_lod.iphone_start:
   # Compile the sky and the empty viewport first. Shadows, road,
   # vehicles and skinning should not all arrive on this first frame.
   phone_spawn_far=far_plane
   var layers=cam.cull_mask
   cam.cull_mask=0
   cam.far=minf(.85,far_plane)
   get_viewport().disable_3d=false
   await RenderingServer.frame_post_draw
   cam.cull_mask=layers
   await RenderingServer.frame_post_draw
   return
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
 if DisplayServer.get_name()=="headless":return
 if distance_lod.iphone_start:
  var target=phone_spawn_far if phone_spawn_far>0. else cam.far
  phone_spawn_far=0.
  cam.far=minf(target,1.5)
  # Prime rain at the same time of day as the saved game. Avoid
  # recompiling the weather later on the first unexpected shower.
  await super._prime_weather()
  if startup_progress.is_valid():await startup_progress.call("Drawing nearby buildings",.982)
  for distance in [3.,5.,8.,12.,18.,target]:
   cam.far=minf(target,distance)
   await RenderingServer.frame_post_draw
   if distance>=target:break
  return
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
