"""Apply the produce, constable and tea stall fixes to the Kadavu preview."""
import argparse
from pathlib import Path

import market_patrol
import produce
import tea_head
from animal_routines import overlay

CHANGES = {
    "family_work.gd": produce.change,
    "market_beat.gd": market_patrol.change,
    "tea_stall.gd": tea_head.change,
}


def install(source, output):
    overlay(source, output, CHANGES, ("produce_work.gd",),
            lambda name, data: CHANGES[name](name, data))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    install(args.source, args.output)
