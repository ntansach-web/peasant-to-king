# Peasant to King: technical architecture

A small, original, cute chibi medieval sandbox RPG, played in the browser on a phone.
This note explains the engine choice, the code layout and how to extend it.

## 1. Engine evaluation: Godot 4

| Question | Finding |
| --- | --- |
| Cost and licence | Free, MIT licence, no royalties, no accounts. |
| Mobile web (iPhone Safari) | Works with the **Compatibility (WebGL 2) renderer** and the **single-threaded web export** (Godot 4.3+). The threaded build needs SharedArrayBuffer, which needs COOP/COEP headers that GitHub Pages can't send, and it's been unreliable on iOS. We ship the `nothreads` template. |
| Download size | About 40 MB of WASM (roughly 9 to 10 MB gzipped over the wire), plus a tiny `.pck`. The first load takes a few seconds on 4G, and after that the browser caches it. |
| Touch | Godot gives raw multi-touch events. We build our own joystick and buttons so one thumb can steer while the other gives orders. |
| Future native apps | The same project exports to native iOS and Android later, with better performance and offline play. |
| Tooling cost | The game is built entirely from code and primitive meshes: no paid assets, no plugins, no third-party libraries. |

**Verdict:** Godot 4.7 is a good fit. It's free, it lets us test in the browser today, and the same project can become a native app tomorrow.

### iOS Safari notes for Godot web exports
* Use the **single-threaded** export (`variant/thread_support=false`). We do this.
* Use the **Compatibility renderer** (WebGL 2). Forward+ and Mobile renderers don't run on the web.
* iPhone browsers don't have a real fullscreen API. "Add to Home Screen" gives the most screen space. The page includes `apple-mobile-web-app-capable` for that.
* Memory is tight on older iPhones. We keep geometry tiny, use MultiMesh for trees, use no real-time shadows, and render 3D at 60% resolution by default (Menu → Graphics).
* Audio can only start after the first tap. That's fine because there's no audio yet.
* Saves go to `user://`, which Godot maps to the browser's IndexedDB. Clearing website data erases them. Private Browsing may not keep them.
* `web/shell.html` is our copy of Godot's page shell. If the browser lacks WebGL 2 (for example cloud or remote browsers with no GPU), it shows a friendly "this browser can't run the game" screen with tips, not Godot's raw error.
* Sound effects are synthesised at startup by `src/autoload/sfx.gd`. The music (about 150 KB of OGG in total) is original and comes from `tools/compose_music.py`, so there are no licences to track. The Menu has music (Off/Quiet/On) and sound toggles, which are saved in `user://settings.json`.
* `touch-action: none` on the canvas stops Safari from scrolling or zooming the page during play.

## 1b. Design pillars
These come from Nick's research into what players love and hate in cute army games.
* **Fair, never pay-to-win.** If we ever monetise, it's optional cosmetics only. No VIP heroes, paid generals or speed-ups.
* **No forced ads, energy or stamina timers.** You play as long as you like.
* **Offline first, and saves never wipe.** Progress is stored on the device, and save versions are migrated rather than reset. Cloud saves can come later.
* **Manual control and optional auto.** You can steer your hero or tap *Auto*. You can command troops or just watch. Auto should never become the only fun way to play.
* **Readable touch controls.** Big buttons, a floating joystick, and orders that work while your other thumb is moving.
* **From nothing to a kingdom.** Start with three peasants and grow through clear, frequent upgrades, without grind walls.
* **Short sessions that still feel epic.** A battle lasts minutes and can be huge.

### Name note
Research (Dec 2026) found the title "Peasant to King: Medieval Sim" already on the app stores, and peasanttoking.com is registered. "Peasant to King" stays our working title. Before any store release we'll pick a final name (ideas: *From Fields to Crown*, *The Peasant's Ascent*, *Humble to Highborn*).

## 2. Code layout

```
project.godot            Engine config: landscape, Compatibility renderer, touch emulation
main.tscn / src/main.gd  Root: swaps Title / Map / Battle, shows the "rotate phone" overlay
src/autoload/game_state.gd   Single source of truth + save/load (autoload "GameState")
src/data/                Pure data tables, no logic
    troop_defs.gd        Troop stats and upgrade trees
    world_defs.gd        Settlements, hideouts, loot table
    balance.gd           Every tunable number (speeds, EXP, gold, army growth)
src/core/roster.gd       Player soldiers as individuals (name, type, EXP, kills)
src/art/                 Procedural placeholder art (no image files)
    palette.gd           Shared colours + cached meshes/materials
    chibi_factory.gd     Builds chibi characters from primitives
    world_art.gd         Towns, castle, villages, forests, mountains, lighting
src/campaign/            Open-world map scene + its HUD
src/battle/              Battle scene: units, projectiles, AI loop, HUD
src/ui/                  Theme, touch joystick, touch buttons, menus
tests/                   Headless gameplay tests (run in CI before every deploy)
```

### Key design rules
1. **State lives in `GameState`.** Scenes read it and call its methods. They never save anything themselves. Battle results come back as a plain dictionary (`Battle.make_result()`), and `GameState.apply_battle_result()` turns them into gold, EXP, losses and loot.
2. **Data-driven.** A new troop type is one entry in `TroopDefs` plus an outfit in `ChibiFactory`. A new town is one entry in `WorldDefs`.
3. **Crowd rendering.** Ordinary soldiers are plain data objects (`BattleUnit`, a RefCounted). `CrowdRenderer` draws each troop type as two MultiMeshes (body and weapon arm, merged from the chibi parts with vertex colours). Shadows, health bars, arrows, slash arcs and hit sparks are batched the same way. Only the hero gets a full node-based model, so they stand out. A 150 v 150 battle costs about 4.5 ms a frame natively (spatial grids for separation and target search).
4. **One loop per battle.** `Battle.step()` runs every unit's AI, movement, separation and projectiles itself. There's no physics engine. That keeps it fast on phones and lets tests run battles headlessly and deterministically.
5. **Scenes are built in code.** Plain scripts (`CampaignMap.new()`, `Battle.new()`) mean there are no fragile `.tscn` files to merge, and everything can be read and diffed.
6. **Touch first.** `TouchJoystick` and `TouchButton` work with any finger index. The desktop mouse and keyboard (WASD) still work for testing.

## 3. Gameplay loop (prototype)
Travel (joystick) → enter a town or village (recruit peasants with gold) → find bandits (they chase you) → battle (you fight in person, and troops fight automatically with Charge / Follow / Hold / Retreat) → victory pays gold and loot, and survivors earn EXP → upgrade peasants to Swordsmen or Archers in Party → save → repeat. Bandit parties grow as the days pass.

### Army size scaling
`GameState.battle_size` caps how many soldiers per side are on the field at once (default 10; the Menu offers Auto, 10, 20, 40, 80 or 150). **Auto** starts at 50 on phones and 120 on desktops, then grows by 25% after a smooth battle (over 56 fps) and shrinks by 25% after a choppy one (under 40 fps). Extra troops wait in reserve and march in as others fall. Armies form blocks: infantry in front, archers behind. The battlefield grows with army size.

## 4. Testing
`godot --headless --path . res://tests/test_runner.tscn` runs about 70 checks: roster rules, recruiting, upgrade costs, save/load round trip, time and respawn, full battle simulations (win, lose, even fight), hero auto-attack, archers, each army order, battle-size cap and reinforcements, bandit routing, results, map chase and encounter, town entry, and switching between title, map, battle and map. The GitHub Actions workflow runs them before every web deploy.

## 5. Planned extensions (and where they plug in)
| Feature | Where |
| --- | --- |
| Cavalry | New `TroopDefs` entries + higher speed / charge bonus in `Battle._attack` |
| Castle sieges | New `SiegeBattle` scene reusing `BattleUnit`; walls as blocking zones |
| Kingdom ownership, diplomacy | `GameState.factions` + settlement `owner` field in `WorldDefs` |
| Trading | Settlement inventories in `GameState.settlements`, prices in `Balance` |
| Generals, dynasty | Hero-like named units stored next to `hero` in `GameState` |
| Real art | Replace `ChibiFactory.build()` internals with imported `.glb` models; nothing else changes |
| Audio | Small `Sfx` autoload; first sound after first tap for iOS |
