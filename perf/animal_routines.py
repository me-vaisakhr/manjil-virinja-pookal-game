"""Add the A8 hooks to a working tree or exported pack without replacing its animal rigs."""
import argparse
from hashlib import md5
from pathlib import Path
from struct import pack, pack_into, unpack_from

ROOT = Path(__file__).resolve().parents[1]
MODULES = ("animal_routine.gd", "dog_routine.gd", "bird_routine.gd")
HOOKS = {
    "village_birds.gd": [
        ("var flock=[]", 'var flock=[]\nvar routine=preload("res://bird_routine.gd").new()'),
        ("func tick(g,dt,player,t):", "func tick(g,dt,player,t):\n routine.begin(g,flock,dt,player,t)"),
        ("   var peck=maxf(0.,sin(t*3.6+r.phase))",
         "   var appetite=routine.rest(r,d,dt)\n   var peck=maxf(0.,sin(t*3.6+r.phase))*appetite"),
        ("var dip=pow(maxf(0.,cos(t*1.69+r.phase)),6.)", "var dip=pow(maxf(0.,cos(t*1.69+r.phase)),6.)*appetite"),
        ("if r.wait>0. and d>10.:continue", "if routine.stay(r,d):continue"),
        ('r.wire=r.has("perch") and not from_wire and (d<10. or rng.randf()<.56)', 'r.wire=routine.perch(r,from_wire,d,rng)'),
        ("r.finish=spot(g,r)", "r.finish=routine.landing(g,r,spot(g,r))"),
        ("r.bend=(r.finish-r.start).cross(U).normalized()*minf(distance*.22,6.)*rng.randf_range(-1.,1.)",
         "r.bend=(r.finish-r.start).cross(U).normalized()*minf(distance*.22,6.)*rng.randf_range(-1.,1.)\n   routine.depart(r,flock)"),
    ],
    "village_dog.gd": [
        ('var state="stand"', 'var daily=preload("res://dog_routine.gd").new()\nvar state="stand"'),
        (" rig.head.add_child(voice)", " rig.head.add_child(voice)\n daily.setup(g)"),
        ("func begin(g,feed):", "func begin(g,feed):\n if feed:daily.fed(g)"),
        (" if not accompany:following=false", " if not accompany:following=false\n var plan=daily.tick(g,self,dt,where,playing,fed,holding,nearby)"),
        (" elif night and (not nearby", """ elif plan:
  state=plan.state
  dest=plan.dest
  pace=plan.pace
  if plan.get("look",false):
   delta=plan.focus-here
   distance=delta.length()
   face=true
  following=false
 elif night and (not nearby"""),
    ],
    "rain_cover.gd": [
        (" var observer=g.actor.global_position", """ var observer=g.actor.global_position
 if "village_dog" in g and "daily" in g.village_dog and observer.distance_squared_to(g.village_dog.daily.den)<900.:g.village_dog.daily.roof(self)"""),
    ],
    "fauna.gd": [
        ("var herd=[]", 'var routines=preload("res://animal_routine.gd").new()\nvar herd=[]'),
        ("  r.chew=6.", "  r.chew=6.\n  routines.fed(g,r)"),
        (" r.nap=move_toward(r.nap,1. if night else 0.,dt*.82)", " night=routines.plan(self,g,r,dt,night)"),
        (" var wait=night or", " if observe and routines.approaching(r,dist):observe=false\n var wait=night or"),
        (" elif r.timer<=0.:", " elif routines.steer(self,g,r,dt):pass\n elif r.timer<=0.:"),
        (" if r.chew>2. and r.bovine:head_low=.34", " if r.chew>2. and r.bovine:head_low=.34\n head_low=routines.muzzle(r,head_low,observe,night)"),
    ],
}


def add_hooks(name, data):
    text = data.decode()
    for anchor, updated in HOOKS[name]:
        if updated in text:
            continue
        if text.count(anchor) != 1:
            raise ValueError(f"Unrecognised {name} around {anchor!r}. No updates applied.")
        text = text.replace(anchor, updated)
    return text.encode()


def install(target):
    # Validate the entire source set first. A mismatch cannot leave a half-patched tree.
    changes = {n: add_hooks(n, (target/n).read_bytes()) for n in HOOKS}
    for n in MODULES:
        content = (ROOT/n).read_bytes()
        if (target/n).exists() and (target/n).read_bytes() != content:
            raise ValueError(f"Existing {target/n} has local changes")
        changes[n] = content
    # perf/build.py includes a list of dynamic scripts for web exports.
    build = target / "perf/build.py"
    if build.exists():
        text = build.read_text()
        stems = ("dog_rig", "canine_shape", "canine_legs", "village_dog",
                 *(Path(n).stem for n in MODULES))
        missing = [repr(n) for n in stems if repr(n) not in text and f'"{n}"' not in text]
        if missing:
            token = "'fauna',"
            if text.count(token) != 1:
                raise ValueError("Unrecognised perf/build.py. No updates applied.")
            text = text.replace(token, token + "\n              " + ",".join(missing) + ",")
            changes["perf/build.py"] = text.encode()
    for name, data in changes.items():
        if not (target/name).exists() or (target/name).read_bytes() != data:
            (target/name).write_bytes(data)
            print("Updated", name)


def overlay(source, output, hooks=HOOKS, modules=MODULES, patch=add_hooks):
    src = source.read_bytes()
    if src[:4] != b"GDPC" or unpack_from("<I", src, 4)[0] not in (3, 4):
        raise ValueError("Expected the Godot 4.8 village pack")
    base, toc = unpack_from("<QQ", src, 24)
    entries = {}
    i = toc + 4
    for _ in range(unpack_from("<I", src, toc)[0]):
        size = unpack_from("<I", src, i)[0]
        name = src[i+4:i+4+size].rstrip(b'\0').decode()
        i += 4 + size
        entries[name] = src[i:i+36]
        i += 36
    if "village.tscn" not in entries and "village.tscn.remap" not in entries:
        raise ValueError("Missing village scene")
    out = bytearray(src[:toc])
    for name in (*hooks, *modules):
        if name in hooks and name in entries:
            offset, length = unpack_from("<QQ", entries[name])
            data = patch(name, src[base+offset:base+offset+length])
        elif name in modules:
            data = (ROOT/name).read_bytes()
            if name in entries:
                offset, length = unpack_from("<QQ", entries[name])
                if data != src[base+offset:base+offset+length]:
                    raise ValueError(f"Pack already contains different {name}")
        else:
            raise ValueError(f"Missing source for {name}")
        entries.pop(name+".remap", None)
        entries[name] = pack("<QQ16sI", len(out)-base, len(data), md5(data).digest(), 0)
        out.extend(data)
        out.extend(bytes(-len(out) % 16))
    pack_into("<Q", out, 32, len(out))
    out.extend(pack("<I", len(entries)))
    for name, data in sorted(entries.items()):
        key = name.encode()
        key += bytes(-len(key) % 4)
        out.extend(pack("<I", len(key)) + key + data)
    with output.open('xb') as f:
        f.write(out)
    print(output, len(out), "bytes")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    group = cli.add_mutually_exclusive_group(required=True)
    group.add_argument("--source", type=Path, help="target Godot project directory")
    group.add_argument("--pack", type=Path, nargs=2, metavar=("BASE", "OUTPUT"))
    args = cli.parse_args()
    if args.source:
        install(args.source)
    else:
        overlay(*args.pack)
