# Christmas in Kadavu

In the village on foot, press **F6**. The touch controls offer **Christmas & village visits** under **More**. The Christmas star near the tea shop also opens the menu with **Use** when other interactions are clear. Select the carol, church and pulkoodu, temple, mosque, or tea shop. Travel keeps the current time and weather. Watch the paper stars after sunset. Press **]** to cycle the clock speed.

The courtyard group performs on a 32-second route. The two prayer courtyards and church show short representative moments of prayer. The temple and mosque entrances are viewpoints. The church aisle is open. The new characters do not enter the roaming NPC roster or change existing save keys.

## Sound

Thaaraka Raavu uses the traditional melody of *Deck the Halls*. The arrangement, percussion, wordless tones and three soundscapes are synthesized. The game uses the 32-second music loop and 24-second spatial ambience loops. The 56-second cue is the film score. No recorded prayer or liturgy is used.

From this directory, run the two Python scripts in an empty build folder with Python 3, NumPy, FFmpeg, libogg and libvorbis installed. Copy the four Ogg streams to the game as binary assets. The scripts do not require external sound samples.

```sh
here="$PWD"
root="$(cd ../.. && pwd)"
mkdir -p /tmp/kadavu-music
cd /tmp/kadavu-music
python3 "$here/score.py"
python3 "$here/ambience.py"
for track in carol church temple mosque
do
  cp "$track.ogg" "$root/fleet/noel_$track.kv"
done
```

## Verification

From the project root, run the native and optional packed checks with a temporary user profile. The script instantiates the real village, switches sites, confirms the floor and sound at each stop, checks the route and returns to the tea shop.

```sh
export HOME="$(mktemp -d)"
export CFFIXED_USER_HOME="$HOME"
godot --headless --script "$PWD/tests/christmas.gd" --quit-after 720
python3 perf/build.py --extract-base /tmp/kadavu-original.pck
python3 perf/build.py /tmp/kadavu-original.pck /tmp/kadavu-noel-web.pck
godot --headless --main-pack /tmp/kadavu-noel-web.pck --script "$PWD/tests/christmas.gd" --quit-after 720 -- --stream-terrain --phone
```
