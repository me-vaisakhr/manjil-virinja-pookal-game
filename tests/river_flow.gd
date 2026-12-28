# godot --headless --script tests/river_flow.gd -- --stream-terrain --phone
extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var mat=g.water_mat
 var facets=mat.get_shader_parameter("facets").get_image()
 if facets.get_width()!=256 or facets.get_format()!=Image.FORMAT_RG8 or not facets.has_mipmaps():
  return fail("Missing filtered ripple slopes")
 var waves=[mat.get_shader_parameter("swell_a"),mat.get_shader_parameter("swell_b"),mat.get_shader_parameter("swell_c")]
 var chop=mat.get_shader_parameter("chop")
 var error=0.
 # Forward-displace the lattice with the shader uniforms. Sample each
 # world point as a boat or fishing float would, including distant reaches.
 for i in 1200:
  var t=i*.27
  var base=Vector2(28.+sin(t)*8.,-950.+i*1.58)
  var point=base
  var level=-.225
  for wave in waves:
   var k=Vector2(wave.x,wave.y)
   var phase=k.dot(base)-wave.z*t
   point+=k.normalized()*chop*wave.w*cos(phase)
   level+=wave.w*sin(phase)
  error=maxf(error,absf(level-g.wave_height(Vector3(point.x,0.,point.y),t)))
 if error>.00025:return fail("Floating object separated from wave by %s metres"%error)
 print("PASS 1200 wave samples, maximum analytic height error ",error," m")
 # Use an actual daylight storm in the slower weather cycle.
 g.day=3
 for minute in [550.,725.,1439.]:
  g.mins=minute
  g.update_sky()
  if (minute==550.)!=g.raining:return fail("Missing daytime storm or unexpected rain")
  g.river_life.update(g)
  if g.river_life.lilies.get_shader_parameter("swell_a")!=waves[0] or g.river_life.lilies.get_shader_parameter("clock_s")!=g.water_clock:
   return fail("Lily motion drift")
  var player=mat.get_shader_parameter("hull_a")
  if Vector2(player.x,player.y).distance_to(Vector2(g.canoe.position.x,g.canoe.position.z))>.001:
   return fail("Contact shade left the hull")
  if mat.get_shader_parameter("vapour")!=g.atmosphere.sky_material.get_shader_parameter("vapour"):
   return fail("River must share cloud texture")
  for surface in [mat,g.river_life.bed,g.river_life.reeds]:
   if not surface.get_shader_parameter("sun_dir").is_equal_approx(g.atmosphere.sun_axis):
    return fail("Mismatched solar path")
  var beam=g.river_life.bed.get_shader_parameter("beam")
  if (beam>.1)!=(minute==725.):return fail("Underwater focus in storm or darkness")
 print("PASS Sky and subsurface lighting at noon, in rain and at night")
 var strips=0
 var samples=0
 var joins=0
 var intervals=0
 var end_rows={}
 var turns=Vector2.ZERO
 var peak=0.
 var deepest=0.
 for strip in g.get_children():
  if not (strip is MeshInstance3D and strip.material_override==g.water_mat):continue
  strips+=1
  var data=strip.mesh.surface_get_arrays(0)
  var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  if vertices.size()!=65*39 or data[Mesh.ARRAY_INDEX].size()!=64*38*6:
   return fail("River resolution changed")
  intervals+=64
  var flow=data[Mesh.ARRAY_COLOR]
  if flow==null or flow.size()!=vertices.size():return fail("Missing flow map")
  var length_z=strip.mesh.get_aabb().size.z
  for i in vertices.size():
   var p=vertices[i]+strip.position
   var c:Color=flow[i]
   # Compare the two copies of each shared edge including the map bytes.
   if is_equal_approx(absf(vertices[i].z),length_z*.5):
    if end_rows.has(p):
     joins+=1
     if end_rows[p]!=c:return fail("Flow seam at "+str(p))
    else:end_rows[p]=c
   elif i%7:continue
   var velocity=Vector3((c.r*255.-128.)/63.,0.,1.)*c.g
   var expected=g.current_at(p)/g.river_speed
   # One byte of speed precision and half a slope step.
   if absf(velocity.x-expected.x)>.016 or absf(velocity.z-expected.z)>.004:
    return fail("Current mismatch at %s, got %s expected %s"%[p,velocity,expected])
   if absf(c.b*2.-g.river_depth(p.x,p.z))>.008:
    return fail("River depth mismatch at "+str(p))
   peak=maxf(peak,velocity.z)
   deepest=maxf(deepest,c.b*2.)
   turns.x=minf(turns.x,velocity.x)
   turns.y=maxf(turns.y,velocity.x)
   samples+=1
 if strips!=48 or intervals!=3072 or joins!=47*39:return fail("Incomplete river strips or edge rows")
 if turns.x>-.2 or turns.y<.2 or peak<.99 or deepest<1.96:return fail("Flow map lost bends, midstream speed or depth")
 print("PASS ",samples," surveyed flow and depth samples, ",joins," matched edge vertices across ",strips," strips")
 quit()

func fail(message):
 printerr(message)
 quit(1)
