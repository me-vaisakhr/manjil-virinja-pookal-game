# Phase 17 — Director and cinematic presentation

From a dry outdoor walking view, F10 opens the director camera. Game
time and interaction processing stop while the camera orbits the player.
Only the parked jeep's rigid body freeze state is temporarily overridden
and restored. Escape or F10 restores the previous camera transform, focal
angle, cursor state and vehicle freeze state.

- A/D or drag: orbit; W/S or mouse wheel: dolly; Up/Down: elevation.
- C: wide 58°, normal 42°, telephoto 30° vertical FOV. Dolly distance
  compensates for the focal angle within the safe 1.7–15 m range.
- Space: automatic pan, with obstruction stop. B: 2.39:1 matte.
- E: toggle display colour grade. H: toggle composition guide.
- Touch: More > Director camera; joystick/drag, Pan, Grade, and C/B/H
  in More; Back exits. Existing touch controls remain available.
- The optional grade uses a single scene-colour read, a bounded tone
  curve, weather-aware colour separation and a subtle edge falloff.
  No extra camera, depth render or multi-pass post-processing.
- Compact mode hides the screen-copy rectangle entirely; scope matte
  and camera controls remain. Normal gameplay never draws this layer.
- Director is not a free-flying drone or recording system; it is a
  stationary player-centred camera for composition. Use screen recording
  to capture footage. It does not operate in driving, swimming or modal
  interactions. Physical iPhone Safari interaction and FPS are untested.
- Matched captures show the colour grade with the same path, hour and
  weather; the director demo separately compares the neutral static
  camera against the actual moving in-game director.
