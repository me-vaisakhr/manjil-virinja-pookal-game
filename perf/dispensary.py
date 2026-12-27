"""Connect the Festival dispensary and HUD to the saved injury record."""
from pathlib import Path

from animal_routines import overlay

PATCHES = {
    "village_health.gd": [
        ('g.prompt="Get cold medicine" if until>0. else "Hospital dispensary"',
         'g.prompt=preload("res://dispensary_care.gd").label(g)'),
        (''' if until<=0.:g.message("No medicine needed today. The dispensary is open all day.");return
 g.menu("Kadavu Hospital   ·   Dispensary\\nA cold after the rain. Medicine is free.",[["Take medicine",treat.bind(g)],["Leave",g.stay]])''',
         ' preload("res://dispensary_care.gd").open(g)'),
    ],
    "shared_hud.gd": [
        ('"%s   ·   %dh to recover"%[recovery.severity,recovery.hours]',
         '"%s · %s"%[recovery.severity,preload("res://dispensary_care.gd").remaining(recovery.hours)]'),
    ],
    "shared_workday.gd": [
        ('"%s · %dh to recover"%[condition.severity,condition.hours]',
         '"%s · %s"%[condition.severity,preload("res://dispensary_care.gd").remaining(condition.hours)]'),
    ],
}


def change(name, data):
    for old, new in PATCHES[name]:
        if data.count(old.encode()) != 1:
            raise ValueError(f"Unexpected {name}. Check the hospital changes before merging.")
        data = data.replace(old.encode(), new.encode())
    return data


def install(source, output):
    overlay(source, output, PATCHES, ("dispensary_care.gd",), change)


if __name__ == "__main__":
    import argparse

    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    install(args.source, args.output)
