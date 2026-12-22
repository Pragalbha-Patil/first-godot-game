# First Knight — Roguelite Design & Implementation Reference

Living reference for the conversion of the original Godot platformer into **First Knight**, a top-down gothic survivor roguelite.

## 1. Product vision

**First Knight** is a tense, readable action roguelite built around ten-minute runs. The player moves through a scrolling top-down arena while weapons attack automatically. Positioning, build choices, an aimed active ability, and increasingly dangerous enemy formations decide whether the knight survives long enough to face the biome boss.

The intended tone is gothic horror rather than graphic horror: ruined keeps, moonlit graveyards, torchlight, deep shadows, corrupted slimes, animated armor, ravens, and spectral enemies.

### Design pillars

1. **Movement is the main defense** — attacks are mostly automatic, leaving attention for spacing, routes, and threat prioritization.
2. **Every level-up changes the run** — choices should create recognizable builds, not small invisible stat increases.
3. **Pressure rises continuously** — enemy density, speed, formations, elites, and hazards escalate throughout each run.
4. **Readable chaos** — silhouettes, telegraphs, damage feedback, pickup magnetism, and restrained effects preserve clarity.
5. **Failure still reveals possibilities** — permanent progression unlocks options rather than merely inflating stats.
6. **Short, replayable sessions** — the first biome targets a complete ten-minute loop with little downtime.

## 2. Confirmed direction

| Area | Decision |
| --- | --- |
| Name | **First Knight** |
| Genre | Top-down survivor roguelite |
| Engine | Godot 4.8 |
| Camera | Scrolling top-down arena |
| Combat | Automatic weapons plus one aimed active ability |
| Run length | 10 minutes for the first biome |
| Difficulty | Continuous time-based escalation with additional milestone spikes |
| Mood | Gothic horror pixel fantasy |
| Meta progression | Unlock weapons, relics, and starting options; avoid mandatory permanent stat grinding |
| First milestone | One polished biome, boss, and complete run loop |
| Initial platforms | Windows and Web |

## 3. Core run loop

1. Choose a starting weapon and any unlocked starting relic.
2. Enter a seeded arena with a fresh level-one character.
3. Move, evade, and use the aimed active ability while weapons fire automatically.
4. Defeated enemies drop experience shards and occasional resources.
5. Level-ups pause the action and present three upgrade choices.
6. Timed milestones introduce new enemy types, formations, hazards, and elites.
7. Survive to 10:00 and defeat the biome boss.
8. Convert run rewards into unlock progress, record results, and begin another run.

### Ten-minute pacing target

| Time | Intended pressure |
| --- | --- |
| 0:00–1:00 | Learn the starting weapon; slow melee enemies |
| 1:00–2:30 | Second enemy type, larger groups, first level-up synergies |
| 2:30 | First elite and guaranteed meaningful reward |
| 2:30–5:00 | Ranged pressure, mixed formations, environmental obstruction |
| 5:00 | Mini-event: dense wave or elite pair; healing opportunity afterward |
| 5:00–7:30 | Faster enemies and more aggressive spawn geometry |
| 7:30 | Final elite milestone; build should be largely defined |
| 7:30–9:45 | Peak density with controlled spawn budget growth |
| 9:45 | Arena briefly clears and boss warning begins |
| 10:00 | Boss enters; normal spawns reduce but do not disappear |

Difficulty must rise through a spawn budget and director, not by multiplying every stat indiscriminately. New behaviors and formations are preferable to excessive enemy health.

## 4. Combat model

### Player

- Eight-direction movement with acceleration and responsive deceleration.
- Short dash with invulnerability frames and a visible cooldown.
- Health, armor, movement speed, pickup radius, luck, and cooldown stats.
- Contact damage uses brief invulnerability and directional knockback.
- No jumping or platform collision in the roguelite mode.

### Automatic weapons

Initial vertical-slice weapon set:

| Weapon | Role | Targeting | Upgrade identity |
| --- | --- | --- | --- |
| Knight's Blade | Reliable close-range sweep | Nearest enemy | Arc, damage, extra swings, bleed |
| Blessed Daggers | Rapid precision projectiles | Nearest enemy | Projectile count, pierce, critical hits |
| Orbiting Ward | Defensive orbiting blades | Player-centered | Count, radius, speed, knockback |
| Grave Lantern | Slow area pulses | Player-centered area | Radius, duration, curse, cooldown |

Weapons have a maximum level and visibly transform at key tiers. Later progression may unlock evolved forms when a weapon and matching relic reach their requirements.

### Aimed active ability

The starting active is **Knight's Charge**:

- Aim with mouse or right stick.
- Press the active input to charge a short distance and strike through enemies.
- Grants brief invulnerability but has a substantial cooldown.
- Supports upgrades for width, impact damage, cooldown, aftershock, and guard restoration.
- Keyboard fallback aims toward the cursor, last right-stick direction, or movement direction.

### Damage rules

- Central damage calculation with typed damage data rather than ad hoc enemy calls.
- Hit cooldowns prevent multi-frame collision damage.
- Critical hits, armor, knockback, status effects, and invulnerability use explicit components.
- Damage numbers are optional and pooled; important hits remain readable through color and scale.

## 5. Enemies and boss

### First biome: The Fallen Courtyard

| Enemy | Behavior |
| --- | --- |
| Corrupted Slime | Direct pursuer; basic pressure unit |
| Bone Hound | Fast flanker that pauses before lunging |
| Hollow Archer | Maintains distance and fires telegraphed bolts |
| Grave Bat | Swoops through the player in timed passes |
| Haunted Armor | Slow, durable blocker with a frontal guard |
| Elite variants | Larger silhouette, one added modifier, guaranteed reward |

Enemies use steering and separation so crowds surround the player without forming a single overlapping stack. Object pooling will be introduced when profiling shows allocation pressure.

### Boss: The Slime King, Reformed

The existing Slime King theme remains but is rebuilt for top-down combat:

- Leap markers followed by area impacts.
- Radial shockwave rings with safe gaps.
- Summoned corrupted slimes at health thresholds.
- Short vulnerable windows after major attacks.
- A final phase that combines attacks without removing telegraphs.

The boss should test movement and the player's completed build, not require a specific weapon.

## 6. Builds, rewards, and progression

### Level-up choices

- Present three choices from a weighted pool.
- At least one choice should improve an owned weapon when possible.
- Do not offer maxed upgrades or mutually exclusive invalid combinations.
- New weapons are limited by weapon slots; relics use separate slots.
- Rerolls and banishes are later unlocks.

### Relics

Initial relic concepts:

- **Bloodstone:** critical hits have a small healing chance.
- **Iron Rosary:** armor and contact-damage resistance.
- **Moon Sigil:** cooldown reduction, but stronger elite spawns.
- **Grave Magnet:** pickup radius and shard value.
- **Thorn Crown:** retaliation damage after taking a hit.
- **Pilgrim's Boots:** movement speed and longer dash cooldown.

Relics should carry tradeoffs or build hooks wherever possible.

### Meta progression

Permanent currency unlocks:

- New starting weapons.
- New relics added to the run pool.
- Alternate active abilities.
- New characters or knight aspects with side-grade starting traits.
- Additional biomes and difficulty modifiers.

Avoid an endless permanent damage/health upgrade tree. A new player should be able to win through skill and a good build.

## 7. Architecture target

### Autoloads

- `Game` — settings, unlocks, run history, seed selection, and profile persistence.
- `Audio` — music states and pooled global SFX if needed.
- `ContentDB` — typed weapon, upgrade, relic, enemy, and biome definitions.

### Runtime composition

| System | Responsibility |
| --- | --- |
| `RunManager` | Run state, timer, pause, victory/defeat, rewards, seeded RNG |
| `ArenaGenerator` | Arena bounds, obstacles, decoration, spawn-safe regions |
| `SpawnDirector` | Spawn budget, enemy tables, milestones, elite events, boss transition |
| `Player` | Top-down movement, health, dash, stats, active ability |
| `WeaponController` | Equipped weapons, cooldowns, targeting, weapon upgrades |
| `ExperienceSystem` | Shards, XP curve, level-up queue, pickup magnetism |
| `UpgradeDraft` | Weighted three-choice drafting and validity rules |
| `Enemy` components | Health, movement/steering, attacks, drops, status effects |
| `HUD` | Health, XP, timer, level, weapons, cooldowns, boss health |

Data-heavy content should use custom `Resource` types so new weapons and enemies can be added without expanding large match statements.

## 8. Reuse and replacement plan

### Reuse

- Godot 4.8 project setup and export presets.
- Save/settings infrastructure and audio buses.
- Main menu styling foundation, pause/settings menus, pixel fonts, and responsive UI helpers.
- Existing slime, boss, coin, fruit, portal, and tile art where appropriate.
- Screen shake, hit flash, audio assets, and test-runner approach.

### Replace or retire

- Side-view platformer player controller and camera.
- Tile-column procedural platform generator and level-select progression.
- Coin-gated portals, kill zones, moving platforms, and tutorial labels.
- Platform patrol AI and stomp-to-kill combat.
- Five-level linear campaign as the primary mode.

Retired platformer code may remain temporarily during the vertical slice but must not complicate the new runtime architecture. Delete it after the new loop is verified.

## 9. Vertical-slice objectives

### Phase A — Foundation

- [x] Confirm name, genre, camera, combat model, run length, tone, and progression philosophy.
- [x] Document the full conversion plan.
- [x] Rename project-facing metadata and menus to First Knight.
- [x] Add top-down movement and active-ability input actions.
- [x] Create the new run scene independently from the old platformer scene.
- [ ] Establish typed content resources for weapons, relics, enemies, and biomes.

### Phase B — Playable combat

- [x] Implement top-down movement, dash, aiming, damage, and death.
- [x] Implement nearest-enemy targeting and Knight's Charge.
- [ ] Build Knight's Blade and Blessed Daggers.
- [ ] Build Corrupted Slime and one contrasting ranged or lunging enemy. (Basic pursuer implemented.)
- [x] Add XP shard drops, pickup attraction, XP curve, and level-up draft.
- [x] Add visible mouse aim guidance, compact regular-weight UI, and an original procedural gothic ambient score.
- [x] Add Escape pause flow, a compact purple top XP bar, and a soft player-centered visibility circle.
- [x] Correct pause-mode inheritance so combat fully freezes, animate knight/slime sprite-sheet states, and add animated collectible coin rewards.

### Phase C — Complete run

- [ ] Implement the ten-minute `SpawnDirector` timeline and difficulty budget.
- [ ] Add all first-biome enemies, elites, healing drops, and milestone events.
- [ ] Add at least four weapons and six relics.
- [ ] Rebuild the Slime King for top-down boss combat.
- [ ] Add victory, defeat, results, unlock rewards, and run history.

### Phase D — Presentation and quality

- [ ] Create the Fallen Courtyard arena and gothic visual treatment.
- [ ] Replace platformer HUD with survivor HUD and upgrade-choice overlay.
- [ ] Add accessibility options: screen shake strength, damage numbers, aim mode, and high-contrast pickups.
- [ ] Add controller-first navigation and remapping-ready input actions.
- [ ] Profile dense combat and pool the measured hot paths.
- [ ] Add deterministic headless tests for drafting, XP, spawning, damage, saving, and run completion.
- [ ] Perform rendered checks at 1920×1080 and smaller aspect ratios.

## 10. Additional objectives after the vertical slice

- Daily seeded challenge with a fixed loadout and leaderboard-ready score data.
- Difficulty modifiers that add behaviors rather than only increasing health.
- Weapon evolutions and cross-weapon synergies.
- A codex for enemies, weapons, relics, and discovered lore.
- Multiple knight aspects with side-grade abilities.
- Additional biomes with distinct movement hazards and bosses.
- Run replay summary showing the build timeline and damage contribution by weapon.
- Optional local co-op only after the single-player combat and performance budgets are stable.

## 11. Inspiration research and original adaptation

Public information about *Disfigure* was reviewed for broad genre lessons. No credible public source repository was found, so First Knight will not reproduce its code, assets, exact upgrades, or internal algorithms.

Verified public design observations:

- Restricted circle/cone visibility is central to combat and can interact with upgrades.
- Aiming remains active, with optional assistance and controller support.
- Enemy pressure uses timed escalation, bosses, and post-boss pacing changes.
- Readability options include crosshair/player colors, projectile opacity, damage-text controls, aim assist, controller navigation, and reduced visual noise.
- Music gains layers and distinct boss cues as run intensity changes.

Sources:

- [Official Disfigure Steam page](https://store.steampowered.com/app/2083160/Disfigure/)
- [Official Disfigure Steam news feed](https://api.steampowered.com/ISteamNews/GetNewsForApp/v2/?appid=2083160&count=100&format=json)
- [Official soundtrack page](https://store.steampowered.com/app/5126840/Disfigure_Soundtrack/)

Original First Knight adaptations:

- The knight uses a soft circular lantern radius; later upgrades may trade radius, edge softness, and enemy reveal for combat power.
- Telegraphs and directional warning audio must remain detectable beyond full visibility.
- A future **questing beam** may provide long directional sight as an alternative stance, but will use original rules and presentation.
- Encounter pressure will use a resource-driven threat budget and weighted perimeter sectors rather than a fixed corner pattern.
- Upgrade branches will use First Knight themes such as Steel, Faith, Blood, and Lantern, with pool pruning after elites.
- Music will gain original swarm, elite, and boss layers over the new procedural gothic ambience.
- Accessibility objectives include aim assist strength, reticle color/size, visibility controls, HUD scale, reduced flashes, and projectile opacity.

## 12. Quality gates

- A run can start, finish, fail, restart, and return to the menu without stale state.
- The same seed produces the same milestone schedule and upgrade drafts.
- Keyboard/mouse and controller can complete every interaction.
- Enemy/projectile counts remain within explicit budgets.
- Upgrade choices never contain invalid or maxed entries.
- Boss attacks remain readable at peak effect density.
- Save migration preserves existing settings while initializing new unlock data safely.
- Headless tests and scene smoke tests pass before every delivery commit.
- Escape toggles pause reliably, focus loss pauses automatically, and music/gameplay do not continue unexpectedly in the background.
- The darkness mask never covers the HUD and does not conceal unavoidable attack telegraphs.

## 13. Previous foundation

The repository already contains a completed Godot 4.8 platformer expansion with responsive UI, procedural platform levels, a boss, save progression, export presets, and 105 passing headless checks. Commit `c3d11b4` is the stable pre-roguelite baseline. This work is retained as reference while the new vertical slice is developed.
