# Cultivation_Game

**Cultivation_Game** is a single-player 2D top-down pixel-art action roguelike set in a Chinese cultivation (Xianxia) world, inspired by the gameplay style of *Cultivation Story: Reincarnation*.

## Project Overview

- **Project Name:** Cultivation_Game
- **Genre:** 2D Top-Down Action Roguelike (Chinese Cultivation / Xianxia)
- **Visual Style:** 2D Pixel Art
- **Game Engine:** Godot 4.x (configured with `config_version=5` and `GL Compatibility` renderer)
- **Programming Language:** GDScript
- **Target Platform:** Windows PC (initial target, single-player)
- **Current Development Stage:** Step 06 — Basic Sword Combat and Sword Qi Effects
- **Base Resolution:** 1280 x 720 (`canvas_items` stretch mode, `keep` aspect ratio)

> **Stage Notes:**
> - **Step 01 (Completed):** Foundational Godot 4 project configuration, pixel-art rendering setup, and scalable directory architecture.
> - **Step 02 (Completed):** Created the first playable 2D pixel-art world scene **Thanh Van Mountain - Outer Courtyard** (`res://scenes/maps/forest_training_ground.tscn`) with original tileset and environment prop assets, `TileMapLayer` terrain/water architecture, base-aligned collision geometry, and Y-sorting readiness.
> - **Step 03 (Completed):** Created the main cultivator character (**Unknown Cultivator**) with an original `192 x 256` 4-direction idle pixel-art spritesheet, `SpriteFrames` resource, reusable `CharacterBody2D` scene, and Y-sorted integration into `forest_training_ground.tscn`.
> - **Step 04 (Completed):** Implemented 8-directional top-down player movement (`WASD` + Arrow keys), smooth acceleration/deceleration, normalized diagonals, collision sliding, and 4-direction walk animations.
> - **Step 05 (Completed):** Integrated a physics-synced, smoothed `Camera2D` follow system onto `Player`, expanded `forest_training_ground.tscn` to `60 x 49` tiles (`1920 x 1568` px), updated `WorldBounds`, and synced camera limits automatically from `GroundLayer`.
> - **Step 06 (Current):** Implemented directional basic sword combat (`J` / Left Click), original 6-frame 4-direction attack animations (`player_attack_sheet.png`), luminous cyan-gold Sword Slash & Sword Qi visual effects (`sword_slash_effect.tscn`), active-window directional `AttackArea` hitboxes with single-hit-per-swing protection, a reusable `take_damage(amount, source)` interface, and a wooden **Training Dummy** (`training_dummy.tscn`) placed in the central courtyard for testing. Enemy AI, ranged spells, dash, player HP, and menus remain deferred to later steps.

## Directory Structure

```text
Cultivation_Game/
├── assets/          # Raw game assets organized by domain
│   ├── characters/  # Player and NPC sprites/animations (player/, NPCs/)
│   ├── enemies/     # Regular enemy sprites (monsters/)
│   ├── bosses/      # Boss sprites and visual assets
│   ├── environments/# Tilesets, backgrounds, and environmental props
│   ├── weapons/     # Weapon artwork (swords/, staffs/, other/)
│   ├── effects/     # Combat, magic, and particle visual effects
│   ├── UI/          # Interface icons, panels, and fonts
│   └── audio/       # Music tracks and sound effects (music/, sfx/)
├── scenes/          # Godot .tscn scene files separated by feature area
│   ├── main/        # Entry, game loop, and top-level scenes
│   ├── player/      # Player character scenes
│   ├── enemies/     # Enemy scenes
│   ├── bosses/      # Boss encounter scenes
│   ├── maps/        # Room, dungeon, and arena scenes
│   ├── objects/     # Interactive world objects, pickups, and props
│   ├── UI/          # HUD, menus, and overlay scenes
│   └── effects/     # Reusable visual effect scenes
├── scripts/         # GDScript source files organized by subsystem
│   ├── core/        # Core managers, game state, and architecture utilities
│   ├── player/      # Player controllers and state handling
│   ├── combat/      # Damage, hitboxes, weapons, and skill execution
│   ├── enemies/     # Enemy and boss AI behaviors
│   ├── cultivation/ # Cultivation realms, breakthroughs, and progression logic
│   ├── items/       # Weapons, artifacts, consumables, and inventory logic
│   ├── maps/        # Procedural room and run generation logic
│   ├── UI/          # Interface controllers and view scripts
│   └── utils/       # Shared helper scripts and constants
├── resources/       # Godot .tres/.res data definitions
│   ├── skills/      # Magic and cultivation skill data resources
│   ├── weapons/     # Weapon stat and behavior resources
│   ├── artifacts/   # Relic and artifact data resources
│   ├── enemies/     # Enemy stat and configuration resources
│   └── cultivation/ # Realm, meridian, and progression data resources
├── docs/            # Design documents, architecture notes, and specifications
├── project.godot    # Main Godot 4 project configuration file
└── README.md        # Project overview and documentation
```

## Intended Development Roadmap

The project is structured to support incremental development across future steps:

1. **Step 01 — Project Foundation (Completed):** Establish the Godot 4 project configuration, 2D pixel-art rendering setup, and scalable directory structure.
2. **Step 02 — First Environment and Map (Completed):** Create the first 2D pixel-art environment (*Thanh Van Mountain - Outer Courtyard*) with original tileset and prop assets, `TileMapLayer` map construction, collision setup, and Y-sorting readiness.
3. **Step 03 — Main Player Character Foundation (Completed):** Create the original *Unknown Cultivator* 4-direction idle pixel-art spritesheet, `SpriteFrames` animations, `CharacterBody2D` player scene, foundation script, and Y-sorted integration into the forest map.
4. **Step 04 — Player Movement and Animation System (Completed):** Implement `WASD` + Arrow key InputMap controls, smooth normalized 8-directional `CharacterBody2D` movement, 4-direction walk animations, collision sliding, and Y-sorting verification.
5. **Step 05 — Camera Follow System (Completed):** Integrate a smooth physics-synced `Camera2D` on the player, expand the forest map to `1920 x 1568` px (`60 x 49` tiles) with matching `WorldBounds`, and enforce world-aligned camera limits.
6. **Step 06 — Basic Sword Combat and Sword Qi Effects (Current Stage):** Implement directional sword attacks (`J` / Left Click), 6-frame 4-direction attack animations, cyan-gold Sword Slash & Sword Qi effects, active-window `Area2D` hitbox detection, reusable `take_damage` interface, and a wooden Training Dummy.
7. **Magic & Cultivation Skills:** Add Xianxia spells, spirit energy mechanics, and reusable skill resources.
8. **Enemies & Boss Encounters:** Implement enemy AI, combat patterns, and multi-phase boss battles.
9. **Procedural Room Generation:** Create dungeon/realm room layouts, transitions, and roguelike run flow.
10. **Items, Artifacts & Cultivation Progression:** Develop loot drops, artifacts, inventory management, and realm breakthroughs.
11. **User Interface, Audio & Persistence:** Build the HUD, menus, audio integration, and save/load systems.
