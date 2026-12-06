# Last Orbit — Game Postmortem and Architecture Defense

## Project Overview

- **Developer:** Vedant Vaidya
- **Language:** Odin
- **Game library:** Raylib
- **Genre:** Space shooter/Survival

## Project Goals

The goal was to create a complete game with multiple levels, a shared campaign, distinct enemies, and a final escape. Players should feel that their choices and remaining resources matter throughout the campaign.

## What Went Well

1. **Campaign progression and Shared systems:** Health, ammo, fuel, score, and laser charges carry forward so the game feels like one continuous journey. Supply drops and spaceship exhaust use shared helpers that are easier to maintain across levels. Also, in level 5, holding a movement key uses fuel to accelerate. A full tank lasts about 4.5 seconds of continuous thrust. When fuel runs out, the ship can no longer accelerate, but it keeps drifting. If the player enters Level 5 with no fuel, the ship starts with a 100-unit reserve.
2. **Final boss encounter:** A 280-unit proximity field smoothly reduces the player ship’s thrust to 35% and increases velocity damping from 0.85 to 0.71 near the boss. Within 122 units, an outward force pushes the player away to prevent overlap and smooth velocity-based boss movement prevents snap-back during movement.
3. **Level 1 uses procedural wall generation:** The wall layout is generated at runtime, adding variation while keeping the level playable by checking wall placement for clearance.

## What Didn’t Go as Well

1. **Some systems were spread across large files:** Related behavior was harder to find and update. I would separate systems such as supply drops into focused files earlier.
2. **Fixed enemy layouts:** Enemies in Levels 2–4 are placed in map data, so encounters are mostly fixed. I would add controlled procedural enemy generation to more levels to increase replay variety while keeping encounters balanced.
3. **Laser targeting:** Orbital laser removes aliens in its vertical band, while bullet hits are determined by distance. Enemies could be defeated during attacks near the visible camera area, and I couldn’t find a reliable way to make the targeting behavior clearer before finishing.

## What I Would Do Differently

1. Organize the project into focused modules for campaign state, level logic, enemies, effects, scoring, and pickups from the start.
2. Add an endless Mode for players who want to keep playing and also easy/hard difficulty options to provide different challenge levels.
3. Playtest each level continuously, using a checklist for controls, combat, pickups, transitions, and pause behavior.

## Architecture Patterns Used

### Decoupled shared systems

Campaign data carries between levels; laser, supply drop, and effect behavior uses shared helpers.

**Trade-off:** Levels are connected through shared state, so shared helpers reduce duplication

### Data-driven level layouts

Levels 2–4 load map information from text files rather than defining every platform and spawn point directly in the game loop.

**Trade-off:** Text maps are easy to adjust, but the loader must parse them correctly and handle invalid layouts.

### Procedural content generation

Level 1 randomly places wall tiles, while protecting the spawn area and enemy lane.

**Trade-off:** Not fully reguated and its randomized.

## Testing and Verification

The project uses Odin tests marked with `@(test)` to check game rules without starting the interactive game loop. Current tests check that campaign resources carry forward, supply drops grant each reward only once, and Level 5 provides fuel when the player enters with none while preserving fuel they already have.

These tests catch errors in isolated rules, but do not replace playtesting controls, visuals, level transitions, and full gameplay.

**What I would improve:** Add tests for shop purchases, enemy and boss scoring, and fuel use, along with regular playtesting of every level.

## Conclusion

Last Orbit successfully achieved its goal of creating a multi-level space game with campaign progression and a final boss objective. In the future, I would focus on organizing shared systems earlier, adding an endless mode, providing easy and difficult difficulty options, and continuously playtesting each level to improve the overall gameplay experience.

