# Phase 16 — Smoke, fire and heat

* One shared procedural smoke texture for kitchen steam and household
  chimney draught; fire quads use animated noise, softened edges and
  warm cores instead of fixed yellow rods. Stove embers and light shut
  down with the domestic fire or shop opening hours.
* Exhaust uses the existing bounded road-effects batch. Petrol, diesel
  and two-stroke profiles respond to throttle/traffic speed, wind and
  rain. Authoring uses actual two-wheeler silencer ends and approximate
  physical pipe positions for other models. Stopped/parked NPCs do not
  emit; idling player engines can.
* A single local refraction quad handles the nearest hot stove or loaded
  exhaust in full graphics mode. Mirrors, underwater and compact modes omit
  it. No extra viewport. Full mode selects four exhaust emitters and
  caps exhaust at 56 particles; compact selects two, at 24.
* Damage smoke/fire, dust, sparks, spray and the road effect batch are
  retained. The plume is a procedural visual approximation, not fluid
  dynamics. Domestic smoke follows the existing nearest household
  cooking scheduler.
* The web build is reassembled using perf/overlay_combustion.py
  against the Phase 15 release pack; perf/build.py includes all sources.
* Validation: combustion_checks, kitchen, domestic_kitchen, fleet_damage,
  daylight, air_volume_checks, grime_material_checks, road_grime_checks,
  mobile_mirrors and web/check-loader.cjs. Physical iPhone Safari frame
  rate and visual compatibility still need checking.
* tests/combustion_replay.gd supplies scripted matched close-up actual
  game renderer captures of six scenarios.
