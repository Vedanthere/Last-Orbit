# Last Orbit — Game Postmortem and Architecture Defense

## Project Overview

- **Developer:** Vedant Vaidya
- **Language:** Odin
- **Game library:** Raylib
- **Genre:** Space shooter/Survival

## Project Goals

The goal was to create a complete game with multiple levels, a shared campaign, distinct enemies, and a final escape. Players should feel that their choices and remaining resources matter throughout the campaign.

## What Went Well

1. **Campaign progression and Shared systems connected the levels.** Health, ammo, fuel, score, and laser charges carry forward so the game feels like one continuous journey. Supply drops and spaceship exhaust use shared helpers that are easier to maintain across levels.
2. **Final boss movement created a more dynamic encounter.** A 280-unit proximity field smoothly reduces the player ship’s thrust to 35% and increases velocity damping from 0.85 to 0.71 near the boss. Within 122 units, an outward force pushes the player away to prevent overlap. Purple particles reinforce the proximity effect, and smooth velocity-based boss movement prevents snap-back during movement.
3. **Level 1 uses procedural wall generation.** The wall layout is generated at runtime, adding variation while keeping the level playable by checking wall placement for clearance.

## What Didn’t Go as Well

1. **Some systems were spread across large files.** Related behavior was harder to find and update. I would separate systems such as supply drops into focused files earlier.
2. **Procedural enemy generation was limited to Level 5.** Enemies in Levels 2–4 are placed in map data, so encounters are mostly fixed. I would add controlled procedural enemy generation to more levels to increase replay variety while keeping encounters balanced.
3. **Level 5 targeting was difficult to reason about.** The orbital laser removes aliens in its vertical band, while bullet hits are determined by distance. Enemies could be defeated during attacks near the visible camera area, and I couldn’t find a reliable way to make the targeting behavior clearer before finishing. I would add collision visualizations and constrain attack checks to the intended range and targets.

## What I Would Do Differently

1. Organize the project into focused modules for campaign state, level logic, enemies, effects, scoring, and pickups from the start.
2. Add an endless Mode for players who want to keep playing and also add Easy and Hard difficulty options to provide different challenge levels.
3. Playtest each level continuously, using a checklist for controls, combat, pickups, transitions, and pause behavior.

## Architecture Patterns Used

### Shared campaign state

A `Campaign_State` stores resources such as health, ammo, fuel, score, and laser charges. Level transitions pass that state forward so progress continues between levels.

**Trade-off:** Levels are connected through shared state, so transitions must handle that state consistently.

### Data-driven level layouts

Levels 2–4 load map information from text files rather than defining every platform and spawn point directly in the game loop.

**Trade-off:** Text maps are easy to adjust, but the loader must parse them correctly and handle invalid layouts.

### Shared helper procedures

Repeated behavior, including supply drop creation, updates, drawing, and collection, is grouped into reusable procedures in `supply_drop.odin`.

**Trade-off:** Shared helpers reduce duplication, but need to support each level’s requirements without changing behavior unexpectedly.

### Fixed-size entity collections

Enemies, bullets, and particles are stored in fixed-size arrays and updated in loops.

**Trade-off:** This keeps runtime allocation simple, but each collection has a capacity limit to consider.

## Testing and Verification

The project uses Odin tests marked with `@(test)` to check game rules without starting the interactive game loop. Current tests check that campaign resources carry forward, supply drops grant each reward only once, and Level 5 provides fuel when the player enters with none while preserving fuel they already have.

These tests catch errors in isolated rules, but do not replace playtesting controls, visuals, level transitions, and full gameplay.

**What I would improve:** Add tests for shop purchases, enemy and boss scoring, and fuel use, along with regular playtesting of every level.

## Conclusion

Last Orbit achieved its goal of creating a multi-level space game with campaign progression and a final boss objective. In a future project, I would organize shared systems earlier, define common gameplay rules up front, and playtest each level continuously.



Last-Orbit/
├── assets/                      Game art, sprites, and audio files.
├── data/                        Level maps and gameplay configuration data.
│   ├── level2.txt               Text layout for Level 2.
│   ├── level3.txt               Text layout for Level 3.
│   ├── level4.txt               Text layout for Level 4.
│   ├── enemy.odin               Enemy configuration data.
│   ├── player.odin              Player configuration data.
│   └── player-shooting.odin     Player weapon configuration data.
├── docs/                        Game documentation.
│   └── gdd.md                   The Game Design Document.
├── src/                         Odin source code for the game.
│   ├── main.odin                Initializes the game and starts the main campaign.
│   ├── menu.odin                Draws and handles the title menu and pause screen.
│   ├── missions.odin            Runs the gameplay loops for Levels 2–5.
│   ├── level.odin               Defines shared level data, map loading, and gameplay helpers.
│   ├── supply_drop.odin         Creates, updates, draws, and awards supply drops.
│   ├── environment.odin          Draws level scenery, platforms, and HUD elements.
│   ├── effects.odin             Updates and draws the spaceship exhaust effect.
│   ├── player.odin              Defines the player data structure.
│   ├── enemy.odin               Defines enemy behavior and data.
│   ├── shooting.odin            Handles player bullets and shooting logic.
│   ├── vehicle.odin             Handles vehicle enemies.
│   ├── wall.odin                Generates Level 1 walls and checks wall placement.
│   └── campaign_test.odin       Tests campaign resource carryover, supply drops, and fuel.
├── ATTRIBUTION.md               Credits third-party assets and AI log usage.
├── POSTMORTEM.md                Reviews what went well and what could improve.
└── README.md                    Explains the game and how to build and run it.




