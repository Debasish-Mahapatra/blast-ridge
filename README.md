# Blast Ridge v0.3

A turn-based artillery game for 2–8 players on one Mac. Pick a rival on the rotating map, then aim across the hills between you. Every crater and dirt wall stays on the battlefield, even when the next player attacks from a different direction.

![Eight players choosing targets in Sunset Canyon](screenshots/overview.png)

## Build and play

The current build targets Apple silicon Macs running macOS 14 or later. It uses Swift and AppKit. Install Xcode or the Xcode Command Line Tools, then run the following commands in Terminal.

```sh
git clone https://github.com/Debasish-Mahapatra/blast-ridge.git
cd blast-ridge
./build.sh -O
open "Blast Ridge.app"
```

The script builds and signs the app locally, then runs the game tests. Test images go in `.build/test-output/`. The artwork and sound effects are included, so you can play offline.

## Play a match

1. Choose a player count, edit names, and set each opponent to Human or CPU. Human players take turns at the same keyboard.
2. Pick one of six battlefields. Open Ocean replaces tanks with ships and hills with reefs.
3. Leave Physics off for steady gravity and no wind. Turn it on for shifting wind, stronger gravity, and a shorter aiming guide.
4. Choose up to five special weapons per player or use **Random for all**. Everyone has unlimited standard shells.
5. Pick a target each turn, then adjust the angle and power. Damage to rivals earns points. Hitting yourself costs points. The highest score after eight rounds wins.

![Aiming across the terrain between two players](screenshots/aim.png)

## Controls

| Action | Control |
| --- | --- |
| Rotate the map | Drag the map or press ← / → |
| Choose a target | Click a vehicle or name, or press its player number |
| Change target before firing | T |
| Move | A / D |
| Aim | ← / → |
| Adjust power | ↑ / ↓ |
| Set angle and power together | Drag from your vehicle |
| Cycle weapons | Q / E |
| Fire | Space or Return |
| Pause | Esc |
| Toggle sound | M |

## Weapons

Nuke, Tesla, Pulse, Sunbeam, and Echo leave the ground intact. Nova digs a large crater. Dozer pushes soil forward, Dirt Wall raises cover, and Mud Bomb halves the victim’s movement fuel for one turn.

![Weapon picker showing ammo and terrain effects](screenshots/loadout.png)

## Project files

- `Arena.swift` stores the shared terrain and projects the firing line.
- `Engine.swift` handles turns, ballistics, damage, and CPU aiming.
- `Orbit.swift`, `Paint.swift`, `View.swift`, and `Lobby.swift` draw the battlefield and handle input.
- `main.swift` starts the macOS application. `Tests.swift` runs simulations and checks gameplay.
- `art.py` regenerates the sprites, backgrounds, sound effects, and icon images using Python and Pillow. The build uses the assets already in `art/`.
