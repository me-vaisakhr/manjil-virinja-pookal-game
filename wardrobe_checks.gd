extends RefCounted
const Looks=preload("res://identity.gd")
const Keys=preload("res://livery_checks.gd")
const DT=1./60.

static func profiles(g):
 var signatures={}
 var seeds={}
 var valid=true
 for i in Looks.CAST.size():
  var p=Looks.preset(i)
  var data=Looks.encode(p)
  var decoded=Looks.decode(JSON.parse_string(JSON.stringify(data)))
  valid=valid and decoded==p
  for key in Looks.LIST:
   valid=valid and p.has(key) and p[key]>=0 and p[key]<Looks.LIST[key].size()
  var traits=[p.face,p.eyes,p.nose,p.mouth,p.hair,p.beard,p.build]
  signatures[str(traits)]=true
  seeds[p.seed]=true
 g.check(valid and signatures.size()==Looks.CAST.size() and seeds.size()==Looks.CAST.size(),"distinct cast faces and animation seeds survive JSON")
 var bad=Looks.decode({"skin":"oops","height":-100,"age":93,"hair":987,"bindi":"on","female":true,"bottom":3})
 g.check(bad.skin==Looks.preset(0).skin and bad.height==155 and bad.age==78 and bad.hair==Looks.LIST.hair.size()-1 and bad.sari and bad.width==.185 and bad.bindi==Looks.preset(0).bindi,"invalid profile data is bounded and frame dimensions are recomputed")

static func movement(g,w,height):
 w.edit("height",0,height)
 w.rebuild()
 var m=w.mannequin
 var feet_error=0.
 var blink=0.
 var inhale=0.
 var speech=0.
 var travel=0.
 var start=m.head.rotation
 w.edit("speech",1)
 for frame in 360:
  w.render_pose(DT)
  for foot in m.feet:
   feet_error=maxf(feet_error,absf(foot.to_global(Vector3.DOWN*.061).y))
  blink=maxf(blink,m.face_anim.lids.get_blend_shape_value(0))
  inhale=maxf(inhale,m.bodice.scale.y-1.)
  speech=maxf(speech,m.face_anim.mouth.get_blend_shape_value(1))
  travel=maxf(travel,m.head.rotation.distance_to(start))
 print("STUDIO ",height," scale=",m.root.scale.y," sole error=",feet_error," travel=",travel," blink=",blink," chest=",inhale," mouth=",speech)
 g.check(is_equal_approx(m.root.scale.y,height/178.) and feet_error<.002 and travel>.012 and blink>.9 and inhale>.003 and speech>.25,"%d cm preview breathes, blinks and speaks with both soles planted"%height)
 w.edit("speech",1)
 w.choose(["motion",1])
 for frame in 48:w.render_pose(DT)
 var walk=m.stride>.95 and m.gait<.12 and m.nuance.mouth<.01
 w.choose(["motion",2])
 for frame in 64:w.render_pose(DT)
 g.check(walk and m.gait>.9 and m.root.position.z< -3. and m.feet[0].global_transform.is_finite(),"%d cm preview transitions from speech to walk and run"%height)
 w.choose(["motion",0])
 for frame in 54:w.render_pose(DT)

static func run(g):
 # Apply invokes save_game() internally. Its test-mode guard must be active
 # before exercising that path. All explicit writes use a disposable file.
 if not g.test:
  g.check(false,"wardrobe checks require test mode")
  return
 profiles(g)
 g.rescue()
 g.dialogue=""
 g.help=false
 g.show_map=false
 var original=g.hero.profile.duplicate(true)
 var slots=g.saved_looks.duplicate(true)
 var old_root=g.hero.root
 Keys._key(g,KEY_K)
 var w=g.wardrobe
 g.check(w!=null,"K opens the character studio on foot")
 if not w:return
 w.random.seed=9021
 Keys._key(g,KEY_SPACE)
 var shuffled=w.draft.duplicate(true)
 w.choose(["store",0])
 g.check(shuffled!=original and shuffled==Looks.decode(Looks.encode(shuffled)) and w.slots[0]==shuffled and g.hero.profile==original,"shuffle changes only the editable look")
 Keys._key(g,KEY_Z)
 g.check(w.slots==slots and w.draft==shuffled,"undo restores slots without losing the draft")
 w.choose(["store",0])
 Keys._key(g,KEY_ESCAPE)
 g.check(g.wardrobe==null and g.hero.root==old_root and g.hero.profile==original and g.saved_looks==slots,"cancel discards all changes including stored looks")
 Keys._key(g,KEY_K)
 w=g.wardrobe
 if not w:
  g.check(false,"studio can reopen after cancel")
  return
 w.pick_tab(w.TABS.find("Dress"))
 w.choose(["hex",w.ROWS[w.tab].find("shirt")])
 type_text(g,"2dG1B6")
 Keys._key(g,KEY_ENTER)
 g.check(w.hex_field=="shirt" and w.draft.shirt==original.shirt,"invalid characters and incomplete hex codes do not change the shirt")
 type_text(g,"E")
 Keys._key(g,KEY_ENTER)
 g.check(w.hex_field=="" and w.draft.shirt==Color("2D1B6E"),"six-digit mixed-case colour is committed by Enter")
 for key in ["manner","expression","habit","intensity"]:
  if Looks.LIST.has(key):w.edit(key,1)
 movement(g,w,155)
 w.choose(["store",0])
 movement(g,w,190)
 w.choose(["store",1])
 w.choose(["random"])
 w.choose(["store",2])
 w.choose(["recall",1])
 var expected=w.slots.duplicate(true)
 g.check(w.draft==expected[1] and expected[0].height==155 and expected[1].height==190 and expected[1].shirt==Color("2D1B6E") and expected[2]!=expected[1],"three independent slots recall body, outfit and motion settings")
 var state=g.rng.state
 var n=g.cast.size()
 Keys._key(g,KEY_ENTER)
 g.check(g.wardrobe==null and g.hero.profile==expected[1] and g.hero.root==g.cast[0].root and g.hero.root!=old_root and g.cast.size()==n and g.saved_looks==expected and g.carry.get_parent()==g.hero.fore[1] and state==g.rng.state,"apply replaces only the avatar, preserves the prop and leaves world randomness untouched")
 var path="user://wardrobe-test-%d.json"%Time.get_ticks_usec()
 g.save_game(path)
 g.apply_appearance(original)
 g.saved_looks=[null,null,null]
 g.load_game(path)
 g.check(g.hero.profile==expected[1] and g.saved_looks==expected and is_equal_approx(g.hero.root.scale.y,190./178.),"active profile and all three looks restored from a separate save")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 g.apply_appearance(original)
 g.saved_looks=slots

static func type_text(g,text):
 for i in text.length():
  var key=InputEventKey.new()
  key.pressed=true
  key.unicode=text.unicode_at(i)
  g._unhandled_input(key)
