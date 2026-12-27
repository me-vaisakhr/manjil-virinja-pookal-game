# Phase 15 — Atmospheric lighting

- The clock and weather retain the existing sun, moon, rain and sky shader.
- A 160×160 two-channel canopy field is projected from generated palm and
  broadleaf positions. One bounded, twelve-sample view-ray integral adds
  height-dependent extinction and directional light scattering. No additional
  shadow camera, scene-colour copy or new viewport.
- The canopy shadows approximate foliage transmission rather than using the
  renderer's live per-leaf shadow map. Cloud cover extinguishes solar shafts.
- The overlay runs after the transparent scene and stops at opaque depth;
  submerged geometry is capped at the river waterline. Underwater cameras,
  indoor views, mirrors and clear midday skip the extra pass.
- Compact graphics use the native distance/height fog only. There is no new
  render-target allocation when quality changes or the camera moves.
- Existing web pack override path is preserved. The new source files and
  compatibility shader are included by perf/build.py. An exact incremental
  overlay can be applied to the Phase 14 pack using perf/overlay_atmosphere.py.

Validation: tests/air_volume_checks.gd (19 checks), tests/daylight.gd,
existing vehicle material/road grime and fleet tests, web/check-loader.cjs.
tests/air_replay.gd produces matched actual-renderer views from Phase 14 and
Phase 15 with the same camera, time and weather. Physical phone performance
requires device testing. Transparent depth is approximate, not true volumetric
shadow mapping; the compact preset deliberately omits shafts.
