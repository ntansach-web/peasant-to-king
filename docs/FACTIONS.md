# The Four Kingdoms (Phase 2 design, not built yet)

From Nick's plan (2026-12-10, drafted with ChatGPT). Four fictional nations, each with its own identity, architecture, soldiers and a slightly ridiculous ruler. They come in with Phase 2 (lords, armies, castle conquest) and reach full depth in Phase 4 (kingdom wars). See docs/VISION.md section 14a.

ChatGPT's preview pictures are inspiration only. Don't use them as game assets. All art stays original and is built in code, like the rest of the game.

## 1. Oakmere Kingdom (where the player starts)
- **Colours:** forest green, gold and cream.
- **Banner:** a golden oak tree.
- **Region:** green hills, fertile farmland, rivers and peaceful villages.
- **Personality:** friendly farmers who get surprisingly fierce when someone steals their potatoes.
- **Troops:** green tunics, rounded helmets, wooden shields and polished silver armour.
- **Ruler:** King Tater the Third, who believes any political problem can be solved over dinner.
- **Why the start:** the peaceful green land suits the humble peasant beginning. The other regions become exciting places to explore.

## 2. Frostboulder Dominion
- **Colours:** ice blue, silver and white.
- **Banner:** a white bear holding a hammer.
- **Region:** snowy mountains, frozen lakes, mines and enormous stone fortresses.
- **Personality:** tough mountain folk who call an avalanche mild weather.
- **Troops:** thick fur collars, chunky steel armour, heavy axes and round helmets.
- **Ruler:** King Bjorn B…boots, who refuses to wear a crown because it makes his ears cold. (The surname is cut off in the screenshot. Confirm it with Nick.)

## 3. Sunwhistle Realm
- **Colours:** orange, turquoise and gold.
- **Banner:** a smiling sun with crossed swords.
- **Region:** golden deserts, colourful markets, hidden oases and sandstone castles.
- **Personality:** cheerful merchants who would haggle over the price of their own ransom.
- **Troops:** flowing scarves, light bronze armour, curved swords and colourful shields.
- **Ruler:** Queen Penny Pinch, who charges visiting kings for parking their horses.

## 4. Moonthorn Empire
- **Colours:** purple, charcoal and lavender.
- **Banner:** a black raven beneath a crescent moon.
- **Region:** misty forests, mysterious swamps, giant mushrooms and ancient castles.
- **Personality:** dramatic warriors who badly want everyone to think they're mysterious.
- **Troops:** dark armour, purple capes, feathered helmets and pointed shields.
- **Ruler:** Emperor Doombert, who practises his evil laugh in front of a mirror every morning.

## Starting world balance (proposed)

| Nation | Towns | Castles |
|---|---|---|
| Oakmere | 3 | 4 |
| Frostboulder | 2 | 5 |
| Sunwhistle | 4 | 3 |
| Moonthorn | 3 | 4 |
| **Total** | **12** | **16** |

The draft also had a villages column. Its numbers were cut off in the screenshot. A good default is 2 to 3 villages per town.

## How the nations work
- Each nation recruits soldiers, trades, declares war and conquers territory on its own.
- Players can join any nation, work as a mercenary, or stay independent.
- Each nation has its own look for our existing troop types (Peasant → Swordsman / Archer / Spearman → tier 3). Troops differ by **stats only**: no faction counters and no guaranteed advantages.
- Soldiers keep their home nation's look after they join the player's army.
- Later on, the player can found a **fifth kingdom** with their own name, banner and colours.

## How it plugs into the code
- `src/data/faction_defs.gd` holds the data now: name, colours, banner, ruler, region, and a troop look per nation. Nothing reads it yet.
- Troop *stats* stay in `TroopDefs` and are shared by everyone. A nation changes only the **look** (an outfit override on the same troop type) and maybe a small, flat stat tweak.
- When we build it:
  - Each soldier in the roster gets a `faction` key.
  - `ChibiFactory.build()` takes a faction and merges `FactionDefs.outfit(faction, type)` over the base outfit, the same way hero gear already does.
  - The crowd mesh cache key becomes `type|faction|team`.
- Each settlement in `WorldDefs.SETTLEMENTS` gets an `owner` faction. Its banner and colours come from `FactionDefs`.
- Bigger systems for Phase 2: lords as roaming armies (reusing bandit-party movement), relations and war/peace between factions, and castle sieges.
