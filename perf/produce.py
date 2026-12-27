"""Use the two produce stations only during a fruit stall shift."""
from animal_routines import overlay

ANCHOR = b' var item=_piece(m,0,job)'
BRANCH = b''' if job=="Market assistant" and a.trip.get("place","")==g.bazaar.ROW.produce[0] and not a.get("walking",false):
  preload("res://produce_work.gd").pose(self,g,a,t)
  Nuance.tick(g,m,dt,a.get("greet",0.)>0.,a.get("greet",0.)>0.,false)
  return
'''


def change(name, data):
    if BRANCH in data:
        return data
    if data.count(ANCHOR) != 1:
        raise ValueError(f"Expected the household work controller in {name}")
    return data.replace(ANCHOR, BRANCH + ANCHOR)


def install(source, output):
    overlay(source, output, ('family_work.gd',), ('produce_work.gd',), change)
