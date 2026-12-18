# Step 06 — Basic Sword Combat, Attack Animations and Sword Qi

## 1. Overview

Step 06 introduces the first directional melee weapon combat system for **Unknown Cultivator** inside **Thanh Van Mountain - Outer Courtyard** (`res://scenes/maps/forest_training_ground.tscn`), preserving all Step 01–05 movement, animation, collision, Y-sorting, and camera systems.

- **Weapon:** Traditional Chinese cultivation *jian* (long sword).
- **Attack Flow:** Directional 4-way melee slash (`Down`, `Up`, `Left`, `Right` based on last facing direction) paired with a luminous cyan-and-gold **Sword Qi** crescent slash effect, an active-window `Area2D` hitbox with single-hit-per-swing protection, and a stationary wooden **Training Dummy** for combat testing.

---

## 2. Attack Controls & InputMap

Configured in `project.godot` under `[input]` (`deadzone = 0.2`, `device = -1`):

| InputMap Action | Keyboard Control | Mouse Control | Behavior |
| :--- | :--- | :--- | :--- |
| `attack` | `J` (`KEY_J`) | `Left Mouse Button` (`MOUSE_BUTTON_LEFT`) | Triggers a directional melee sword attack using `Input.is_action_just_pressed(&"attack")`. |

Holding the attack input does not bypass cooldown, and pressing repeatedly while attacking or cooling down is cleanly blocked (`_can_attack()`).

---

## 3. Configurable Combat Settings (`@export_group("Combat")` on `Player`)

Centralized in `res://scripts/player/player.gd` so future weapons can override stats and visual effects without duplicating combat code:

| Exported Variable | Default Value | Purpose |
| :--- | :--- | :--- |
| `attack_damage` | `25` | Damage dealt per hit to valid targets. |
| `attack_cooldown` | `0.45` s | Minimum time between consecutive attack starts. |
| `attack_active_delay` | `0.08` s | Delay from attack start until active hitbox & slash effect ignite. |
| `attack_active_duration` | `0.20` s | Active melee hit window duration. |
| `attack_reach` | `38.0` px | Forward offset scale for hitbox and slash arc placement. |
| `attack_hitbox_width` | `32.0` px | Hitbox span perpendicular to the strike direction. |
| `attack_hitbox_depth` | `28.0` px | Hitbox thickness along the strike direction. |
| `lock_movement_during_attack` | `true` | Decelerates player cleanly during the swing; resumes movement immediately on finish. |
| `sword_slash_scene` | `res://scenes/effects/sword_slash_effect.tscn` | One-shot Sword Slash + Sword Qi visual effect scene. |

---

## 4. Attack Spritesheet & Animation Layout

- **Spritesheet File:** `res://assets/characters/player/player_attack_sheet.png`
- **Format:** Transparent RGBA PNG (lossless, mipmaps disabled, nearest-neighbor filtering)
- **Dimensions:** `288 x 256` px (`6 columns x 4 rows`, `48 x 64` px per frame)
- **SpriteFrames Resource:** `res://resources/player/player_animations.tres` (`12` total animations: `4` idle at `4.0` FPS + `4` walk at `8.0` FPS + `4` non-looping attack at `12.0` FPS)

| Row | Animation Name | Frames | Speed | Loop | Phase Progression |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Row 1 (`y = 0`) | `attack_down` | 6 | `12.0` FPS | No | Wind-up -> Swing start -> Main strike -> Max extension -> Follow-through -> Recovery |
| Row 2 (`y = 64`) | `attack_up` | 6 | `12.0` FPS | No | Wind-up -> Swing start -> Main strike -> Max extension -> Follow-through -> Recovery |
| Row 3 (`y = 128`) | `attack_left` | 6 | `12.0` FPS | No | Wind-up -> Swing start -> Main strike -> Max extension -> Follow-through -> Recovery |
| Row 4 (`y = 192`) | `attack_right` | 6 | `12.0` FPS | No | Wind-up -> Swing start -> Main strike -> Max extension -> Follow-through -> Recovery |

**Animation Priority:** `1. Attack` (direction locked until `animation_finished`) -> `2. Walk` (resumes immediately if directional keys are held) -> `3. Idle` (returns to matching `idle_<dir>` when stationary).

---

## 5. Sword Slash & Sword Qi Visual Effect

- **Spritesheet:** `res://assets/effects/combat/sword_slash_sheet.png` (`256 x 256` px = `4 columns x 4 rows` of `64 x 64` px frames; Row 1 Down, Row 2 Up, Row 3 Left, Row 4 Right).
- **Scene & Script:** `res://scenes/effects/sword_slash_effect.tscn` + `res://scripts/combat/sword_slash_effect.gd`.
- **Visual Style:** Curved luminous crescent slash with deep sapphire outer energy, electric cyan body, white-hot core, golden Daoist edge shimmer, thin secondary blue Sword Qi trail, and glowing cyan/gold sparks.
- **Lifecycle:** Spawned in front of the cultivator along the locked attack direction (`16.0` FPS, non-looping, `z_index = 2`) and automatically removes itself via `queue_free()` on `animation_finished`. Purely melee-attached visual energy (no ranged projectile).

---

## 6. Hitbox & Collision Architecture

Updated `res://scenes/player/player.tscn` hierarchy:

```text
Player (CharacterBody2D)            # layer = 2, mask = 1
├── AnimatedSprite2D                # 12 animations (idle / walk / attack)
├── CollisionShape2D                # Foot collider (14 x 10 at (0, -3))
├── Camera2D                        # Smooth physics-synced follow camera
└── AttackArea (Area2D)             # layer = 0, mask = 8 (Hurtboxes only), monitoring = true, monitorable = false
    └── CollisionShape2D            # RectangleShape2D (disabled outside active window; oriented per attack axis)
```

- **Collision Layers:** Layer `1` = Environment & solid props, Layer `2` = Player body, Layer `4` (bitmask `8`) = Damageable Target Hurtboxes.
- **Safety Guarantees:**
  - `AttackArea` only scans Layer `4` (`mask = 8`), so the player never damages themselves or non-damageable trees/rocks/walls.
  - `AttackArea/CollisionShape2D.disabled` stays `true` outside `[attack_active_delay, attack_active_delay + attack_active_duration]`.
  - `_hit_targets: Array[Node]` resets per swing so any target overlapping the hitbox during a swing takes damage **at most once**.

---

## 7. Reusable Damage Interface

Targets expose:

```gdscript
func take_damage(amount: int, source: Node = null) -> void
```

Hurtbox `Area2D` nodes tag their owning damageable entity via `set_meta(&"damage_target", self)` (and group `"damageable"`). `Player._resolve_damage_target(area)` resolves the target safely without hard-coded parent assumptions, validates `target != self`, deduplicates hits per swing, and invokes `take_damage(attack_damage, self)`.

---

## 8. Training Dummy Implementation

- **Sprite:** `res://assets/environments/props/training_dummy.png` (`48 x 64` px traditional wooden *Mook Yan Jong* dummy with hemp target wrap).
- **Scene & Script:** `res://scenes/objects/training_dummy.tscn` + `res://scripts/combat/training_dummy.gd`.
- **Placement:** `ForestTrainingGround/SolidProps/TrainingDummy` at `Vector2(704, 432)` (open east-southeast central clearing, visible on launch, clear of the Taiji platform and paths, Y-sorted).
- **Behavior:** Stationary, no AI/attacks, `max_health = 100`. On hit: flashes bright white, recoils briefly, spawns a rising/fading floating `-25` damage popup. At `0` HP: displays defeated tilt/darken + `"DEFEATED"` popup and restores to `100` HP after `1.5` seconds for continuous testing.

---

## 9. Movement Integration

- All Step 04 `WASD` + Arrow controls, normalized 8-directional movement, acceleration/deceleration, collision sliding, and Step 05 `Camera2D` follow remain intact.
- During an attack, the attack direction locks at attack start (no mid-swing direction flip or animation flicker), movement smoothly decelerates while `lock_movement_during_attack = true`, and immediately resumes walking or idle when the 6-frame attack completes.

---

## 10. Automated Godot 4.7 Test Results

All 16 required tests (plus dummy defeat/auto-restore verification) were executed directly in **Godot 4.7.2.stable** inside `forest_training_ground.tscn` with `0` failures and `0` runtime errors:

| Test | Check | Result |
| :--- | :--- | :--- |
| **TEST 1** | Press `J` triggers basic sword attack | **PASS** |
| **TEST 2** | Left Mouse Button triggers basic sword attack | **PASS** |
| **TEST 3** | Attack downward plays `attack_down` | **PASS** |
| **TEST 4** | Attack upward plays `attack_up` | **PASS** |
| **TEST 5** | Attack left plays `attack_left` | **PASS** |
| **TEST 6** | Attack right plays `attack_right` | **PASS** |
| **TEST 7** | Sword slash spawns in front and auto-frees | **PASS** |
| **TEST 8** | Blue-cyan & gold Sword Qi visual verified | **PASS** |
| **TEST 9** | Hitbox disabled before/after, enabled only in active window | **PASS** |
| **TEST 10** | Training dummy receives `-25` damage (`100 -> 75`) with feedback | **PASS** |
| **TEST 11** | Single swing hits target exactly once (`hits = 1`) | **PASS** |
| **TEST 12** | Attack cooldown blocks rapid spam (`5 presses -> 1 attack`) | **PASS** |
| **TEST 13** | Movement and smooth Camera2D follow intact (`cam_dx = -56.3`) | **PASS** |
| **TEST 14** | Returns to `idle_*` when stationary and resumes `walk_*` when moving | **PASS** |
| **TEST 15** | Original map, altar, pond (`57` cells), and collisions intact | **PASS** |
| **TEST 16** | Repeated project restarts initialize cleanly (`exit 0`) | **PASS** |

---

## 11. Known Limitations

- **None** within Step 06 scope.
- Advanced combat systems (combo chains, dash, ranged Sword Qi projectiles, elemental spells, enemy AI, player HP/death, audio SFX) are intentionally reserved for subsequent steps.
