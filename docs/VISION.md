# PEASANT TO KING — LONG-TERM GAMEPLAY & PLAYER RETENTION

> Nick's vision document (10 Dec 2026), saved verbatim. This is the source of truth for design decisions.

## 1. Game vision

Create a cute, mobile-friendly medieval sandbox RPG inspired by the freedom and progression of Mount & Blade II: Bannerlord.

Start as a humble peasant, recruit villagers, fight bandits, upgrade soldiers, build an army, conquer castles and eventually become king.

The game should provide months of enjoyable gameplay through meaningful progression, exploration and conquest, not artificial waiting or repetitive grinding.

## 2. Progression targets

Balance progression around actual hours played, not calendar days.

| Playtime | Achievement | Army size |
|---|---|---|
| 5 minutes | First victory | 3–5 |
| 30 minutes | First bandit boss | 10–15 |
| 1 hour | Experienced adventurer | 15–25 |
| 3 hours | Become a Captain | 25–40 |
| 5 hours | Mercenary contracts | 40–60 |
| 10 hours | Defeat an enemy lord | 60–100 |
| 15 hours | Capture first small castle | 100–150 |
| 25 hours | Capture first major town | 150–200 |
| 40 hours | Establish own kingdom | 200–300 |
| 60–100+ hours | Conquer rival kingdoms | 300+ |

These are initial balancing targets. Players must be free to progress faster through successful gameplay.

## 3. Core gameplay loop

Explore → Fight → Earn Gold, EXP and Loot → Recruit → Upgrade → Fight Stronger Enemies → Conquer Territory.

Every battle should provide meaningful progress.

* Every 2–3 minutes: Battle, discovery or interesting encounter.
* Every 5–10 minutes: Opportunity for an upgrade or reward.
* Every 30 minutes: Noticeable improvement in army strength.
* Every few hours: Unlock meaningful new gameplay.

## 4. Combat

* Both armies fight head-on.
* Soldiers automatically attack nearby enemies.
* Archers attack from range.
* Cavalry moves faster.
* Higher-tier soldiers have better overall stats.
* Battle outcomes depend naturally on army size, health, damage, armour, attack speed and range.
* No rock-paper-scissors combat system.
* No artificial troop counter bonuses.
* No complicated formations or morale systems.
* Preserve Hero, Lead and Watch modes.
* Preserve Charge, Follow, Hold and Retreat commands.
* Keep battles fast, visually satisfying and enjoyable to watch.

## 5. Living world map

Create a dynamic world where NPCs operate independently of the player.

* Enemy lords travel and recruit soldiers.
* Merchants travel between towns.
* Bandits roam and attack travellers.
* Kingdoms declare wars.
* NPC armies fight each other.
* Castles and towns can change ownership.
* Villages can request assistance.
* New opportunities appear as the world changes.

The world should feel alive rather than like a collection of static levels.

## 6. Exploration and random encounters

Include:

* Treasure chests.
* Abandoned carts.
* Wandering merchants.
* Ancient shrines.
* Ruined watchtowers.
* Lost travellers.
* Bandit ambushes.
* Hidden camps.
* Villagers needing assistance.
* Rare roaming bosses.

Encounters should offer different rewards and experiences to prevent repetitive gameplay.

## 7. Equipment and loot

Introduce hero weapons, armour, shields and horses.

Equipment rarities:

* Common.
* Uncommon.
* Rare.
* Epic.
* Legendary.

Equipment should visibly change the hero’s appearance.

Rare equipment can be discovered through exploration, defeating bosses, winning battles and completing quests.

Avoid making progression entirely dependent on random loot.

## 8. Troop progression

Preserve the existing three-tier, ten-unit troop upgrade system.

* Peasant → Swordsman → Royal Guard or Berserker.
* Peasant → Archer → Longbowman.
* Peasant → Spearman → Pikeman.
* Peasant → Horseman → Knight.

Soldiers gain EXP through battles and require gold to upgrade.

Include individual upgrades, bulk upgrades and clear upgrade indicators.

Make players feel attached to their experienced soldiers.

## 9. Named bandit bosses

Create unique bandit bosses with funny personalities, distinctive appearances, different army sizes and special equipment rewards.

Defeating bosses should feel like a major achievement.

Introduce progressively stronger bosses as players explore new regions.

## 10. Personal companions

Allow players to recruit named companions with unique appearances, personalities and equipment.

Companions can:

* Fight alongside the hero.
* Gain experience.
* Upgrade their equipment.
* Eventually command separate armies.
* Defend owned castles and towns.

## 11. Castle and town conquest

Capturing the first castle should unlock a new stage of gameplay rather than feel like the end of the game.

Players can:

* Collect taxes.
* Recruit soldiers.
* Upgrade buildings.
* Station defenders.
* Generate income.
* Defend against enemy armies.
* Expand their territory.
* Appoint commanders.

Eventually, players can establish their own kingdom, form alliances and conquer rival kingdoms.

## 12. Losing battles

Do not punish players so severely that they lose weeks of progress.

When defeated:

* Some soldiers escape.
* Some soldiers become wounded.
* Some soldiers are captured.
* Some soldiers are permanently lost.
* The hero retains character progression.
* The player may lose some gold and equipment.

Defeat should create an opportunity for a comeback, not force players to restart.

## 13. Player-friendly design

* No forced waiting timers.
* No energy restrictions.
* No deliberately slow grinding.
* No forced advertisements interrupting battles.
* No pay-to-win requirements.
* No unnecessarily complicated controls.
* Automatically save progress.
* Allow short and long play sessions.
* Reward players for playing rather than punishing them for being offline.

## 14. Development priorities

PHASE 1 — Core gameplay:

* Smooth automatic battles.
* Recruitment.
* Troop upgrades.
* Hero equipment and levelling.
* Random map encounters.
* Bandit bosses and loot.

PHASE 2 — World expansion:

* NPC roaming armies.
* Mercenary contracts.
* Additional towns and villages.
* Enemy lords.
* Castle conquest.
* Factions arrive (see section 14a).

PHASE 3 — Territory management:

* Castle and town ownership.
* Taxes and income.
* Building upgrades.
* Companions and AI commanders.
* Territory defence.

PHASE 4 — Kingdom gameplay:

* Kingdom creation.
* Diplomacy.
* Alliances.
* Kingdom wars.
* Large-scale conquest.
* Endgame content.
* Factions at full depth: wars, peace and changing borders (see section 14a).

## 14a. Factions (Nick, 2026-12-10)

Like Mount & Blade's factions or better, with cute art and real depth. A pillar of Phases 2 and 4. Don't build it until Phase 1 is finished.

* Several distinct, original cultures. Each has its own look and colours, its own troop tree, and its own towns and castles.
* Every faction has a king and roaming lords with their own armies.
* Factions go to war and make peace with each other, and territory changes hands.
* The player can join a faction as a mercenary or a vassal, rebel against it, or found their own kingdom.
* Code note: keep faction data (culture, troop tree, colours) data-driven so it can plug in later.

## 15. Beta testing targets

Initial aspirational targets:

* First battle completion: 90%+.
* First troop upgrade completion: 75%+.
* Day 1 retention: 40%+.
* Day 7 retention: 20%+.
* Day 30 retention: 8–10%+.

Observe real players to identify confusing controls, boring sections, excessive grinding and enjoyable moments.

Adjust progression and rewards based on actual player behaviour.

## 16. Important development instructions

* Continue from the existing game.
* Do not rebuild or remove working features unnecessarily.
* Preserve the cute, original 3D chibi art style.
* Prioritise mobile performance.
* Test battles at 50v50, 100v100 and 200v200 before increasing battle sizes.
* Implement features gradually and test each phase.
* Prioritise enjoyable gameplay before monetisation.

## Final game philosophy

Simple combat. Deep progression. Living world. Freedom to explore. Satisfying army growth. Months of meaningful gameplay.

Start with a stick. Recruit a farmer. Build an army. Conquer a castle. Become a king.
