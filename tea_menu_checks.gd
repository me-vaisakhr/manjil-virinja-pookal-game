extends RefCounted
var answers=[]

func run(g):
 # Keep order callbacks entirely local. A test press must never buy a meal.
 var slate=preload("res://tea_menu.gd").new()
 var out=func(id):answers.append(id)
 var sold={"id":"dosa","label":"Dosa","detail":"Sambar","price":2,"stock":0,"enabled":false}
 var tea={"id":"chaya","label":"Chaya","detail":"Milk tea","price":0,"enabled":true}
 var water={"id":"water","label":"Water","detail":"Cool well water","price":0,"enabled":true}
 var options=[sold,tea,water]
 var prior=Input.mouse_mode
 slate.open(g,options,"Breakfast","5 – 11 AM",out)
 _press(g,slate,KEY_1)
 g.check(slate.active and answers.is_empty() and slate.selected==1,"Sold-out dosa refuses a number key and skips focus")
 _press(g,slate,KEY_UP)
 _press(g,slate,KEY_ENTER)
 g.check(answers==["water"] and not slate.active,"Slate wraps past unavailable items and confirms once")
 slate.open(g,options,"Breakfast","",out)
 var area=slate._area(g.hud.size)
 var click=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.pressed=true
 click.position=area.position+Vector2(140.,slate.TOP+slate.ROW*1.5)*(area.size.x/slate.WIDTH)
 slate.handle(g,click)
 g.check(answers==["water","chaya"] and not slate.handle(g,click),"Clicking the tea row only submits once")
 slate.open(g,[sold],"Breakfast","",out)
 _press(g,slate,KEY_ENTER)
 _press(g,slate,KEY_ESCAPE)
 g.check(answers==["water","chaya",""] and not slate.active and Input.mouse_mode==prior,"Empty shelf dismisses without ordering and restores cursor")
 answers.clear()
 var foley=preload("res://foley.gd").new()
 var hashes={}
 var clean=true
 for kind in ["sip","bite","crunch"]:
  for variant in 2:
   var wave=foley._food(kind,variant)
   var pcm=wave.data
   var power=0.
   var peak=0.
   for k in range(0,pcm.size(),2):
    var value=pcm.decode_s16(k)/32768.
    power+=value*value
    peak=maxf(peak,absf(value))
   hashes[pcm.hex_encode().sha256_text()]=true
   clean=clean and peak<.99 and sqrt(power*2./pcm.size())>.05 and pcm.decode_s16(0)==0 and pcm.decode_s16(pcm.size()-2)==0
 g.check(clean and hashes.size()==6,"Distinct sip, soft bite and crunchy snack sounds start and end quietly without clipping")

func _press(g,slate,key):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=key
 slate.handle(g,e)
