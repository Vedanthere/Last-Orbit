<ins>Description</ins>

**Description:** 
Survival game where players control a spaceship, navigate a changing battlefield, avoid enemy attacks, and manage limited resources such as ammo, fuel, and lasers. Across five increasingly difficult levels, players use free movement, destructible defensive structures, and randomly appearing supply drops to survive and achieve the highest score within three lives.

<ins>Core Gameplay Loop</ins>

**The Gameplay Loop:**
The player navigates the battlefield, engages enemies, dodges incoming attacks, manages limited resources, collects supply drops, uses defensive cover, defeats enemy formations, and progresses through increasingly difficult levels.

**Primary Mechanics:**
- Free movement (keys: WASD for movement, space for ammo, L for laser)
- Enemy combat
- Resource collection 
- Dodginging enemy attacks
- Multi-level progression

**Secondary Mechanics:**
- Supply drops with resources (fuel, ammo, lasers)
- Different enemy formation and attack patterns
- Limited lives and score system
- Destructible defensive barriers

**Tertiary Mechanics:(())
- Increasing difficulty across levels
- Player accuracy and resource management


<ins>MDA Framework</ins>

**Mechanics:**
The player can freely move, attack enemies, manage ammo and fuel, use special lasers, collect supply drops, and use destructible barriers while enemies follow different attack patterns.

**Dynamics:**
Players must constantly decide when to move, attack, dodge, use resources, seek supplies, and use cover while adapting to increasingly difficult enemy formations.

**Aesthetics:**
The game creates a feeling of tension, challenge, strategy, and survival as players balance limited resources with unpredictable enemy attacks and try to complete each level without losing all three lives.

<ins>Player Experience</ins>

**How should they feel? (Incorporate Leblanc’s Taxonomy of pleasures):**
Primarily creates challenge through enemy attacks, resource management, and survival, with sensation through movement, explosions, and visual effects. Discovery will be a smaller elements as players encounter new enemy formations, abilities, and level layouts.

**Game Inspirations:**
- Subway surfers for movement pressure 
- Space Invaders for enemy formations and scoring

**Non-Game Inspirations:**
- Military and battlefield operations for resource management and tactical positioning
- Supply drops risk versus reward when collecting resources including special powers

**Genre:**
Survival and Action

**Target Audience (Incorporate Bartle’s Taxonomy):**
Achievers, who enjoy challenging themselves, improving their scores, and completing all five levels. Explorers are also supported through discovering different enemy formations, attack patterns, and resource strategies.

**Progression Over Time:**
The game consists of five levels, with each level increasing the difficulty and introducing new gameplay challenges. Level 1 introduces the core mechanics, including movement, shooting, resource management, enemy attacks, defensive barriers, and supply drops. Level 2 introduces enemy formations making them harder to target and avoid. Level 3 introduces the large enemy and rewards 50 bonus points when destroyed. Level 4 increases the number of enemies capable of attacking. Level 5 combines the mechanics introduced throughout the game with more difficult enemy formations and attack patterns, creating the final survival challenge. The player has three lives shared across the entire game, so losing a life does not restart the whole game (just a respawn at the current level). Losing all three lives results in a game over. This makes resource management and careful movement increasingly important as the player progresses.


**Themes:**
- Survival, Action, Survival, Strategy and Resource Management

**Platform & Tools:**
PC, Odin, Raylib, Github


**Anything else unusual that needs explaining (if applicable):**
At the beginning of the game, the player starts with 100 ammo, 0 laser charges, and 100 fuel. Ammo is used for the player's standard attacks, lasers are a limited special attack, and fuel is consumed as the player moves around. Players can refill these resources by collecting supply drops that appear during each level. Each supply drop provides either 100 ammo, 10 laser charges, or 100 fuel.

Players earn 10 points for defeating regular enemies and 50 points for defeating the large special enemy. Because the score carries across all five levels, players are encouraged to survive while maximizing their points. Points can be utilized for more supply drops within the game to increase the probability of winning the next round. 

