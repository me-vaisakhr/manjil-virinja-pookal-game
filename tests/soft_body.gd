extends SceneTree
const Lattice=preload("res://soft_body.gd")
const Crush=preload("res://crumple.gd")
var failures=0
var checks=0
func check(ok,msg):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",msg)

func run_hit(site,fps):
 var plate=Lattice.new()
 plate.bind([site],true)
 var peak=0.
 for i in fps:
  plate.tick(1./fps)
  peak=maxf(peak,plate.offset[10].z)
  check(plate.offset[10].is_finite(),"finite solver")
 check(plate.frame==plate.STEPS,"fixed step count")
 check(plate.offset[10].z<peak and plate.offset[10].z>.11,"partial rebound and plastic set")
 check(plate.offset[17+plate.PLANE].y>.025,"crease over load path")
 check(plate.offset[10+4*plate.PLANE]==Vector3.ZERO,"protected bulkhead")
 check(plate.offset[7]==Vector3.ZERO and plate.offset[13]==Vector3.ZERO,"unloaded boundaries")
 return plate.field.get_data()

func _initialize():
 var broad=[0.,.16,2.17,0.,-1.,1.04,.277,"fafafa",0.,0.,.75]
 var narrow=[0.,.16,2.17,0.,-1.,1.04,.277,"fafafa",0.,.1]
 var rest=Lattice.new()
 var sizes=rest.bind([broad,narrow],false)
 check(sizes[0].x>sizes[1].x,"broad compression vs pole")
 check(rest.field.get_pixel(1,1).b>rest.field.get_pixel(1,1+rest.HEIGHT).b,"post leaves a narrow channel")
 var saved=Lattice.new()
 var rows=Crush.load_sites(JSON.parse_string(JSON.stringify([broad,narrow])))
 saved.bind(rows,false)
 check(saved.field.get_data()==rest.field.get_data(),"stable after reload")
 var settle=Lattice.new()
 settle.bind([broad],false)
 for hz in [15,30,60,120]:
  check(run_hit(broad,hz)==settle.field.get_data(),"same settled shape across frame rates")
 var older=broad.slice(0,9)
 check(Crush.load_sites([older]).size()==1,"legacy panel loads")
 for bad in ["x",INF,-1.,9.]:
  var broken=broad.duplicate()
  broken[10]=bad
  check(Crush.load_sites([broken]).is_empty(),"reject invalid width")
 older[6]=0.
 settle.bind([older],false)
 check(not settle.movable and settle.offset[10]==Vector3.ZERO,"scuffs have no plastic set")
 print("Soft body ",checks," checks, ",failures," failures")
 quit(int(failures>0))
