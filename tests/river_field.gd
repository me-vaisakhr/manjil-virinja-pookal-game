# Run with godot --headless --script tests/river_field.gd
extends SceneTree
const Field=preload("res://river_field.gd")
const SAMPLE=Vector3(28.64,-.22,14.4)
var water_mat:=ShaderMaterial.new()
var velocity:=Vector3.ZERO
var failures:=0

func current_at(_p:Vector3)->Vector3:
 return velocity

func check(ok:bool,label:String):
 if not ok:
  failures+=1
  push_error(label)
 else:print("PASS ",label)

# Peak displacement, its distance from the strike and a radial energy proxy.
func measure(field,p:Vector3)->Vector3:
 var total:=0.
 var peak:=0.
 var radius:=0.
 for i in 160:
  var d:=.05*i
  var h:float=absf(field.height_at(p+Vector3.RIGHT*d))
  if h>peak:
   peak=h
   radius=d
  total+=h*h*d
 return Vector3(peak,radius,total)

func verify(small:bool):
 velocity=Vector3.ZERO
 var f:=Field.new()
 f.tick(self,SAMPLE,1./60.,small)
 f.hit(SAMPLE,-.18,.52)
 f.tick(self,SAMPLE,0.,small)
 var rect:Vector4=water_mat.get_shader_parameter("reactive_rect")
 var tex:ImageTexture=water_mat.get_shader_parameter("reactive_map")
 check(tex!=null and tex.get_width()==(64 if small else 96) and is_equal_approx(rect.w*tex.get_width(),1.),"Resolution and UV scale")
 check(f.height_at(SAMPLE)<-.12 and f.height_at(SAMPLE+Vector3.RIGHT*.74)>.01,"Impulse depresses centre and raises a rim")
 var previous:=measure(f,SAMPLE)
 var initial:=previous.z
 var attenuating:=true
 var spreading:=true
 for i in 8:
  for t in 30:f.tick(self,SAMPLE,1./60.,small)
  var now:=measure(f,SAMPLE)
  if i<5 and absf(now.y-(i+1)*.5*Field.SPEED)>.25:spreading=false
  if now.z>=previous.z:attenuating=false
  if i==6 and now.z>.001*initial:attenuating=false
  previous=now
 check(spreading and attenuating,"Ring speed and energy decay through the outer sponge")
 check(f.height_at(SAMPLE)==0. and water_mat.get_shader_parameter("reactive_rect")==Vector4.ZERO,"Sleep disables material sampling")

 # The same pair of coherent impacts produces the same wave, including
 # cancellation and interference, at different input frame rates.
 var other:=Field.new()
 var side:=SAMPLE+Vector3.LEFT*.62
 f.hit(SAMPLE,-.048,.26)
 f.hit(side,.04,.3)
 f.hit(side,-.04,.3)
 f.hit(SAMPLE,-.024,.26)
 other.hit(SAMPLE,-.072,.26)
 for i in 30:
  f.tick(self,SAMPLE,1./60.,small)
  if i%2==1:other.tick(self,SAMPLE,1./30.,small)
 var error:=0.
 for i in 120:
  var probe:=SAMPLE+Vector3.LEFT*(i*.03)
  error=maxf(error,absf(f.height_at(probe)-other.height_at(probe)))
 check(error<.00001,"Opposite impulses cancel, remaining waves agree at 30 and 60 Hz")

 # Carry an impact through the grid and back. Compare a fixed sample in
 # the moving water to its unadvected counterpart in a stationary patch.
 velocity=Vector3(.12,0,.75)
 for i in 30:f.tick(self,SAMPLE,1./60.,small)
 var flow:=velocity*.5
 velocity=Vector3.ZERO
 for i in 30:other.tick(self,SAMPLE,1./60.,small)
 var moving_sample:=SAMPLE+flow
 var peak:=measure(f,moving_sample)
 var high_error:=0.
 for offset in [Vector3(2.8,0,-1.45),Vector3(-1.2,0,-2.3),Vector3(-2.2,0,2.2),Vector3(1.7,0,1.4),Vector3.ZERO]:
  f.tick(self,moving_sample+offset,0.,small)
  for i in 240:
   var d:=Vector3.RIGHT*(i*.032-3.84)
   high_error=maxf(high_error,absf(f.height_at(moving_sample+d)-other.height_at(SAMPLE+d)))
 check(high_error<.00005 and peak.x>.0001,"Drift and four-way scrolling preserve a wave without wrapping")
 check(f.height_at(moving_sample+Vector3.BACK*8.1)==0.,"No sample outside the patch")
 f.tick(self,SAMPLE+Vector3.BACK*200.,1./60.,small)
 check(water_mat.get_shader_parameter("reactive_rect")==Vector4.ZERO,"Teleport releases old field")
 f.hit(SAMPLE,-.06,.3)
 f.reset(self)
 f.tick(self,SAMPLE,.03,small)
 check(f.height_at(SAMPLE)==0.,"Reset discards queued contacts")

 # Exercise the persistent case with contacts and both axes scrolling.
 velocity=Vector3(.11,0,.75)
 var p:=SAMPLE
 var start:=Time.get_ticks_usec()
 var maximum:=0.
 for i in 480:
  if i%7==0:f.hit(p,-.055,.27)
  p.x+=.033
  p.z-=.067
  f.tick(self,p,1./60.,small)
  maximum=maxf(maximum,absf(f.height_at(p)))
 var duration:=Time.get_ticks_usec()-start
 check(maximum>.02 and maximum<.12,"Continuous motion stays bounded")
 print("Aggregate CPU tick cost, ",("Smooth" if small else "Desktop")," at 60 Hz: ",duration/480.," us")
 f.hit(p,-.055,.27)
 f.tick(self,p,1./60.,not small)
 tex=water_mat.get_shader_parameter("reactive_map")
 check(tex!=null and tex.get_width()==(96 if small else 64) and f.height_at(p)<-.02,"Preset switch recreates the field and retains new contacts")

func _initialize():
 water_mat.shader=Shader.new()
 water_mat.shader.code="shader_type spatial; uniform sampler2D reactive_map : filter_linear; uniform vec4 reactive_rect;"
 verify(false)
 verify(true)
 quit(failures)
