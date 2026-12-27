"""Add A9 animal rendering to a matching A8 checkout or Godot web pack."""
import argparse
from hashlib import sha256
from pathlib import Path

from animal_routines import ROOT, overlay

SCRIPTS = ("perching_birds", "flight_feathers", "animal_mammal_lod", "animal_bird_lod", "animal_render", "animal_focus")
SHADERS = ("animal_coat.gdshader", "animal_focus.gdshader")
MODULES = tuple(s+".gd" for s in SCRIPTS) + SHADERS
HOOKS = {
    "ground_contacts.gd": [
        ("var strength=1.", 'var strength=1.\nvar animals=preload("res://animal_render.gd").new()'),
        (" if not batch:return", " if not batch:return\n animals.update(g)"),
        (' for i in range(1,g.cast.size()):',
         ' animals.contacts(g,self)\n for i in range(1,g.cast.size()):'),
    ],
    "village_birds.gd": [
        ("func setup(g):", "func setup(g):\n b.anatomical=true"),
    ],
    "cinema.gd": [],
}


def change(name, data):
    if name == "cinema.gd":
        director = (ROOT/name).read_bytes()
        if data != director and sha256(data).hexdigest() != "145613d651cbfc1da26eb9f6e436b95e6f5e0b35b55679999d7c6fe9cf9fe9d8":
            raise ValueError("Director has local edits. Merge its animal focus changes separately.")
        return director
    text = data.decode()
    for old, new in HOOKS[name]:
        if new in text:
            continue
        if text.count(old) != 1:
            raise ValueError(f"Unexpected {name} around {old!r}. No files changed.")
        text = text.replace(old, new)
    return text.encode()


def install(target):
    changes = {n: change(n, (target/n).read_bytes()) for n in HOOKS}
    for name in MODULES:
        data = (ROOT/name).read_bytes()
        if (target/name).exists() and (target/name).read_bytes() != data:
            raise ValueError(f"Existing {name} differs")
        changes[name] = data
    build = target/"perf/build.py"
    if build.exists():
        script = build.read_text()
        for token, files in [("'ground_contacts',", SCRIPTS), ("'film_grade.gdshader',", SHADERS)]:
            missing = [repr(n) for n in files if repr(n) not in script]
            if missing:
                if script.count(token) != 1:
                    raise ValueError("Unknown exporter layout. No files changed.")
                script = script.replace(token, token + ",".join(missing) + ",")
        changes["perf/build.py"] = script.encode()
    for name, data in changes.items():
        path = target/name
        if not path.exists() or path.read_bytes() != data:
            path.write_bytes(data)
            print("Updated", name)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    choice = cli.add_mutually_exclusive_group(required=True)
    choice.add_argument("--source", type=Path)
    choice.add_argument("--pack", type=Path, nargs=2, metavar=("BASE", "OUTPUT"))
    args = cli.parse_args()
    if args.source:
        install(args.source)
    else:
        overlay(*args.pack, hooks=HOOKS, modules=MODULES, patch=change)
