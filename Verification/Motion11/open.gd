extends SceneTree
var g
var f
var art
var blocks={}
var bones={}
func transform_local(node):
 var tr=art.global_transform.affine_inverse()*node.global_transform
 f.store_buffer(PackedVector3Array([tr.basis.x,tr.basis.y,tr.basis.z,tr.origin]).to_byte_array())
func model(group:Dictionary):
 f.store_32(group.size())
 for label in group:
  f.store_pascal_string(label)
  var faces=group[label].mesh.get_faces()
  f.store_32(faces.size()/3)
  f.store_buffer(faces.to_byte_array())
func _initialize():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 for i in 7:await physics_frame
 g.set_physics_process(false)
 g.test=true
 var m=g.hero
 m.root.visible=true
 var args=OS.get_cmdline_user_args()
 f=FileAccess.open(args[0],FileAccess.WRITE)
 var steps=int(args[1])
 for c in g.traffic:
  if c.driver=="Salim":continue
  if args.size()>2 and c.kind not in args:continue
  art=c.art
  g.mode="ride"
  g.ride=c
  if c.door:c.door.rotation.y=0.
  var start=Vector3(2.05 if c.kind=="lorry" else 1.822,-.477,{"taxi":-.68,"auto":-.63,"saloon":.12,"lorry":1.04,"matador":.88}[c.kind])
  if ResourceLoader.exists("res://hinge.gd"):
   if c.door:
    var hinge=load("res://hinge.gd")
    var plan=hinge.plan(art,c.kind,1.,start.y,c.seat,g.RIDE_SCALE[c.kind],2.7)
    hinge.swing(g,plan,1.)
    start=plan.curb
   else:start=Vector3(1.45,start.y,-.34)
  elif c.door:c.door.rotation.y=-1.12
  f.store_pascal_string(c.model)
  blocks={}
  for item in art.find_children("*","MeshInstance3D",true,false):
   if item.mesh is ArrayMesh:blocks[str(art.get_path_to(item))]=item
  bones={"head":m.head.get_child(0),"torso":m.body.get_child(0),"hips":m.hips}
  for i in 2:
   var side="L" if i==0 else "R"
   for part in ["arms","fore","hands","legs","knees","feet"]:
    if m.has(part):bones[side+part]=m[part][i]
  model(blocks)
  model(bones)
  f.store_32(2*(steps+1))
  for out in [false,true]:
   for k in range(steps+1):
    var t=float(steps-k if out else k)/steps
    g.StepIn.place(g,m,art,start,c.seat,g.RIDE_SCALE[c.kind],t,out,.01667,c.kind,1.)
    f.store_32(int(out))
    f.store_float(t)
    for group in [blocks,bones]:
     for item in group.values():transform_local(item)
 var ok=f.get_position()>0 and steps>0
 f.close()
 if ok:print("Motion audit export complete")
 quit(0 if ok else 1)
