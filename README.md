<p align="center"><img src="branding/manjil-virinja-pookal.png" alt="Manjil Virinja Pookal" width="490"></p>

# Manjil Virinja Pookal (MVP)

[Play in your browser](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/)

An open-world game set in 1980s Kerala. Meet Rajan at the chayakada, catch the Route 12 bus, pick mangoes by the banyan or drive an Ambassador through the monsoon.

## Play

Use a desktop browser with WebGL 2, a keyboard and a mouse. The first download is about 55 MiB including the engine, game assets and lobby artwork. Use the arrow keys and Enter or click to choose a menu item. While loading, browse four illustrated gameplay tips with the left and right arrows or pause the slideshow. Turn off Motion for a still title screen and village loader. Story Mode is marked Coming soon and cannot be selected yet. Press **H** for help, **M** for the map and **E** to interact. See the [play guide](Play2232.txt) for driving controls, jobs and activities.

The browser uses its own local save. Clearing site data can remove it. On macOS the game retains the Kadavu Monsoon 22.3.2 save folder and bundle identifier. Close the older build before playing so only one copy writes your progress.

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
```

## Publish

Install matching Godot export templates, Python 3 and cwebp. Run `sh web/build.sh` to regenerate `docs/`. Run `node web/check-loader.cjs` with Node 22 or newer to check the exported asset loader. Serve that folder over HTTP to test. Commit the generated files alongside the source. The Publish game workflow checks the loader on Node 24 and deploys only `docs/` from `main` using GitHub Actions. The web build stages a copy of the project, saves the vehicle meshes as native Godot resources and checks each render buffer against the original. Both the engine and game pack use content-hashed gzip files. The loader decompresses them as they arrive and compiles WebAssembly as a stream.
