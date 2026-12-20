extends "res://shared_cafe.gd"

const TABLE_SAVE="unpaid_table_dish"
var village
var resume_dish=""
var resume_seat=0
const SEAT_SAVE="unpaid_table_seat"

func setup(g):
 super.setup(g)
 if "distance_lod" in g and g.distance_lod.web:
  village=g
  var saved=g.flags.get(TABLE_SAVE,"")
  var position=g.flags.get(SEAT_SAVE,0)
  resume_seat=int(position) if (position is int or position is float) and position>=0 and position<g.cafe_layout.seats.size() else 0
  g.flags.erase(SEAT_SAVE)
  g.flags.erase(TABLE_SAVE)
  if OS.get_cmdline_user_args().has("--restore-table") and saved is String and saved in g.waiter.kitchen.recipes:
   resume_dish=saved
 if not "distance_lod" in g or not (g.distance_lod.phone or g.distance_lod.safe):return
 # The village loader is still showing. Prime the existing shared geometry
 # cache in an unattached holder without placing or purchasing any food.
 var holder=Node3D.new()
 diner.prepare_grips(holder,g.hero.profile.skin)
 visitor.prepared=diner.prepared
 food.make(holder,"chaya").free()
 for item in Food.PORTIONS:
  food.make(holder,item).free()
  food.bite(holder,item).free()
 holder.free()

func camera(g,dt):
 super.camera(g,dt)
 if village:g.distance_lod.cafe_view(g)

func _enter(next):
 super._enter(next)
 if not village:return
 if next=="served" and seated and customer.id in village.waiter.kitchen.recipes:
  # Save the ordinary safe exit position and wallet before the close-up.
  # No stock, payment or energy is committed until the final swallow.
  village.flags[TABLE_SAVE]=customer.id
  village.flags[SEAT_SAVE]=table.index
  village.save_game()
 elif next not in ["served","eat"]:
  village.flags.erase(TABLE_SAVE)
  village.flags.erase(SEAT_SAVE)

func tick(g,dt):
 if resume_dish!="" and g.ready_to_play:
  var id=resume_dish
  resume_dish=""
  if not locked() and g.mode=="foot" and g.actor.position.distance_to(g.cafe_layout.center)<5. and available(g,id) and g.cash>=price(g,id):
   _sit(g,g.cafe_layout.seats[resume_seat])
   entrance.clear()
   pending=id
   var model=food.make(g,id)
   g.waiter.restore_plate(g,model,table.plate)
   customer={"m":g.hero,"seat":table.index,"id":id,"model":model,"cost":price(g,id)}
   _enter("served")
   pose(g,0.)
 super.tick(g,dt)
