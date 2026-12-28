# Test fresh and restored contacts on the real fleet meshes. The device
# report is still needed to measure WebGL program links and texture uploads.
extends SceneTree

const Fleet=preload("res://fleet.gd")
const Damage=preload("res://damage.gd")
const Crush=preload("res://crumple.gd")
var failures=0

func check(ok,why):
 if not ok:
  failures+=1
  printerr("FAIL ",why)

func _initialize():run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 var guard=args.has("--iphone-start") and args.has("--lab-guard")
 for key in ["bike","taxi"]:
  var art=Fleet.mount(root,key)
  var body=art.get_node("Body/paint")
  var finish=body.get_active_material(0)
  var ends=Damage.Ends[key]
  var point=Vector3(.05,ends.z,-ends.y if key=="bike" else ends.x)
  var state={"sites":[],"parts":{}}
  # The taxi has hinged doors. A frontal hit above 16 m/s releases a latch.
  Crush.record(state,key,ends,point,{"post":.14},17. if key=="taxi" else 7.,1.,.55)
  var saved=state.duplicate(true)
  for fresh in [true,false]:
   if not fresh:
    state.sites=Crush.load_sites(JSON.parse_string(JSON.stringify(saved.sites)))
   var item=Crush.bind(art,state,fresh)
   check(item.has("lattice")!=guard and item.has("bounds")!=guard,key+" lattice")
   if guard:
    check(not body.material_override and not body.material_overlay and body.get_active_material(0)==finish,key+" intact paint")
    for obj in art.get_meta("paint_parts").values():
     check(not obj.material_overlay,key+" scuff disabled")
   else:
    check(body.material_override and body.material_override.shader==Crush.SKIN,key+" dent")
    check(body.material_overlay and body.material_overlay.shader==Crush.SCUFF,key+" scuff")
   Crush.animate(item,.08)
   if fresh:check(art.position.length()>.01,key+" recoil")
   if key=="taxi":
    var pane=art.get_node("Body/glass").material_override
    check(pane and pane.next_pass,"Cracked glass")
    check(state.parts.has("door_l") and art.get_node("FrontL/paint").rotation.y<0.,"Left door hinge")
   Crush.release(item)
   if key=="taxi":check(art.get_node("FrontL/paint").transform==Transform3D.IDENTITY,"Left door restored")
   check(art.position.is_zero_approx() and not body.material_override and not body.material_overlay,key+" release")
   check(state.parts==saved.parts and state.sites.size()==1 and state.sites[0][6]>.01,key+" contact preserved")
  art.free()
 print("Impact guard enabled=",guard," failures=",failures)
 quit(int(failures>0))
