extends "res://original_lobby.gd"

# GL Compatibility compiles a new program when a material first meets a
# different lighting / geometry combination. Render representative views
# behind the existing overlay while the village is paused. Reuse the real
# viewport, cameras and materials without triggering any gameplay events.
func stage(label:String,fraction:float):
 await super.stage(label,fraction)
 # This is the last paused progress event, before the export begins
 # advancing the village. "Welcome to Kadavu" arrives after that.
 if web_loader and label=="Starting village life" and get_tree().paused:
  for child in get_tree().root.get_children():
   if child.has_method("boarding_pose") and child.ready_to_play:
    if child.distance_lod.phone and not child.distance_lod.safe:
     await prime_views(child)
    break

func prime_views(g):
 var camera=g.cam
 var original=camera.global_transform
 var normal_range=camera.far
 # These views need the nearby materials, not all the distant scenery.
 camera.far=12.
 var board=g.chaya.board
 var visible_before=board.visible
 var jeep=g.jeep_art
 var mirror=g.mirrors

 # Exercise the two-sided liquid, foam and splash materials.
 # Build a sample directly so Rajan never starts a job or moves his hands.
 var tea=g.chaya
 var sample=tea.rest[1]
 sample.x=.091
 sample.z=-.352
 sample.y+=.046
 tea.update_liquid(tea.cups[0],0,0.,.004,tea.ML,1.)
 tea.jet(0,tea.FLIGHT+.1,sample)
 board.show()
 camera.global_position=board.to_global(Vector3(-.28,1.45,-1.34))
 camera.look_at(board.to_global(Vector3(0,1.275,-.24)))
 await super.stage("Preparing the tea counter",.991)
 tea.stream.hide()
 board.visible=visible_before
 g.waiter.kitchen.prime(camera,true)
 await super.stage("Warming the griddle",.9915)
 g.waiter.kitchen.prime(camera,false)
 camera.far=26.

 # The view back down the road differs from the spawn view even when
 # the save starts indoors. Cover both directions in separate frames.
 camera.global_transform=original
 camera.rotate_y(PI)
 await super.stage("Looking down the road",.992)
 camera.global_transform=original
 camera.rotate_y(PI*.5)
 await super.stage("Looking down the road",.993)
 camera.global_position=jeep.to_global(Vector3(.1,2.25,-6.4))
 camera.look_at(jeep.to_global(Vector3(0,1.,1.)))
 await super.stage("Preparing the road",.994)
 # A moving jeep exposes scenery beyond the initial bend.
 camera.global_position=jeep.to_global(Vector3(0,2.4,10.))
 camera.look_at(jeep.to_global(Vector3(0,1.,19.)))
 await super.stage("Preparing the road",.995)
 var eye=g.loan.jeep_cab.eye if g.loan.jeep_cab else g.JEEP_SEAT+Vector3(0,.75,.05)
 camera.global_position=jeep.to_global(eye)
 camera.look_at(jeep.to_global(eye+Vector3(0,-.25,1)))
 await super.stage("Preparing the driver’s view",.996)

 # Render one mirror at a time, including its lens shader. Keep the
 # targets for use by the actual vehicle, never run gameplay or drive.
 mirror._select(jeep)
 if mirror.views.is_empty():mirror._build(g)
 if mirror.lenses.is_empty():mirror._bind()
 for i in 2:
  var rear=mirror.cameras[i]
  rear.global_transform=mirror.pose(i)
  # Cover a wider turn than the stationary mirror shows at the kerb.
  var field=rear.fov
  var rear_range=rear.far
  rear.far=18.
  rear.fov=82.
  mirror.views[i].render_target_update_mode=SubViewport.UPDATE_ONCE
  mirror.lenses[i].show()
  await super.stage("Checking the mirrors",.997+i*.001)
  rear.fov=field
  rear.far=rear_range
  mirror.views[i].render_target_update_mode=SubViewport.UPDATE_DISABLED
 for lens in mirror.lenses:lens.hide()
 mirror._select(null)
 camera.global_transform=original
 camera.far=normal_range
