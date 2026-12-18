extends RefCounted
const Looks=preload("res://identity.gd")
const Keys=preload("res://livery_checks.gd")
const Air=preload("res://breeze.gd")

static func run(g):
 if not g.test:return
 g.rescue()
 g.help=false
 g.show_map=false
 g.dialogue=""
 var original=g.hero.profile.duplicate(true)
 var count=g.cast.size()
 g.apply_appearance(Looks.preset(0))
 g.check(not g.hero.profile.towel and not g.hero.profile.folded,"ordinary mundu starts full length with a clear shoulder")
 Keys._key(g,KEY_Z)
 var tucked=g.hero.profile.folded
 Keys._key(g,KEY_Z)
 g.check(tucked and not g.hero.profile.folded and g.hero.profile.bottom==1,"Z toggles madakki kuthu on foot")
 g.check(g.walker[6].m.profile.child and g.walker[6].m.profile.bottom==8 and g.walker[7].m.profile.child and g.walker[7].m.profile.bottom==9,"Unni and Latha use the two school outfits")
 Keys._key(g,KEY_K)
 var w=g.wardrobe
 if not w:
  g.check(false,"wardrobe opens for garment check")
  return
 w.edit("towel",1)
 var draped=w.draft.towel
 w.edit("bottom",1)
 var dye=Color("794050")
 w.edit("cloth",0,dye)
 w.edit("folded",1)
 var short_lungi=w.draft.folded
 w.edit("folded",1)
 g.check(draped and short_lungi and w.draft.bottom==2 and not w.draft.folded and w.draft.cloth==dye,"checked lungi retains the selected dye across both lengths")
 w.edit("bottom",1)
 w.rebuild()
 w.render_pose(.2)
 var sari=w.mannequin
 g.check(w.draft.sari and w.draft.top==4 and sari.floating_cloth.size()==1 and sari.wrap.visible and not w.draft.towel,"sari pairs a blouse, pleats and a free mundani")
 w.edit("weather",1)
 w.render_pose(1.)
 var mat=sari.wrap.mesh.surface_get_material(0)
 g.check(sari.breeze.length()>.35 and mat.get_shader_parameter("breeze")==sari.breeze and sari.floating_cloth[0].get_blend_shape_value(0)>.01,"wind reaches the saree end and the hem together")
 w.edit("weather",1)
 w.render_pose(2.)
 g.check(sari.breeze.length()<.001,"still air fades out the wind force")
 w.edit("bottom",1)
 w.edit("towel",1)
 g.check(w.draft.bottom==4 and not w.draft.towel and not w.draft.sari,"trousers remove the shoulder cloth")
 w.edit("bottom",1)
 w.edit("folded",1)
 g.check(w.draft.bottom==5 and w.draft.folded,"plain coloured lungi folds independently")
 for code in [6,7]:
  w.edit("bottom",1)
  w.rebuild()
  w.render_pose(.016)
  var ok=w.draft.bottom==code and w.draft.top==6 and w.mannequin.tunic and w.mannequin.floating_cloth.size()==2
  w.edit("dupatta",1)
  w.rebuild()
  g.check(ok and not w.mannequin.has("floating_cloth"),Looks.LIST.bottom[code]+" has a kameez and removable dupatta")
 w.edit("life",1)
 w.edit("age",0,6)
 w.edit("height",0,108)
 w.edit("home_bare",1)
 w.rebuild()
 w.render_pose(.016)
 g.check(w.draft.child and w.draft.bottom==8 and w.draft.beard==0 and not w.draft.home_bare and is_equal_approx(w.mannequin.root.scale.y,108./178.),"youngest boy wears shorts with scaled body and protected home outfit")
 w.edit("female",1)
 w.rebuild()
 w.render_pose(.016)
 g.check(w.draft.bottom==9 and w.draft.top==7 and w.mannequin.second_plait!=null and w.mannequin.wrap.visible,"girl preset fits a skirt, short top and two tied plaits")
 w.choose(["random"])
 g.check(w.draft.child and Looks.decode(Looks.encode(w.draft))==w.draft,"randomised child stays in age group and survives save roundtrip")
 w.close(false)
 g.actor.position=Vector3(-11.,.32,23.)
 g.pos=g.actor.position
 g.update_life(.15)
 Keys._key(g,KEY_U)
 var at_home=g.hero.home_active and g.home_view and g.hero.profile.top==0
 var profile=Looks.decode(Looks.encode(g.hero.profile))
 g.check(at_home and profile.home_bare and Looks.for_place(profile,true).top==8 and Looks.for_place(profile,false).top==0,"U switches to home attire without losing the saved outdoor shirt")
 g.actor.position=g.START
 g.pos=g.START
 g.update_life(.1)
 g.check(not g.hero.home_active and not g.home_view and g.hero.profile==profile and count==g.cast.size(),"walking out restores the shirt with a single avatar")
 var a=Air.sample(3.,g.START,0.)
 var b=Air.sample(3.,g.START,1.)
 Air.update(g.hero,3.,1.,1.,2.)
 Air.update(g.hero,3.,1.,0.,2.)
 g.check(b.length()>a.length() and b.dot(a)>0. and g.hero.breeze.length()<.001 and g.grass_shader.get_shader_parameter("breeze").length()>.1,"shared weather gusts strengthen in rain and subside under shelter")
 g.apply_appearance(original)
