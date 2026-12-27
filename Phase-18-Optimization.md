# Phase 18 — Final optimization and integration

The preceding vehicle and environment realism phases remain enabled. This
phase reduces redundant CPU and rendering work; it is not a lower-quality
graphics preset.

* Canopy shading: a static 32 m spatial grid queries the sun-projected
  footprint expanded by actual crown extents. Preserve raster blend order.
  Reuse a tightly packed RG8 staging array and the same 160 x 160 texture.
  Three actual-position equivalence tests compare all 51,200 bytes per
  field against Phase 17; all match. Candidate counts: 132, 217 and 74
  out of 4,074 crowns. Interleaved median times (old raster only versus
  new raster plus texture upload): 37.209/28.095, 23.345/18.704,
  10.884/7.886 ms. Software/headless host, not device FPS.
* Wet-road sampling: skip a second noise sample only if its full possible
  contribution cannot change the smoothstep (zero or saturated).
  At four water levels, 5,315 of 16,000 queries skip that second sample
  (16.6% fewer samples in this workload), maximum depth difference zero.
  Cache unchanged standing-water/road-film uniforms, resetting the cache
  automatically if the ground material changes. Existing wet physics and
  visual shader are unchanged.
* Road effects: simulation still runs every physics tick. Submit the
  existing MultiMesh after the final camera transform on each displayed
  frame. With 120 live particles, two physics steps per displayed frame,
  60 frames, measured instance-property submissions drop 43,200 to
  21,600. The 120-particle positions, velocities, age, colors, random seeds,
  visual transforms and visible count are unchanged versus eager submission.
  Camera rotation in director mode refreshes billboards; unchanged paused
  views reuse their batch. No new renderer, texture, viewport or quality
  reduction.
* Final touch suite includes director pan/lens/framing/exit label transitions.
* Verification: tests/phase18_checks.gd and tests/phase18_profile.gd.
  The profile captures native Compatibility renders from the exact packs,
  with fixed time, scene, camera and exhaust seed. Random vehicle paint
  and pedestrian decoration may differ. Comparisons are not device FPS.
* Build: perf/overlay_optimization.py appends the changed source to the
  Phase 17 release pack. perf/build.py already includes these source files.
  The complete current web export lives in docs/. No remote deployment.
* iPhone Safari on actual hardware, long-session soak performance and
  gameplay across every optional village task remain unverified.
