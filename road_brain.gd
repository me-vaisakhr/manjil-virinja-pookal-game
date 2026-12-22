extends "res://traffic_brain.gd"
var commuters=[]
func observe(g,player,rider,solo=false):
 super.observe(g,player,rider,solo)
 var market=g.get("market_beat")
 if market and market.working:
  var haul=market.haul
  add(haul.cart,haul.HALF,haul.speed,0.,false,false,"cart")
 for c in commuters:add(c.body,c.half,c.vel,0.,false,false,c.model)

# On reload a worker may be standing on the plank beside the cab. Keep
# the saved delivery in place instead of respawning it on a distant lane.
func service(c,active):
 if not c.has("sand_run"):super.service(c,active)

func advance(g,c,travel:float)->float:
 var moved=super.advance(g,c,travel)
 if c.has("sand_run") and moved!=0.:
  c.body.transform=preload("res://sand_truck.gd").ground(g,c.body.transform)
  by_body[c.body].set_pose(c.body.transform)
 return moved
