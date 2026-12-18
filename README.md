<p align="center"><img src="branding/manjil-virinja-pookal.png" alt="Manjil Virinja Pookal" width="530"></p>

# Manjil Virinja Pookal (MVP)

An open-world game set in 1980s Kerala. Meet Rajan at the chayakada, catch the Route 12 bus, pick mangoes by the banyan or drive an Ambassador through the monsoon.

## Play from source

Open `project.godot` in **Godot 4.7.2** and press **F5**. The main scene is `lobby.tscn`. Press **H** for help, **M** for the map and **E** to interact. See the [play guide](Play2232.txt) for driving controls, jobs and activities.

## Project history

The tag `kadavu-22.3.2` preserves the last Kadavu Monsoon source snapshot. MVP retains the original save folder (`Kadavu 1984`) and macOS bundle identifier for continuity. Close the older build before playing so only one copy updates your save.

## Vehicle lighting checks

Run from the project root with Godot on your PATH.

```sh
godot --headless --path . --script res://indicator_checks.gd
godot --headless --path . --script res://reverse_checks.gd
```
