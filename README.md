# Peasant to King

A cute chibi medieval sandbox RPG prototype for phones, built with **Godot 4.7** and played in the browser.

**Play it:** https://ntansach-web.github.io/peasant-to-king/ (best in landscape. On iPhone, tap Share → Add to Home Screen for full screen)

## The loop
Travel the map → recruit peasants in towns and villages → find (or get chased by) bandits → fight in person beside your troops → win gold, loot and EXP → upgrade peasants to **Swordsmen** or **Archers** → repeat. Bandit bands grow as the days go by.

## Controls
* **Left side of the screen:** a floating joystick (or WASD / arrow keys on a computer).
* **You attack automatically** when an enemy is in reach.
* **Battle orders:** Charge, Follow, Hold, Retreat. Tap *Orders* to command Everyone, only Infantry, or only Archers.
* **Battle modes:** *Hero* (you fight), *Lead* (your hero fights on their own, and the camera pulls back for commanding), *Watch* (free camera spectator).
* **Menu:** save, load, battle size (Auto, or 10 up to 150 per side), graphics quality. *Auto* learns what your phone can handle from how smoothly your battles run.
* **Battle sandbox** (title screen): jump into 25 up to 200 a side to watch huge armies clash.

## Develop
```bash
godot --headless --path . --import
godot --headless --path . res://tests/test_runner.tscn      # gameplay tests
xvfb-run godot --path . --rendering-driver opengl3 res://tests/shots.tscn -- /tmp/shots   # screenshots
godot --headless --path . --export-release "Web" build/web/index.html                     # web build
```
The web build uses the **single-threaded** template, so it runs on GitHub Pages and iOS Safari without special headers.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the engine evaluation, code layout and extension plan.

All names, characters and art are original. The characters are built from simple shapes in code as placeholders.
