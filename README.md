# MAGIC 🧙

A 2D cartoon pixel-art fantasy platformer built with Godot 4.3.

## Current prototype

- Main menu with Play, World Select, Shop and Settings entries
- Eight selectable fantasy worlds, each with its own color palette and named boss
- Side-view movement, jumping and gravity
- Touch controls for Android
- Fireball spell that consumes mana
- Slime enemies with health bars
- Player health, mana regeneration and restart
- Android APK build through GitHub Actions

## Worlds

1. Emerald Forest — Root Guardian
2. Lava Caves — Lava Golem
3. Frozen Peaks — Ice Dragon
4. Shadow Desert — Sand Worm
5. Sunken Kingdom — Kraken
6. Sky Islands — Storm Phoenix
7. Undead Lands — Skeleton King
8. Chaos Citadel — Lord of Chaos

World selection is available in this prototype. Boss encounters and full level progression are planned for upcoming development.

## Run locally

Open this repository in Godot 4.3 and run `scenes/main.tscn`.

### Controls

- A / D or arrow keys: move
- Space / W / Up: jump
- F / J: cast fireball
- Touch buttons: Android controls

## Android build

Push to `main` or run the **Build MAGIC for Android** workflow manually from the Actions tab. Download the `MAGIC-Android` artifact when the workflow succeeds.
