# Step 04 — Player Movement and Animation System

## 1. Overview

Step 04 implements a smooth, responsive, frame-rate-independent 2D top-down player movement and animation system for **Unknown Cultivator** (`res://scenes/player/player.tscn`) inside **Thanh Van Mountain - Outer Courtyard** (`res://scenes/maps/forest_training_ground.tscn`).

- **Movement Style:** 8-directional top-down movement with normalized diagonals, responsive acceleration/deceleration, and crisp collision sliding via `CharacterBody2D.move_and_slide()` in `MOTION_MODE_FLOATING`.
- **Animation System:** 4-directional idle (`4.0` FPS) and 4-directional walk (`8.0` FPS) cycles driven seamlessly by movement state and remembered last facing direction, with flicker-free diagonal direction selection.
- **Scope Discipline:** Strictly movement, walk/idle animation, collision, and Y-sorting integration. No combat, dash, sprint, skills, camera follow, or enemies were added.

---

## 2. Input Controls

Configured in `project.godot` under `[input]` with `deadzone = 0.2` and `device = -1` (all keyboards):

| InputMap Action | Primary Key (WASD) | Alternate Key (Arrows) | Direction |
| :--- | :--- | :--- | :--- |
| `move_up` | `W` | `Up Arrow` | Up (`Vector2.UP`) |
| `move_down` | `S` | `Down Arrow` | Down (`Vector2.DOWN`) |
| `move_left` | `A` | `Left Arrow` | Left (`Vector2.LEFT`) |
| `move_right` | `D` | `Right Arrow` | Right (`Vector2.RIGHT`) |

Input is sampled via `Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")`, which automatically cancels opposing keys (`A + D` or `W + S` resolves cleanly to `0`) and clamps/normalizes diagonal input vectors to length `<= 1.0`.

---

## 3. Movement Implementation & Tunable Settings

Implemented inside `res://scripts/player/player.gd` and executed exclusively in `_physics_process(delta)` for frame-rate independence.

### Exported Inspector Variables (`@export_group("Movement")`)

| Variable | Default Value | Purpose |
| :--- | :--- | :--- |
| `move_speed` | `180.0` px/s | Maximum horizontal, vertical, and diagonal travel speed. |
| `acceleration` | `1400.0` px/s² | Rate at which `velocity` approaches `input_direction * move_speed` (`~0.13 s` ramp-up). |
| `deceleration` | `1600.0` px/s² | Rate at which `velocity` approaches `Vector2.ZERO` on release (`~0.11 s` crisp stop with no sliding drift). |

### Script Organization (`res://scripts/player/player.gd`)
1. **Exported movement settings** (`move_speed`, `acceleration`, `deceleration`)
2. **Movement variables** (`input_direction`, `is_moving`, `animated_sprite`)
3. **Facing direction** (`facing_direction`)
4. **Input handling** (`_read_movement_input()`)
5. **Physics movement** (`_apply_movement(delta)`)
6. **Collision handling** (`_move_and_collide()`)
7. **Animation selection** (`set_facing_direction()`, `_update_facing_direction()`, `_update_animation()`)
8. **Idle and walk animation functions** (`play_idle_animation()`, `play_walk_animation()`, `_play_animation_safe()`)

---

## 4. Eight-Directional Movement & Four-Directional Animation Mapping

- **Normalized 8-Directional Motion:** Pressing any two orthogonal keys (`W+D`, `W+A`, `S+D`, `S+A`) produces a normalized vector `(±0.7071, ±0.7071)` so steady-state diagonal speed equals exactly `180.0 px/s` — identical to cardinal speed.
- **Flicker-Free 4-Directional Facing Rule:**
  - Single-axis or clearly dominant-axis input sets `facing_direction` to the dominant cardinal direction (`UP`, `DOWN`, `LEFT`, or `RIGHT`).
  - On exact equal-magnitude diagonals (`|x| == |y|`), if the current `facing_direction` already matches one of the two active diagonal axes, it is retained to prevent flickering during cardinal-to-diagonal transitions; otherwise, horizontal (`LEFT` / `RIGHT`) is chosen deterministically.
  - Releasing all movement keys immediately sets `is_moving = false` and switches from `walk_<dir>` back to `idle_<dir>` using the preserved `facing_direction`.

### SpriteFrames Layout (`res://resources/player/player_animations.tres`)

| Animation Name | Source Spritesheet | Row | Frames | Speed | Loop |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `idle_down` | `player_idle_sheet.png` (`192 x 256`) | Row 1 (`y = 0`) | 4 (`48 x 64`) | `4.0` FPS | Yes |
| `idle_up` | `player_idle_sheet.png` (`192 x 256`) | Row 2 (`y = 64`) | 4 (`48 x 64`) | `4.0` FPS | Yes |
| `idle_left` | `player_idle_sheet.png` (`192 x 256`) | Row 3 (`y = 128`) | 4 (`48 x 64`) | `4.0` FPS | Yes |
| `idle_right` | `player_idle_sheet.png` (`192 x 256`) | Row 4 (`y = 192`) | 4 (`48 x 64`) | `4.0` FPS | Yes |
| `walk_down` | `player_walk_sheet.png` (`192 x 256`) | Row 1 (`y = 0`) | 4 (`48 x 64`) | `8.0` FPS | Yes |
| `walk_up` | `player_walk_sheet.png` (`192 x 256`) | Row 2 (`y = 64`) | 4 (`48 x 64`) | `8.0` FPS | Yes |
| `walk_left` | `player_walk_sheet.png` (`192 x 256`) | Row 3 (`y = 128`) | 4 (`48 x 64`) | `8.0` FPS | Yes |
| `walk_right` | `player_walk_sheet.png` (`192 x 256`) | Row 4 (`y = 192`) | 4 (`48 x 64`) | `8.0` FPS | Yes |

---

## 5. Collision & Y-Sorting Integration

- **Player Body:** `CharacterBody2D` with `motion_mode = MOTION_MODE_FLOATING`, `collision_layer = 2`, `collision_mask = 1`.
- **Foot Collider:** Single `CollisionShape2D` (`RectangleShape2D`, `14 x 10` px at `Vector2(0, -3)`), reused from Step 03 with no duplicate colliders.
- **Solid Obstacles Blocked:** Pine trees, bamboo groups, small trees, large/small rocks, solid bushes, stone lanterns, stone tablets, guardian pillars, octagonal cultivation platform, pond water/shoreline tiles (`WaterLayer`), and map perimeter `WorldBounds`.
- **Walkable Surfaces:** Grassland, dirt/stone paths, wildflowers, pebbles, moss, fallen leaves (`GroundLayer`, `GroundDetailLayer`), and non-solid grass tufts (`PropsBehind`).
- **Y-Sorting:** `Player` sits inside `ForestTrainingGround/SolidProps` (`z_index = 1`, `y_sort_enabled = true`) with its origin at the boot soles (`AnimatedSprite2D.offset = Vector2(0, -25)`). Walking above a tree renders the player behind the tree canopy; walking below renders the player in front of the trunk.

---

## 6. Automated Godot 4.7 Test Results

All 12 required tests (plus opposing-key cancellation) were executed directly in **Godot 4.7.2.stable** inside `forest_training_ground.tscn` with `0` failures and `0` runtime errors:

| Test | Scenario | Result | Observed Verification |
| :--- | :--- | :--- | :--- |
| **TEST 1** | Press `W` (`move_up`) | **PASS** | `dy = -49.9`, `facing = UP`, `anim = walk_up`, `vel = (0, -180)` |
| **TEST 2** | Press `S` (`move_down`) | **PASS** | `dy = +49.9`, `facing = DOWN`, `anim = walk_down`, `vel = (0, +180)` |
| **TEST 3** | Press `A` (`move_left`) | **PASS** | `dx = -49.9`, `facing = LEFT`, `anim = walk_left`, `vel = (-180, 0)` |
| **TEST 4** | Press `D` (`move_right`) | **PASS** | `dx = +64.9`, `facing = RIGHT`, `anim = walk_right`, `speed = 180.00 px/s` |
| **TEST 5** | Press `W + D` (up-right) | **PASS** | `delta = (+45.9, -45.9)`, `anim = walk_right`, `flickers = 0` |
| **TEST 6** | Press `S + A` (down-left) | **PASS** | `delta = (-35.3, +35.3)`, `anim = walk_left`, `flickers = 0` |
| **TEST 7** | Hold key then release | **PASS** | Stopped cleanly (`vel = (0, 0)`), switched to `idle_left` |
| **TEST 8** | Walk into Pine Tree | **PASS** | `hit = true`, blocked cleanly at `y = 657.0` below trunk base (`y = 646`) |
| **TEST 9** | Walk into Large Rock | **PASS** | `hit = true`, blocked cleanly at `y = 533.0` below boulder base (`y = 524`) |
| **TEST 10** | Walk into Lotus Pond | **PASS** | `hit = true`, blocked cleanly at `x = 899.0` along western shoreline |
| **TEST 11** | Walk behind & in front of tree | **PASS** | `SolidProps.y_sort_enabled = true`; visually verified behind canopy and in front of trunk |
| **TEST 12** | Diagonal speed normalization | **PASS** | `cardinal = 180.00 px/s`, `diagonal = 180.00 px/s`, `diff = 0.000 px/s` |

---

## 7. Known Limitations

- **None** within Step 04 scope.
- By roadmap design, camera follow, sprint/dash, combat attacks, and footsteps audio are intentionally deferred to later steps.
