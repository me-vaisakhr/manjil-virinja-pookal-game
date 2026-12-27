extends SceneTree
# The headless run checks topology and live pose inputs. Use the rendered
# npc4_wrap_replay for actual vertex-shader clearance, including side views.
const Identity=preload("res://identity.gd")
const Rig=preload("res://village_rig.gd")
const DT=1./48.
class Trial extends "res://cast.gd":
 var hero
 func surface_height(_x,_z):return 0.
var faults={}
var rows=0
var poses=0
var looks=0
func check(ok,why):
 if not ok:faults[why]=true

func garment(m):
 var p=m.profile
 var mat=m.wrap.mesh.surface_get_material(0)
 check(mat.get_shader_parameter("wrap_cut")==Identity.can_tuck(p),"wrap cut")
 check(mat.get_shader_parameter("doubled")==p.folded,"fold selection")
 check(mat.get_shader_parameter("ankle_length")==not p.folded,"long selection")
 check(mat.get_shader_parameter("checks")==bool(p.bottom==2),"loom selection")
 check(m.wrap.mesh.get_surface_count()==1,"single draw surface")
 var a=m.wrap.mesh.surface_get_arrays(0)
 var v=a[Mesh.ARRAY_VERTEX]
 var colors=a[Mesh.ARRAY_COLOR]
 var uv=a[Mesh.ARRAY_TEX_UV]
 var indices=a[Mesh.ARRAY_INDEX]
 var cols=indices[1]
 check(cols>50 and cols<=86,"angular resolution")
 check(v.size()%cols==0 and v.size()<=3400,"vertex limit")
 check(is_equal_approx(uv[-1].y,1.014 if p.folded else 1.954),"row at knee or ankle")
 var threads=0
 for i in v.size():
  check(v[i].is_finite() and uv[i].is_finite(),"finite row data")
  check(v[i].y>=-.005 and v[i].y<.074,"bounded cloth relief")
  if colors[i].r>.5:threads+=1
  if i>=cols:check(uv[i].y>uv[i-cols].y,"axial order")
  if (i+1)%cols:continue
  rows+=1
  var start=i-cols+1
  check(uv[i].x-uv[start].x>.75,"overlap across front")
  check(v[i].z>.88 and v[start].z>.42,"both edges on front")
  check(v[i-2].y>v[i].y+.005,"turned selvage")
  var returned=false
  for j in range(start,start+18):
   if absf(uv[j].x-uv[i].x)<.017 and v[j].y<v[i-2].y-.008:returned=true
  check(returned,"outer layer clears return")
 check((p.border==3)==(threads==0),"preserved border selection")

func capture(m):
 poses+=1
 var mat=m.wrap.mesh.surface_get_material(0)
 check(m.wrap.visible and m.wrap.scale==Vector3.ONE,"single wrap remains attached")
 check(mat.get_shader_parameter("breeze")==m.breeze,"wind input")
 check(absf(mat.get_shader_parameter("sweep"))<=1.001,"bounded swing")
 check(is_equal_approx(mat.get_shader_parameter("seated"),m.lap_mix),"seated weight")
 for j in 2:
  var knee=mat.get_shader_parameter("kl" if j==0 else "kr")
  var foot=mat.get_shader_parameter("al" if j==0 else "ar")
  check(knee.distance_to(m.hips.to_local(m.knees[j].global_position))<.00002,"knee in pelvis space")
  check(foot.distance_to(m.hips.to_local(m.feet[j].global_position))<.00002,"ankle in pelvis space")

func sweep(g,m):
 var bench=preload("res://commons.gd").new()
 g.hero=m
 m.pedestrian=true
 m.avatar=true
 var original=m.wrap.mesh
 m.phase=.31
 m.root.position.z=.69
 var step_weight=0.
 for n in 168:
  var speed=.7 if n<132 else 0.
  m.root.position.z-=speed*DT
  m.root.position.y=clampf(-m.root.position.z/.94,0.,1.)*.34
  m.breeze=Vector3(.51*cos(n*.055),0.,.12)
  g.pose(m,DT,speed)
  step_weight=maxf(step_weight,m.gait)
  g.finish_clothes(m)
  capture(m)
 check(step_weight>.9,"stair contacts")
 check(is_zero_approx(m.wrap.mesh.surface_get_material(0).get_shader_parameter("sweep")),"settled hem")
 m.avatar=false
 for n in 96:
  m.root.position.z-=4.2*DT
  m.root.rotation.y=.66*sin(.03*n)
  g.pose(m,DT,4.2)
  g.finish_clothes(m)
  capture(m)
 for n in 65:
  var w=sin(n*PI/64.)
  g.pose(m,DT,0.)
  bench._lower(g,m,w,m.root.to_global(Vector3(0.,lerpf(.79,.52,w),0.)))
  capture(m)
 check(original==m.wrap.mesh,"stable mesh")

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 g.verandas.add(Vector3(0.,0.,-.94),Basis.IDENTITY,1.)
 for id in [11,0,1,3,16]:
  var p=Identity.preset(id)
  var saved=p.duplicate(true)
  for _toggle in 2:
   var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
   looks+=1
   garment(m)
   var clone=Rig.clone(g,m)
   var original=m.wrap.mesh.surface_get_material(0)
   var other=clone.wrap.mesh.surface_get_material(0)
   check(other!=original and other.shader==original.shader,"shared shader with independent state")
   sweep(g,m)
   check(other.get_shader_parameter("breeze")==Vector3.ZERO,"independent wind")
   clone.root.free()
   m.root.free()
   p=Identity.switch_fold(p)
  check(p==saved,"tuck round trip")
 for id in [2,6,14]:
  var p=Identity.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  check(not m.wrap.mesh.surface_get_material(0).get_shader_parameter("wrap_cut"),"other cuts preserved")
  m.root.free()
 for key in faults:printerr("FAIL ",key)
 print("H4 wrap ",looks," variants, ",rows," overlap rows, ",poses," pose inputs, ",faults.size()," failures")
 g.free()
 quit(int(not faults.is_empty()))
