"""Overlay the selected H-series source changes on the preceding game pack."""
from pathlib import Path
from struct import unpack_from,pack,pack_into
from hashlib import md5,sha256
import sys,gzip,re
root=Path(sys.argv[1]);src=Path(sys.argv[2]).read_bytes()
base,toc=unpack_from('<QQ',src,24);out=bytearray(src[:toc]);entries={};i=toc+4
for _ in range(unpack_from('<I',src,toc)[0]):
 n=unpack_from('<I',src,i)[0];name=src[i+4:i+4+n].rstrip(b'\0').decode();i+=4+n
 entries[name]=src[i:i+36];i+=36
def add(name,b):
 entries[name]=pack('<QQ16sI',len(out)-base,len(b),md5(b).digest(),0)
 out.extend(b);out.extend(bytes(-len(out)%16))
files=['anatomy','cast','tailor','village_rig']
sources={f+'.gd': f+'.gd' for f in files}
if '--h3' in sys.argv:
 # Preserve the performance wrappers in the H2 pack. Replace only
 # their underlying scripts, retaining the wrapper's actual path.
 files=['hand_form','anatomy','cast','tailor','rider','cab_driver','auto_controls',
        'family_work','umbrella','throw_motion']
 sources={f+'.gd':f+'.gd' for f in files}
 sources.update({'original_chaya.gd':'chaya.gd', 'original_greetings.gd':'greetings.gd',
                 'shared_dining.gd':'dining.gd','dining.gd':'perf/dining.gd'})
if '--h4' in sys.argv:
 sources={path:path for path in ('cast.gd','tailor.gd','hair14.gd','rider.gd',
                                 'cycling_mundu.gdshader')}
if '--h5' in sys.argv:
 sources={path:path for path in ('cast.gd','stride.gd','veranda.gd','sole_contact.gd')}
if '--h6' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in ('cast','sandals','commons','action_pose','event_guests',
                                    'event_actions','family_home','swimming','swim_pose',
                                    'sand_motion','family_work')}
 sources.update({'shared_game.gd':'game.gd','shared_cafe.gd':'cafe.gd'})
if '--h7' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in ('portrait','nuance','face_performance','family_cast','monsoon',
                                    'neighbour_life','catches','pedestrian_response')}
 sources['shared_game.gd']='game.gd'
if '--h8' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in ('family_cast','neighbour_life','chatter','walker_space',
                                    'pedestrian_jobs','social_pose','nuance','foot_traffic')}
 sources['original_greetings.gd']='greetings.gd'
if '--h9' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in ('bazaar','counter_service','tea_stall','family_cast','family_home',
                                    'family_recovery','family_work','kadavu_prayer','school_day','school_cast',
                                    'pedestrian_jobs','sun_watch','nuance')}
if '--h10' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in ('road_brain','bullock_cart','cart_route','market_beat','market_haul','market_parcel','pedestrian_response','bus_steps','cast','inertia',
                                    'auto_stand','cabin_brace','monsoon','rain_reaction')}
 sources['shared_game.gd']='game.gd'
 sources['shared_atlas.gd']='atlas.gd'
 sources['shared_traffic_brain.gd']='traffic_brain.gd'
if '--h11' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in ('cast','hair14','crowd_lod','school_day','school_cast','passengers')}
 sources.update({'shared_game.gd':'game.gd','game.gd':'perf/game.gd'})
if '--h12' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in ('cast','tea_stall','stall_pull','family_home','sprint_recovery')}
 sources['shared_game.gd']='game.gd'
if '--newyear' in sys.argv:
 sources={f+'.gd':f+'.gd' for f in (
  'atmosphere','bazaar','cart_lift','cast','christmas','christmas_church',
  'christmas_yard','district_life','loan','market_beat','market_haul',
  'passing_lane','road_life','village_circuits','passengers','road_recovery','pedestrian_response','playback','police_station','portrait',
  'rain_cover','rain_reaction','road_aid','road_cases','road_incidents',
  'road_warrant','routines','school_day','sky_checks','tailor',
  'identity','inspection_checks','item_inspection','keepsake','shop_counter','shop_handover','exchange_goods','watch_glance',
  'family_cast','family_home','family_work','courtyard_gates','family_paths','scenery','sightline','village_calendar','village_arrival','village_health',
 )}
 sources.update({'shared_'+s+'.gd':s+'.gd' for s in ('atlas', 'game', 'hud', 'trading', 'traffic_brain')})
 sources.update({'hud.gd':'perf/hud.gd','lobby.gd':'perf/lobby.gd'})
if any(flag in sys.argv for flag in ('--h4','--h5','--h6','--h7','--h8','--h9','--h10','--h11','--h12','--newyear')):
 if '--only' in sys.argv:
  subset=sys.argv[sys.argv.index('--only')+1].split(',')
  sources={path:sources[path] for path in subset}
for name,path in sources.items():
 remap=name+'.remap'
 if remap in entries:entries['original_'+remap]=entries.pop(remap)
 add(name,(root/path).read_bytes())
pack_into('<Q',out,32,len(out));out.extend(pack('<I',len(entries)))
for name,data in sorted(entries.items()):
 key=name.encode();key+=bytes(-len(key)%4);out.extend(pack('<I',len(key))+key+data)
Path(sys.argv[3]).write_bytes(out)
if '--web' in sys.argv:
 b=gzip.compress(out,compresslevel=6,mtime=0)
 name='assets-'+sha256(b).hexdigest()[:16]
 path=root/'docs/index.html'
 s=re.sub(r'assets-[0-9a-f]{16}\.bin',name+'.bin',path.read_text())
 s=re.sub(r'"index.pck":\d+',f'"index.pck":{len(out)}',s)
 s=re.sub(r"const compressedSize = Number\('\d+'\)",f"const compressedSize = Number('{len(b)}')",s)
 if '--newyear' in sys.argv:
  for script in ('touch.js','mobile-hud.js'):
   digest=sha256((path.parent/script).read_bytes()).hexdigest()[:16]
   s=re.sub(re.escape(script)+r'\?v=[a-f0-9]+',script+'?v='+digest,s)
 chunk=(len(b)+2)//3
 for j in range(3):(root/'docs'/f'{name}-{j}.bin').write_bytes(b[j*chunk:(j+1)*chunk])
 path.write_text(s)
 for old in (root/'docs').glob('assets-*.bin'):
  if not old.name.startswith(name):old.unlink()
 print('compressed bytes',len(b))
print('NPC pack bytes',len(out))
