"""Overlay GDScript subclasses on the existing Godot 4.7.2 web export."""
from pathlib import Path
from struct import unpack_from,pack,pack_into
from hashlib import md5,sha256
import gzip,sys,json
import vehicle_packs
# A clone can recover the exact pre-overlay export from the three Pages
# chunks. This avoids tracking another copy of the 45 MB download.
root=Path(__file__).resolve().parents[1]
extract=sys.argv[1]=='--extract-base'
if extract:
 parts=sorted(Path('docs').glob('assets-*.bin'))
 assert len(parts)==3
 src=gzip.decompress(b''.join(p.read_bytes() for p in parts))
else:
 src=Path(sys.argv[1]).read_bytes()
base,toc=unpack_from('<QQ',src,24)
assert src[:4]==b'GDPC' and unpack_from('<I',src,4)==(4,)
out=bytearray(src[:toc])
entries={}
i=toc+4
for _ in range(unpack_from('<I',src,toc)[0]):
 n=unpack_from('<I',src,i)[0]
 name=src[i+4:i+4+n].rstrip(b'\0').decode()
 i+=4+n
 entries[name]=src[i:i+36]
 i+=36
def add(name,b):
 entries[name]=pack('<QQ16sI',len(out)-base,len(b),md5(b).digest(),0)
 out.extend(b)
 out.extend(bytes(-len(out)%16))
if extract:
 manifest={}
 if 'vehicle_stream.json' in entries:
  offset,size=unpack_from('<QQ',entries['vehicle_stream.json'])
  manifest=json.loads(src[base+offset:base+offset+size])
 # The original pack data is untouched. Only the directory was moved
 # and each overridden script gained a new entry and a renamed remap.
 offsets=[]
 for key in list(entries):
  if key.startswith('original_') and key.endswith('.gd.remap'):
   # Some performance wrappers also have a source overlay below them.
   # Peel both layers to recover the original compiled-script remap.
   remap=key
   data=entries.pop(key)
   while remap.startswith('original_'):
    remap=remap[len('original_'):]
    offsets.append(unpack_from('<Q',entries.pop(remap[:-6]))[0])
   entries[remap]=data
 assert offsets
 # Shared scripts and shaders follow the overrides in the pack.
 start=min(offsets)
 entries={k:v for k,v in entries.items() if unpack_from('<Q',v)[0]<start}
 for key in ('project.binary','wood_fire.gdshader'):
  if 'original_'+key in entries:entries[key]=entries.pop('original_'+key)
 # Old overlays replaced this directory entry but left the original
 # shader bytes (and padding) directly before dialogue_checks.gdc.
 # Restore that entry for existing releases. New builds keep it explicitly.
 if 'original_damage_marks.gdshader' in entries:
  entries['damage_marks.gdshader']=entries.pop('original_damage_marks.gdshader')
 elif 'damage_marks.gdshader' not in entries:
  end=unpack_from('<Q',entries['dialogue_checks.gdc'])[0]
  offset=end-1088
  shader=out[base+offset:base+end].rstrip(b'\0')
  assert sha256(shader).hexdigest()=='afe28ab6a381e1ccf92936cea62cbe3a98f8e0e6ea98ab6c8bc48d41f916861b'
  entries['damage_marks.gdshader']=pack('<QQ16sI',offset,len(shader),md5(shader).digest(),0)
 del out[base+start:]
 if manifest:out=vehicle_packs.restore(root/'docs',out,base,entries,manifest)
 if manifest:out=vehicle_packs.menu_logo(root,out,base,entries,True)
else:
 if '--web' in sys.argv:
  out,manifest=vehicle_packs.split(root,sys.argv[1],out,base,entries)
  out=vehicle_packs.menu_logo(root,out,base,entries)
 for path in sorted((root/'perf').glob('*.gd')):
  name=path.name
  entries['original_'+name+'.remap']=entries.pop(name+'.remap')
  add(name,path.read_bytes())
 if '--web' in sys.argv:
  add('vehicle_stream.json',json.dumps(manifest,separators=(',',':')).encode())
 # Reuse the mobile terrain, graphics and lobby. Overlays are appended
 # after the original data so that --extract-base still round-trips it.
 for stem in ('game','lobby','craft','cafe','dining','atlas','workday','hud','trading','traffic_brain'):
  add('shared_'+stem+'.gd',(root/(stem+'.gd')).read_bytes())
 # Paths are stable for this build. Keep gameplay and live traffic dynamic.
 import shutil,subprocess,tempfile
 if shutil.which('godot'):
  with tempfile.TemporaryDirectory() as folder:
   cache=Path(folder)/'lanes.bin'
   if not any((root/'.godot/imported').glob('NotoSansMalayalam*.fontdata')):
    raise RuntimeError('Run godot --headless --import in this project before baking routes.')
   # Godot may return zero when a dependency fails. Never publish routes
   # sampled with missing terrain or scripts.
   with (Path(folder)/'routes.log').open('w+') as log:
    subprocess.run(['godot','--headless','--log-file',folder+'/bake.log','--script','res://web/bake_routes.gd','--quit-after','180','--',str(cache)],cwd=root,check=True,stdout=log,stderr=subprocess.STDOUT)
    log.seek(0)
    for line in log:
     if 'ERROR:' in line:raise RuntimeError('Route generation failed: '+line)
     if 'Baked routes' in line:print(line.rstrip())
   add('lanes.bin',cache.read_bytes())
 for stem in ('cart_lift','identity','inspection_checks','item_inspection','keepsake','shop_counter','shop_handover','exchange_goods','passing_lane','playback','road_aid','road_warrant','sky_checks','village_health',
              'soft_body','road_effects','combustion','combustion_cloud','cinema','aduppu','road_recovery','road_incidents','road_cases','garage_service','transport','atlas_route','impact_contact','pedestrian_response','police_station','damage','crumple','inertia','cab_driver','wheel_damage','riding','active_travel','monsoon','road_spray','eaves','rain_impacts','home_visit','presence','foot_traffic','walker_space','family_sleep','player_sleep','village_arrival','post_office','postal_art','post_ledger','post_round','post_carrier','post_visits','letter_editor','rain_reaction',
              'village_calendar','village_events','maidan','celebrants','festival_pandal','thanneer','event_guests','event_actions',
              'market_beat','market_safety','market_haul','cart_route','bullock_cart','beat_cast','foot_detour','auto_stand','river_field','river_spray','river_disturbance','hull_motion','river_visits','wading','catches','river_shuttle','ferry_channel','ferry_seats','ferry_pass','swimming','bus_journey','commutes','market_travel','market_parcel','household_budget','neighbour_life','chatter','sand_run','sand_truck','sand_motion','sand_sites','sand_shift','driver_jobs','kerbside','well21','verge','village_circuits',
              'places','hire_meter','hire_meter_checks','vehicle_view','vehicle_finish','road_grime','reflection_field','reflection_points','district_life','workshop_parts','enamel','freight','vehicle_stream','circuits','village_trails','plantains','paddy_beds','paddy','road_dynamics','wheel_contact','staff_jobs','scenery','plots16','fleet','road_navigation','courts','separation','tailor','anatomy','route12','road_brain','road_life','cast','stepin','bus_steps','country','land','living','nilavilakku','loan','rider','river_fish','stride','sole_contact','sandals','commons','action_pose','village_birds','bus_contact','river_garden','veranda',
              'refreshments','waiter','shop_interior','shop_layout_checks','tea_house','tea_stall','stall_pull','sprint_recovery','tea_menu','hunger','foley','kitchen','kitchen_art','fauna',
              'animal_bird_lod','animal_focus','animal_mammal_lod','animal_render','animal_routine','bird_routine','canine_legs','canine_shape','canine_shake','dispensary_care','dog_rig','dog_routine','egret_art','flight_feathers','pond_heron','fauna_art','small_mammals','bovine_detail','fauna_tail','perching_birds','produce_work','tabby_face','village_dog','wildlife',
              'plant_wind','groves','woodland','banana_foliage','coconut_foliage',
              'frame_meter','ground_contacts','porch_shade','porch_trim','building_finish','tiled_roof','atmosphere','air_volume','christmas','christmas_yard','christmas_tree','christmas_church','church_carving','christmas_crib',
              'road_voice','school_audio','campus_yard','village_rig','crowd_lod','domestic_water','domestic_kitchen','local_power','households','family_cast','family_work','family_home','family_day','family_needs','village_memory','house_windows','family_talk','street_talk','passengers','family_paths','courtyard_gates','house_rooms','home_time','home_power','switchboard','trading_checks',
              'bazaar','sightline','school_hours','campus_rooms','chalk_hand','chalk_board','chalk_editor','school_slates','classroom_props','teacher_actions','classroom_visit','school_conversations','school_day','school_pitch','school_football','school_cricket','school_cast','routines','pedestrian_jobs',
              'rain_cover','umbrella','christmas_carol','krishna','kadavu_shrines','kadavu_prayer',
              'portrait','hair14','nuance','swim_pose','watch_glance',
              'face_performance','social_pose','sun_watch','counter_service','family_recovery','cabin_brace',
              'hand_form','auto_controls','throw_motion','original_chaya','original_greetings'):
  name=stem+'.gd'
  remap=name+'.remap'
  if remap in entries:entries['original_'+remap]=entries.pop(remap)
  add(name,(root/name.removeprefix('original_')).read_bytes())
 add("art/road_probes.kv",(root/"art/road_probes.kv").read_bytes())
 for name in ('ripples','roof_tiles','finishes','patina','canopy','gravel','gravel_depth','thatch','road_wear'):
  add(f'art/{name}.res',(root/f'art/{name}.res').read_bytes())
 for name in ('building.gdshader','patina.gdshaderinc','ground_detail.gdshaderinc','ground_noise.gdshaderinc','ground_surface.gdshader','wet_road.gdshaderinc','puddle_film.gdshader','eaves.gdshader','road_spray.gdshader','rain_impacts.gdshader','bund.gdshader',
              'air_volume.gdshader','combustion_particle.gdshader','heat_shimmer.gdshader','film_grade.gdshader','animal_coat.gdshader','animal_focus.gdshader','wood_fire.gdshader','tyre_tracks.gdshader','grime_mask.gdshaderinc','reflection_trace.gdshaderinc','reflection_field.gdshaderinc','vehicle_light.gdshaderinc','vehicle_coat.gdshaderinc','vehicle_coat.gdshader','vehicle_glass.gdshader','tyre_finish.gdshader','tyre_finish.gdshaderinc',
              'damage_marks.gdshader','wheel_damage.gdshader','crumple.gdshader','crumple.gdshaderinc','cycling_mundu.gdshader','river_bubbles.gdshader','river_floor.gdshader','river_leaves.gdshader','river_light.gdshaderinc','river_waves.gdshaderinc','river_lilies.gdshader','river_contacts.gdshaderinc','river_response.gdshaderinc','river_spray.gdshader','river_optics.gdshaderinc','river_surface.gdshader'):
  if name in entries:entries['original_'+name]=entries.pop(name)
  add(name,(root/name).read_bytes())
 for name in ('carol','temple','mosque','church'):
  path='fleet/noel_'+name+'.kv'
  add(path,(root/path).read_bytes())
 # Keep the base project settings intact, including the web save path.
 original=entries.pop('project.binary')
 entries['original_project.binary']=original
 offset,size=unpack_from('<QQ',original)
 settings=out[base+offset:base+offset+size]
 version=next(line.split('"')[1] for line in (root/'project.godot').read_text().splitlines() if line.startswith('config/version=')).encode()
 assert settings.count(b'22.5.2')==1 and len(version)==6
 add('project.binary',settings.replace(b'22.5.2',version))
pack_into('<Q',out,32,len(out))
out.extend(pack('<I',len(entries)))
for name,data in sorted(entries.items()):
 key=name.encode()
 key+=bytes(-len(key)%4)
 out.extend(pack('<I',len(key))+key+data)
if extract:
 assert '--web' not in sys.argv
 assert sha256(out).hexdigest()=='676b7dcb68e39beb11e922f110318e190945f4bebfc664a049caad24c89d5088'
Path(sys.argv[2]).write_bytes(out)
if '--web' in sys.argv:
 import re
 b=gzip.compress(out,compresslevel=6,mtime=0)
 name='assets-'+sha256(b).hexdigest()[:16]
 assert len(b)<48000000
 path=Path('docs/index.html')
 s=re.sub(r'assets-[0-9a-f]{16}\.bin',name+'.bin',path.read_text())
 s=re.sub(r'"index.pck":\d+',f'"index.pck":{len(out)}',s)
 s=re.sub(r"const compressedSize = Number\('\d+'\)",f"const compressedSize = Number('{len(b)}')",s)
 files='window.KadavuVehicleFiles='+json.dumps(manifest,separators=(',',':'))+';'
 assert s.count('window.KadavuVehicleFiles=')==1
 s=re.sub(r'window.KadavuVehicleFiles=.*?;',files,s)
 for script in ('index.js','graphics.js','settings.js','vehicle-stream.js','touch.js','touch.css','mobile-hud.js','slate.js','slate.css'):
  digest=sha256((path.parent/script).read_bytes()).hexdigest()[:16]
  s=re.sub(re.escape(script)+r'\?v=[a-f0-9]+',script+'?v='+digest,s)
 chunk=(len(b)+2)//3
 for j in range(3):Path('docs/'+name+f'-{j}.bin').write_bytes(b[j*chunk:(j+1)*chunk])
 path.write_text(s)
 for old in path.parent.glob('assets-*.bin'):
  if not old.name.startswith(name):old.unlink()
 for old in path.parent.glob('vehicle-*.bin'):
  if old.name not in [row[0] for row in manifest.values()]:old.unlink()
