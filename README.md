<p align="center"><img src="branding/manjil-virinja-pookal.png" alt="Manjil Virinja Pookal" width="490"></p>

# Manjil Virinja Pookal (MVP)

[Play in your browser](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/)

An open-world game set in 1980s Kerala. Meet Rajan at the chayakada, catch the Route 12 bus, pick mangoes by the banyan or drive an Ambassador through the monsoon.

## Play

Use a browser with WebGL 2. On a phone, rotate to landscape, use the left stick to move or steer and swipe to look around. Tap **Use** to interact and **More** for extra controls. On desktop, use the keyboard and mouse.

The first download is about 55 MiB including the engine, game assets and lobby artwork. Use the arrow keys and Enter or click to choose a menu item. While loading, browse four illustrated gameplay tips with the left and right arrows or pause the slideshow. Turn off Motion for a still title screen and village loader. Story Mode is marked Coming soon and cannot be selected yet. Press **H** for help, **M** for the map and **E** to interact. See the [play guide](Play2232.txt) for driving controls, jobs and activities.

The browser uses its own local save. Clearing site data can remove it. On macOS the game retains the Kadavu Monsoon 22.3.2 save folder and bundle identifier. Close the older build before playing so only one copy writes your progress.

### River and movement in 22.6

From the Kadavu jetty, look down beside the canoe or toward the bridge to see fish and submerged plants. Swim out past the shallows and hold **Ctrl** on a keyboard or **Look** on the touch controls to see underwater. Turn the camera as usual and release to surface. This changes the camera only. Swimming depth and current still follow the river simulation.

In 22.6.1, the cycling mundu folds over both knees with one continuous border. The fold releases when you step off the bicycle. Your saved mundu style stays the same. Walk toward the centre of the veranda stairs for a measured step on each tread.

## Develop

Open `project.godot` in **Godot 4.7.2** and press **F5**. The main scene is `lobby.tscn`. Startup warms the vehicle mesh cache before building `village.tscn` in stages.

Run the checks from the project root. The game checks bypass the menu and skip the normal save.

```sh
godot --headless --script res://lobby_checks.gd
godot --headless -- --test
godot --headless --script res://indicator_checks.gd -- --test
godot --headless --script res://reverse_checks.gd -- --test
godot --headless --script res://passing_checks.gd -- --test
godot --headless --script res://bridge_jump_checks.gd -- --test
godot --headless --script res://river_motion_checks.gd -- --test
```

## Publish

GitHub Pages serves the mobile and desktop browser release from `docs/`. The mobile release combines the terrain streaming and graphics settings of the 22.5.2 web export with shared gameplay scripts and shaders from the editable project. Its browser controls and HUD are in `docs/`. The GDScript overrides in `perf/` prepare the first camera views and tea animation during loading, reuse geometry and adapt to slow frames.

Follow the [mobile build and test instructions](perf/README.md) to recover the base export and rebuild the three compressed game files. Run `node tests/touch.cjs` and `node web/check-loader.cjs` with Node 22 or newer. Serve `docs/` over HTTP to test. Commit the generated files alongside the source. The Publish game workflow checks the loader on Node 24 and deploys `docs/` from `main`.

To export the standalone desktop browser build separately, install matching Godot export templates, Python 3 and cwebp. Run `WEB_TARGET="$PWD/build/web" sh web/build.sh`. Running the legacy exporter without setting a separate target replaces the Pages build.
