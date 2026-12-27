"""Overlay the integrated animal rigs onto the archived A9 preview."""
import argparse
from hashlib import sha256
from pathlib import Path

from animal_routines import ROOT, overlay

A9 = "653ebc2ce5abf8401b0f7315a3110f7decbe58a6dae5f85ca2186e30e63c579b"
REPLACE = ("village_birds.gd", "animal_bird_lod.gd", "animal_coat.gdshader", "animal_render.gd",
           "fauna.gd", "dog_rig.gd", "canine_shape.gd", "canine_legs.gd", "bullock_cart.gd")
ADD = ("perching_birds.gd", "egret_art.gd", "fauna_art.gd", "tabby_face.gd", "wildlife.gd",
       "fauna_tail.gd", "flight_feathers.gd", "pond_heron.gd", "small_mammals.gd", "bovine_detail.gd")


def build(source, output):
    # This preview also replaces the exported bytecode remap for fauna_art.
    # Refuse packs based on a different or locally edited animal branch.
    if sha256(source.read_bytes()).hexdigest() != A9:
        raise ValueError("Expected the unmodified A9 preview pack. Merge other branches from source.")
    overlay(source, output, REPLACE, ADD, lambda name, _: (ROOT/name).read_bytes())


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    build(args.source, args.output)
